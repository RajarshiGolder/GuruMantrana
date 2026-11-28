import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../models/mentoring_models.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'section_service.dart';
import 'notification_service.dart';
import 'guardian_card_service.dart';

/// Counselling requests and mentoring meetings.
///
/// Who may do what:
/// - A student requests counselling for themselves and sees their own
///   requests and meetings.
/// - Staff who can view students (e.g. coordinators) request counselling for
///   students in their scope and see their department's activity.
/// - Only a student's assigned mentor answers requests and schedules,
///   completes or cancels that student's meetings.
class MentoringService {
  static final MentoringService _instance = MentoringService._internal();
  factory MentoringService() => _instance;
  MentoringService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const requestsCollection = 'counsellingRequests';
  static const meetingsCollection = 'meetings';

  String get _universityId => AppSession().requireUniversityId;
  String get _me => AppSession().userId ?? '__no_user__';

  Query<Map<String, dynamic>> _scoped(String collection) =>
      _firestore.collection(collection).where('universityId', isEqualTo: _universityId);

  /// Loads a student record of the current university.
  Future<Map<String, dynamic>> _student(String studentDocId) async {
    final snap = await _firestore.collection('students').doc(studentDocId).get();
    final data = snap.data();
    if (data == null || data['universityId'] != _universityId) {
      throw Exception('Student not found in your university.');
    }
    return data;
  }

  Future<DocumentReference<Map<String, dynamic>>> _owned(String collection, String id) async {
    final ref = _firestore.collection(collection).doc(id);
    final data = (await ref.get()).data();
    if (data == null || data['universityId'] != _universityId) {
      throw Exception('Record not found in your university.');
    }
    return ref;
  }

  bool get _isDepartmentScoped {
    final rbac = RbacService();
    return rbac.hasRole && rbac.currentRole.defaultDataScope == 'Department';
  }

  /// Checks the signed-in user may act for this student: as the student,
  /// as a teacher of one of the student's course sections, or as staff who
  /// can view students in their scope.
  Future<void> _checkCanRequestFor(String studentDocId, Map<String, dynamic> student) async {
    final myStudent = AppSession().studentDocId;
    if (myStudent != null) {
      if (myStudent != studentDocId) throw Exception('You can only request counselling for yourself.');
      return;
    }
    if (await SectionService().teachesStudent(studentDocId)) return;
    final rbac = RbacService();
    if (!rbac.can('students', RbacAction.view)) {
      throw Exception('You do not have permission to request counselling for students.');
    }
    if (_isDepartmentScoped && student['departmentId'] != AppSession().departmentId) {
      throw Exception('You can only request counselling for students in your department.');
    }
  }

  /// Ensures the signed-in user is this student's assigned mentor.
  void _checkIsMentor(String? mentorId) {
    if (mentorId == null || mentorId != _me) {
      throw Exception('Only the student\'s assigned mentor can do this.');
    }
  }

  // ---------------------------------------------------------------------------
  // Counselling requests
  // ---------------------------------------------------------------------------

  Future<void> requestCounselling({
    required String studentDocId,
    required String subject,
    required String category,
    required String message,
  }) async {
    if (subject.trim().isEmpty || message.trim().isEmpty) {
      throw Exception('Add a subject and a message.');
    }
    final student = await _student(studentDocId);
    await _checkCanRequestFor(studentDocId, student);
    final mentorId = student['assignedMentorId'] as String?;
    if (mentorId == null || mentorId.isEmpty) {
      throw Exception('This student has no mentor assigned yet, so there is no one to send the request to.');
    }

    final rbac = RbacService();
    await _firestore.collection(requestsCollection).add({
      'universityId': _universityId,
      'departmentId': student['departmentId'],
      'studentDocId': studentDocId,
      'studentName': student['fullName'],
      'studentId': student['studentId'],
      'mentorId': mentorId,
      'mentorName': student['assignedMentorName'],
      'requestedById': AppSession().userId,
      'requestedByName': AppSession().fullName,
      'requestedByRole': rbac.hasRole ? rbac.currentRole.name : '',
      'subject': subject.trim(),
      'category': category,
      'message': message.trim(),
      'status': CounsellingStatus.pending,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await AuditService().log(
      module: AuditModule.mentoring,
      action: 'Requested counselling',
      target: '${student['fullName']} (${student['studentId']})',
      details: '$category: ${subject.trim()}',
      departmentId: student['departmentId'] as String?,
    );
    final byStudent = AppSession().studentDocId != null;
    await NotificationService().send(
      recipientUserIds: [mentorId],
      title: 'New counselling request',
      message: byStudent
          ? '${student['fullName']} asked for counselling: ${subject.trim()}'
          : '${AppSession().fullName} asked you to counsel ${student['fullName']}: ${subject.trim()}',
      type: NotificationType.counselling,
    );
  }

  /// The login account of a student, if they have one.
  Future<String?> _studentAccount(String? studentDocId) async {
    if (studentDocId == null) return null;
    final data = (await _firestore.collection('students').doc(studentDocId).get()).data();
    return data?['accountUserId'] as String?;
  }

  /// The mentor declines a pending request with a reply.
  Future<void> declineRequest(String requestId, String response) async {
    final ref = await _owned(requestsCollection, requestId);
    final data = (await ref.get()).data()!;
    _checkIsMentor(data['mentorId'] as String?);
    if (data['status'] != CounsellingStatus.pending) throw Exception('This request has already been answered.');
    await ref.update({
      'status': CounsellingStatus.declined,
      'mentorResponse': response.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await NotificationService().send(
      recipientUserIds: [await _studentAccount(data['studentDocId'] as String?), data['requestedById'] as String?],
      title: 'Counselling request declined',
      message: '${AppSession().fullName} replied to "${data['subject']}": ${response.trim()}',
      type: NotificationType.counselling,
    );
  }

  String _when(DateTime d) => '${d.day}/${d.month}/${d.year} at ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  // ---------------------------------------------------------------------------
  // Meetings
  // ---------------------------------------------------------------------------

  /// Schedules a meeting with one of the mentor's own mentees. When
  /// [counsellingRequestId] is given, that request is accepted and linked.
  Future<void> scheduleMeeting({
    required String studentDocId,
    required String title,
    required DateTime dateTime,
    required int durationMinutes,
    required String mode,
    required String location,
    String agenda = '',
    String? counsellingRequestId,
  }) async {
    if (title.trim().isEmpty) throw Exception('Add a meeting title.');
    final student = await _student(studentDocId);
    _checkIsMentor(student['assignedMentorId'] as String?);

    final batch = _firestore.batch();
    final meetingRef = _firestore.collection(meetingsCollection).doc();
    batch.set(meetingRef, {
      'universityId': _universityId,
      'departmentId': student['departmentId'],
      'studentDocId': studentDocId,
      'studentName': student['fullName'],
      'studentId': student['studentId'],
      'mentorId': _me,
      'mentorName': AppSession().fullName,
      'title': title.trim(),
      'agenda': agenda.trim(),
      'mode': mode,
      'location': location.trim(),
      'dateTime': Timestamp.fromDate(dateTime),
      'durationMinutes': durationMinutes,
      'status': MeetingStatus.scheduled,
      'counsellingRequestId': counsellingRequestId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    String? requesterId;
    if (counsellingRequestId != null) {
      final reqRef = await _owned(requestsCollection, counsellingRequestId);
      final req = (await reqRef.get()).data()!;
      _checkIsMentor(req['mentorId'] as String?);
      requesterId = req['requestedById'] as String?;
      batch.update(reqRef, {
        'status': CounsellingStatus.accepted,
        'meetingId': meetingRef.id,
        'mentorResponse': 'Meeting scheduled: ${title.trim()}',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    await NotificationService().send(
      recipientUserIds: [student['accountUserId'] as String?, requesterId],
      title: 'Meeting scheduled',
      message: '${AppSession().fullName} scheduled "${title.trim()}" with ${student['fullName']} on ${_when(dateTime)}'
          '${location.trim().isEmpty ? '' : ' ($mode, ${location.trim()})'}.',
      type: NotificationType.meeting,
    );
  }

  /// Records the outcome of a meeting. A linked counselling request is
  /// marked completed.
  Future<void> completeMeeting(String meetingId, {required String notes, String agreedActions = ''}) async {
    if (notes.trim().isEmpty) throw Exception('Add notes about what was discussed.');
    final ref = await _owned(meetingsCollection, meetingId);
    final data = (await ref.get()).data()!;
    _checkIsMentor(data['mentorId'] as String?);

    final batch = _firestore.batch();
    batch.update(ref, {
      'status': MeetingStatus.completed,
      'notes': notes.trim(),
      'agreedActions': agreedActions.trim(),
      'completedAt': FieldValue.serverTimestamp(),
    });
    final requestId = data['counsellingRequestId'] as String?;
    if (requestId != null) {
      batch.update(_firestore.collection(requestsCollection).doc(requestId), {
        'status': CounsellingStatus.completed,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    final studentDocId = data['studentDocId'] as String?;
    if (studentDocId != null) await GuardianCardService().refresh(studentDocId);
    await AuditService().log(
      module: AuditModule.mentoring,
      action: 'Completed mentoring meeting',
      target: '${data['studentName']} (${data['studentId']})',
      details: '${data['title']}',
      departmentId: data['departmentId'] as String?,
    );
    await NotificationService().send(
      recipientUserIds: [await _studentAccount(data['studentDocId'] as String?)],
      title: 'Meeting notes added',
      message: '${AppSession().fullName} recorded notes for "${data['title']}"${agreedActions.trim().isEmpty ? '.' : '. Agreed: ${agreedActions.trim()}'}',
      type: NotificationType.meeting,
    );
  }

  Future<void> cancelMeeting(String meetingId, String reason) async {
    final ref = await _owned(meetingsCollection, meetingId);
    final data = (await ref.get()).data()!;
    _checkIsMentor(data['mentorId'] as String?);
    await ref.update({
      'status': MeetingStatus.cancelled,
      'notes': reason.trim().isEmpty ? null : 'Cancelled: ${reason.trim()}',
      'cancelledAt': FieldValue.serverTimestamp(),
    });
    await NotificationService().send(
      recipientUserIds: [await _studentAccount(data['studentDocId'] as String?)],
      title: 'Meeting cancelled',
      message: '${AppSession().fullName} cancelled "${data['title']}"${reason.trim().isEmpty ? '.' : ': ${reason.trim()}'}',
      type: NotificationType.meeting,
    );
  }

  // ---------------------------------------------------------------------------
  // Streams (newest first)
  // ---------------------------------------------------------------------------

  /// Which records the signed-in user sees: their own as a student, their
  /// mentees' as a mentor, or their scope's as staff.
  Query<Map<String, dynamic>> _visible(String collection, {bool asMentor = false}) {
    final query = _scoped(collection);
    final myStudent = AppSession().studentDocId;
    if (myStudent != null) return query.where('studentDocId', isEqualTo: myStudent);
    if (asMentor) return query.where('mentorId', isEqualTo: _me);
    if (_isDepartmentScoped) {
      return query.where('departmentId', isEqualTo: AppSession().departmentId ?? '__no_department__');
    }
    return query;
  }

  Stream<List<CounsellingRequest>> streamRequests({bool asMentor = false}) {
    return _visible(requestsCollection, asMentor: asMentor).snapshots().map((s) =>
        s.docs.map(CounsellingRequest.fromFirestore).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  /// Requests about one student (e.g. for a coordinator's student view).
  Stream<List<CounsellingRequest>> streamRequestsForStudent(String studentDocId) {
    return _scoped(requestsCollection).where('studentDocId', isEqualTo: studentDocId).snapshots().map((s) =>
        s.docs.map(CounsellingRequest.fromFirestore).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  Stream<List<MentoringMeeting>> streamMeetings({bool asMentor = false}) {
    return _visible(meetingsCollection, asMentor: asMentor).snapshots().map((s) =>
        s.docs.map(MentoringMeeting.fromFirestore).toList()..sort((a, b) => b.dateTime.compareTo(a.dateTime)));
  }
}
