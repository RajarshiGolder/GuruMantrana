import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../data/live_query_cache.dart';
import '../models/attention.dart';
import '../models/dropout_request.dart';
import '../models/inactivity.dart';
import '../models/mentoring_models.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'guardian_card_service.dart';
import 'notification_service.dart';

/// Mentee drop requests: a mentor asks to stop mentoring a student in the
/// serious risk zone; the student's Department Head approves or declines.
/// Approval leaves the student without a mentor, so the department's
/// coordinators can assign a new one.
class DropoutService {
  static final DropoutService _instance = DropoutService._internal();
  factory DropoutService() => _instance;
  DropoutService._internal();

  static const collection = 'dropoutRequests';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _uni => AppSession().requireUniversityId;
  Query<Map<String, dynamic>> get _scoped => _firestore.collection(collection).where('universityId', isEqualTo: _uni);

  bool get _isMentor => RbacService().hasRole && RbacService().currentRole.id == RbacService.mentorId;
  bool get canDecide => RbacService().hasRole && RbacService().currentRole.id == RbacService.deptHeadId;

  /// Who sees the Drop Requests page: the Department Head (decides), the
  /// department's coordinators and the Proctor (follow up).
  bool get canViewPage {
    final rbac = RbacService();
    if (!rbac.hasRole) return false;
    return const [RbacService.deptHeadId, RbacService.coordinatorId, RbacService.proctorId].contains(rbac.currentRole.id);
  }

  // ---------------------------------------------------------------------------
  // Reading
  // ---------------------------------------------------------------------------

  List<DropoutRequest> _list(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map(DropoutRequest.fromDoc).toList()
        ..sort((a, b) => (b.createdAt ?? DateTime(9999)).compareTo(a.createdAt ?? DateTime(9999)));

  /// The signed-in mentor's own requests.
  Stream<List<DropoutRequest>> streamMine() =>
      LiveQueryCache()
          .share('drops|${AppSession().universityId}|mine|${AppSession().userId}',
              () => _scoped.where('mentorId', isEqualTo: AppSession().userId ?? '__no_user__').snapshots())
          .map(_list);

  /// Requests for the page: the user's department when department-scoped,
  /// otherwise the whole university.
  Stream<List<DropoutRequest>> streamForReview() {
    final rbac = RbacService();
    final scoped = rbac.hasRole && rbac.currentRole.defaultDataScope == 'Department';
    final dept = AppSession().departmentId;
    final q = scoped ? _scoped.where('departmentId', isEqualTo: dept ?? '__none__') : _scoped;
    return LiveQueryCache()
        .share('drops|${AppSession().universityId}|review|${scoped ? (dept ?? '__none__') : '*'}', () => q.snapshots())
        .map(_list);
  }

  // ---------------------------------------------------------------------------
  // Mentor: ask to drop a mentee
  // ---------------------------------------------------------------------------

  Future<void> request(String studentDocId, String reason, {String kind = DropoutKind.risk}) async {
    if (!_isMentor) throw Exception('Only mentors can ask to drop a mentee.');
    final me = AppSession().userId;
    final studentRef = _firestore.collection('students').doc(studentDocId);
    final student = (await studentRef.get()).data();
    if (student == null || student['universityId'] != _uni) throw Exception('Student not found in your university.');

    final open = await _scoped.where('studentDocId', isEqualTo: studentDocId).where('mentorId', isEqualTo: me).get();
    final hasPending = open.docs.any((d) => d.data()['status'] == DropoutStatus.pending);
    final problem = DropoutRequest.problem(student: student, mentorUserId: me, hasPendingRequest: hasPending, reason: reason, kind: kind);
    if (problem != null) throw Exception(problem);

    final attention = StudentAttention.fromMap(student['attention']);
    final dept = student['departmentId'] as String?;
    final inactive = kind == DropoutKind.inactive;
    final days = Inactivity.days(student);
    await _firestore.collection(collection).add({
      'kind': kind,
      'universityId': _uni,
      'departmentId': dept,
      'studentDocId': studentDocId,
      'studentName': student['fullName'],
      'studentId': student['studentId'],
      'mentorId': me,
      'mentorName': AppSession().fullName,
      'reason': reason.trim(),
      'zoneLevel': attention.level,
      'zoneSummary': inactive ? '$days days without activity' : attention.summary,
      'status': DropoutStatus.pending,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await AuditService().log(
      module: AuditModule.assignments,
      action: 'Asked to drop mentee',
      target: '${student['fullName']} (${student['studentId']})',
      details: reason.trim(),
      departmentId: dept,
    );
    final heads = await _staffOf(dept, RbacService.deptHeadId);
    final why = reason.trim().replaceFirst(RegExp(r'[.!]+$'), '');
    final message = '${AppSession().fullName} asks to stop mentoring ${student['fullName']} (${student['studentId']}), '
        '${inactive ? 'who has been inactive for $days days' : 'who is in the serious risk zone'}: $why.';
    await NotificationService().send(
      recipientUserIds: heads,
      title: 'Mentee drop request',
      message: message,
      type: NotificationType.assignment,
    );
    // Without a Department Head nobody can decide: tell the coordinators.
    if (heads.isEmpty) {
      await NotificationService().send(
        recipientUserIds: await _staffOf(dept, RbacService.coordinatorId),
        title: 'Mentee drop request needs a Department Head',
        message: '$message Your department has no Department Head to approve it; ask the University Admin to add one.',
        type: NotificationType.assignment,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Department Head: approve or decline
  // ---------------------------------------------------------------------------

  Future<void> decide(String requestId, {required bool approve, String note = ''}) async {
    if (!canDecide) throw Exception('Only the Department Head can approve or decline drop requests.');
    final ref = _firestore.collection(collection).doc(requestId);
    final data = (await ref.get()).data();
    if (data == null || data['universityId'] != _uni) throw Exception('Request not found.');
    if (data['departmentId'] != AppSession().departmentId) throw Exception('This request belongs to another department.');
    if (data['status'] != DropoutStatus.pending) throw Exception('This request has already been decided.');
    if (!approve && note.trim().isEmpty) throw Exception('Say why the request is declined.');

    final studentDocId = data['studentDocId'] as String;
    final mentorId = data['mentorId'] as String;
    final studentRef = _firestore.collection('students').doc(studentDocId);
    final student = (await studentRef.get()).data() ?? const {};
    // The student may already have been moved to another mentor.
    final stillMentor = student['assignedMentorId'] == mentorId;
    final inactive = data['kind'] == DropoutKind.inactive;
    if (approve && inactive && stillMentor && !Inactivity.canAskToDrop(student)) {
      throw Exception('This student has become active again. Decline the request instead.');
    }

    final batch = _firestore.batch();
    batch.update(ref, {
      'status': approve ? DropoutStatus.approved : DropoutStatus.declined,
      'decisionNote': note.trim(),
      'decidedById': AppSession().userId,
      'decidedByName': AppSession().fullName,
      'decidedAt': FieldValue.serverTimestamp(),
    });
    if (approve && stillMentor) {
      batch.update(studentRef, {
        'assignedMentorId': FieldValue.delete(),
        'assignedMentorName': FieldValue.delete(),
        'mentorAssignedAt': FieldValue.delete(),
        'mentorDroppedAt': FieldValue.serverTimestamp(),
        // An inactive student also goes to the Proctor's archive. Their login
        // stays open, so they can apply to come back.
        if (inactive) ...{
          'archived': true,
          'archivedAt': FieldValue.serverTimestamp(),
          'archiveKind': archiveKindInactive,
          'archiveReason': '${data['zoneSummary']}. ${data['reason']}',
          'inactiveRequestId': requestId,
          'statusBeforeArchive': student['studentStatus'] ?? 'Active',
          'studentStatus': 'Archived',
        },
      });
      batch.set(_firestore.collection('mentorAssignments').doc(), {
        'universityId': _uni,
        'departmentId': data['departmentId'],
        'studentDocId': studentDocId,
        'studentId': data['studentId'],
        'studentName': data['studentName'],
        'previousMentorId': mentorId,
        'previousMentorName': data['mentorName'],
        'mentorId': null,
        'mentorName': null,
        'remarks': 'Dropped by mentor (approved by ${AppSession().fullName}): ${data['reason']}',
        'assignedBy': AppSession().fullName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    if (approve && stillMentor) {
      await _releaseMentoring(studentDocId, mentorId);
      await GuardianCardService().refresh(studentDocId);
    }
    await AuditService().log(
      module: AuditModule.assignments,
      action: approve ? 'Approved mentee drop' : 'Declined mentee drop',
      target: '${data['studentName']} (${data['studentId']})',
      details: 'Mentor: ${data['mentorName']}${note.trim().isEmpty ? '' : ' — ${note.trim()}'}',
      departmentId: data['departmentId'] as String?,
    );

    final name = data['studentName'];
    await NotificationService().send(
      recipientUserIds: [mentorId],
      title: approve ? 'Mentee drop approved' : 'Mentee drop declined',
      message: approve
          ? '$name is no longer your mentee.${note.trim().isEmpty ? '' : ' ${note.trim()}'}'
          : 'Please keep mentoring $name: ${note.trim()}',
      type: NotificationType.assignment,
    );
    if (approve && stillMentor && inactive) {
      await NotificationService().send(
        recipientUserIds: [student['accountUserId'] as String?],
        title: 'Your studies are paused',
        message: 'You were inactive for a long time. Sign in and apply to the Proctor to continue.',
        type: NotificationType.assignment,
      );
      await NotificationService().send(
        recipientUserIds: await _proctors(),
        title: 'Inactive student dropped',
        message: '$name (${data['studentId']}) was dropped after ${data['zoneSummary']}, approved by ${AppSession().fullName}. They are now in the inactive archive.',
        type: NotificationType.assignment,
      );
      return;
    }
    if (approve && stillMentor) {
      await NotificationService().send(
        recipientUserIds: [student['accountUserId'] as String?],
        title: 'Your mentor is changing',
        message: 'Your department will assign you a new mentor soon.',
        type: NotificationType.assignment,
      );
      await NotificationService().send(
        recipientUserIds: await _staffOf(data['departmentId'] as String?, RbacService.coordinatorId),
        title: 'Student needs a new mentor',
        message: '$name (${data['studentId']}) was dropped by ${data['mentorName']} and is in the serious risk zone. Please assign a new mentor.',
        type: NotificationType.assignment,
      );
    }
  }

  /// After a drop: the old mentor's pending counselling requests for the
  /// student wait for the next mentor (they move over on assignment), and
  /// meetings still scheduled with the old mentor are cancelled.
  Future<void> _releaseMentoring(String studentDocId, String mentorId) async {
    final batch = _firestore.batch();
    final requests = await _firestore
        .collection('counsellingRequests')
        .where('universityId', isEqualTo: _uni)
        .where('studentDocId', isEqualTo: studentDocId)
        .where('mentorId', isEqualTo: mentorId)
        .get();
    for (final d in requests.docs) {
      if (d.data()['status'] != CounsellingStatus.pending) continue;
      batch.update(d.reference, {'mentorId': '', 'mentorName': '', 'awaitingMentor': true});
    }
    final meetings = await _firestore
        .collection('meetings')
        .where('universityId', isEqualTo: _uni)
        .where('studentDocId', isEqualTo: studentDocId)
        .where('mentorId', isEqualTo: mentorId)
        .get();
    for (final d in meetings.docs) {
      if (d.data()['status'] != MeetingStatus.scheduled) continue;
      batch.update(d.reference, {
        'status': MeetingStatus.cancelled,
        'notes': 'Cancelled: the mentor no longer mentors this student.',
        'cancelledAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<List<String>> _proctors() async {
    final snap = await _firestore.collection('users').where('universityId', isEqualTo: _uni).where('roleId', isEqualTo: RbacService.proctorId).get();
    return snap.docs.map((d) => d.id).toList();
  }

  /// Users of [roleId] in department [dept] of this university.
  Future<List<String>> _staffOf(String? dept, String roleId) async {
    if (dept == null || dept.isEmpty) return const [];
    final snap = await _firestore
        .collection('users')
        .where('universityId', isEqualTo: _uni)
        .where('roleId', isEqualTo: roleId)
        .where('departmentId', isEqualTo: dept)
        .get();
    return snap.docs.map((d) => d.id).toList();
  }
}
