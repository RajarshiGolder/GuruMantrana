import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../auth/rbac_service.dart';
import '../models/inactivity.dart';
import '../auth/rbac_models.dart';
import '../data/live_query_cache.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'guardian_card_service.dart';
import 'notification_service.dart';

/// Records student activity, and brings students back who were dropped for
/// being inactive: the student applies, the Proctor decides, and an approved
/// student returns to their department without a mentor.
class InactivityService {
  static final InactivityService _instance = InactivityService._internal();
  factory InactivityService() => _instance;
  InactivityService._internal();

  static const collection = 'reactivationRequests';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String get _uni => AppSession().requireUniversityId;

  bool get isProctor => RbacService().hasRole && RbacService().currentRole.id == RbacService.proctorId;

  // ---------------------------------------------------------------------------
  // Activity
  // ---------------------------------------------------------------------------

  /// The student did something (a meeting was held, marks were entered).
  /// Never throws: it must not stop the action that caused it.
  Future<void> markActive(String studentDocId) async {
    try {
      await _firestore.collection('students').doc(studentDocId).update({'lastActiveAt': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint('Activity was not recorded for $studentDocId: $e');
    }
  }

  DateTime? _markedSelf;

  /// The signed-in student opened their portal (written at most twice a day).
  Future<void> markSelf() async {
    final id = AppSession().studentDocId;
    if (id == null || id.isEmpty) return;
    final last = _markedSelf;
    if (last != null && DateTime.now().difference(last) < const Duration(hours: 12)) return;
    _markedSelf = DateTime.now();
    await markActive(id);
  }

  // ---------------------------------------------------------------------------
  // Coming back
  // ---------------------------------------------------------------------------

  List<ReactivationRequest> _list(QuerySnapshot<Map<String, dynamic>> s) => s.docs.map(ReactivationRequest.fromDoc).toList()
    ..sort((a, b) => (b.createdAt ?? DateTime(9999)).compareTo(a.createdAt ?? DateTime(9999)));

  /// The signed-in student's own applications.
  Stream<List<ReactivationRequest>> streamMine() => _firestore
      .collection(collection)
      .where('universityId', isEqualTo: _uni)
      .where('studentDocId', isEqualTo: AppSession().studentDocId ?? '__none__')
      .snapshots()
      .map(_list);

  /// Every application (the department's, for department-scoped staff).
  Stream<List<ReactivationRequest>> streamForReview() {
    var q = _firestore.collection(collection).where('universityId', isEqualTo: _uni);
    final rbac = RbacService();
    final scoped = rbac.hasRole && rbac.currentRole.defaultDataScope == 'Department';
    if (scoped) {
      q = q.where('departmentId', isEqualTo: AppSession().departmentId ?? '__none__');
    }
    return LiveQueryCache()
        .share('reactivation|$_uni|${scoped ? (AppSession().departmentId ?? '__none__') : '*'}', () => q.snapshots())
        .map(_list);
  }

  /// The dropped student asks to continue their studies.
  Future<void> apply(String reason) async {
    final id = AppSession().studentDocId;
    if (id == null) throw Exception('Only students can apply.');
    if (reason.trim().length < 10) throw Exception('Explain why you want to continue (at least 10 characters).');
    final student = (await _firestore.collection('students').doc(id).get()).data();
    if (student == null || student['archived'] != true || student['archiveKind'] != archiveKindInactive) {
      throw Exception('Your studies are not paused.');
    }
    final mine = await _firestore.collection(collection).where('universityId', isEqualTo: _uni).where('studentDocId', isEqualTo: id).get();
    if (mine.docs.any((d) => d.data()['status'] == ReactivationRequest.pending)) {
      throw Exception('You have already applied. Please wait for the Proctor.');
    }
    await _firestore.collection(collection).add({
      'universityId': _uni,
      'departmentId': student['departmentId'],
      'studentDocId': id,
      'studentName': student['fullName'],
      'studentId': student['studentId'],
      'reason': reason.trim(),
      'status': ReactivationRequest.pending,
      'createdAt': FieldValue.serverTimestamp(),
    });
    // Students may not list staff accounts, so the Proctor sees the
    // application on the Inactive Students page.
  }

  /// The Proctor answers an application.
  Future<void> decide(ReactivationRequest request, {required bool approve, String note = ''}) async {
    if (!isProctor) throw Exception('Only the Proctor can decide this.');
    if (!approve && note.trim().isEmpty) throw Exception('Say why the application is declined.');
    final ref = _firestore.collection(collection).doc(request.id);
    final batch = _firestore.batch()
      ..update(ref, {
        'status': approve ? ReactivationRequest.approved : ReactivationRequest.declined,
        'decisionNote': note.trim(),
        'decidedById': AppSession().userId,
        'decidedByName': AppSession().fullName,
        'decidedAt': FieldValue.serverTimestamp(),
      });
    await _finish(batch, request.studentDocId, approve: approve, note: note);
  }

  /// The Proctor brings a student back who applied in person.
  Future<void> reactivate(String studentDocId, {String note = ''}) async {
    if (!isProctor) throw Exception('Only the Proctor can decide this.');
    final student = (await _firestore.collection('students').doc(studentDocId).get()).data() ?? const {};
    final batch = _firestore.batch()
      ..set(_firestore.collection(collection).doc(), {
        'universityId': _uni,
        'departmentId': student['departmentId'],
        'studentDocId': studentDocId,
        'studentName': student['fullName'],
        'studentId': student['studentId'],
        'reason': 'Applied to the Proctor in person.',
        'status': ReactivationRequest.approved,
        'decisionNote': note.trim(),
        'decidedById': AppSession().userId,
        'decidedByName': AppSession().fullName,
        'decidedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    await _finish(batch, studentDocId, approve: true, note: note);
  }

  Future<void> _finish(WriteBatch batch, String studentDocId, {required bool approve, required String note}) async {
    final ref = _firestore.collection('students').doc(studentDocId);
    final student = (await ref.get()).data();
    if (student == null || student['universityId'] != _uni) throw Exception('Student not found.');
    if (approve) {
      if (student['archived'] != true || student['archiveKind'] != archiveKindInactive) {
        throw Exception('This student is not in the inactive archive.');
      }
      batch.update(ref, {
        'archived': false,
        'archivedAt': FieldValue.delete(),
        'archiveReason': FieldValue.delete(),
        'archiveKind': FieldValue.delete(),
        'inactiveRequestId': FieldValue.delete(),
        'statusBeforeArchive': FieldValue.delete(),
        'studentStatus': 'Active',
        'restoredAt': FieldValue.serverTimestamp(),
        'lastActiveAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    if (approve) await GuardianCardService().refresh(studentDocId);

    final name = '${student['fullName']} (${student['studentId']})';
    final dept = student['departmentId'] as String?;
    await AuditService().log(
      module: AuditModule.students,
      action: approve ? 'Reactivated inactive student' : 'Declined reactivation',
      target: name,
      details: note.trim(),
      departmentId: dept,
    );
    await NotificationService().send(
      recipientUserIds: [student['accountUserId'] as String?],
      title: approve ? 'Welcome back' : 'Application declined',
      message: approve ? 'The Proctor approved your application. Your department will assign you a mentor.' : 'The Proctor declined your application: ${note.trim()}',
      type: NotificationType.assignment,
    );
    if (!approve) return;
    try {
      for (final role in [RbacService.coordinatorId, RbacService.deptHeadId]) {
        final staff = await _firestore
            .collection('users')
            .where('universityId', isEqualTo: _uni)
            .where('roleId', isEqualTo: role)
            .where('departmentId', isEqualTo: dept)
            .get();
        await NotificationService().send(
          recipientUserIds: [for (final d in staff.docs) d.id],
          title: 'Student has returned',
          message: '$name was reactivated by the Proctor and has no mentor yet. Please assign one.',
          type: NotificationType.assignment,
        );
      }
    } catch (e) {
      debugPrint('Return notice failed: $e');
    }
  }
}
