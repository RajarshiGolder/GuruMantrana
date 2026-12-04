import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../models/guardian_message.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'guardian_card_service.dart';

/// Messages from a mentor to their mentees' guardians.
///
/// Mantrana does not send email or SMS itself yet (that needs a paid
/// provider). The mentor's own email / SMS app sends them, and this service
/// keeps one record per student, with `status: 'sent_by_mentor_app'`. When a
/// provider is connected, records can be written with `status: 'queued'` and
/// delivered by a server function instead.
class GuardianMessageService {
  static final GuardianMessageService _instance = GuardianMessageService._internal();
  factory GuardianMessageService() => _instance;
  GuardianMessageService._internal();

  static const collection = 'guardianMessages';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Only mentors message guardians (of their own mentees).
  bool get canSend => RbacService().hasRole && RbacService().currentRole.id == RbacService.mentorId && AppSession().userId != null;

  /// Records a message for each student whose guardians it went to, then
  /// refreshes their guardian cards. [students] maps doc id -> record.
  Future<void> record({
    required Map<String, Map<String, dynamic>> students,
    required List<GuardianContact> contacts,
    required String channel,
    required String subject,
    required String body,
  }) async {
    if (!canSend) throw Exception('Only mentors can message guardians.');
    if (body.trim().isEmpty) throw Exception('Write a message.');
    if (contacts.isEmpty) throw Exception('None of the selected guardians has a ${channel == GuardianChannel.sms ? 'phone number' : 'email address'}.');
    final me = AppSession().userId!;
    for (final d in students.values) {
      if (d['assignedMentorId'] != me) throw Exception('${d['fullName']} is not your mentee.');
    }

    final byStudent = <String, List<GuardianContact>>{};
    for (final c in contacts) {
      (byStudent[c.studentDocId] ??= []).add(c);
    }
    final batch = _firestore.batch();
    for (final e in byStudent.entries) {
      final d = students[e.key]!;
      batch.set(_firestore.collection(collection).doc(), {
        'universityId': d['universityId'],
        'departmentId': d['departmentId'],
        'studentDocId': e.key,
        'studentName': d['fullName'],
        'mentorId': me,
        'mentorName': AppSession().fullName,
        'channel': channel,
        'subject': subject.trim(),
        'body': body.trim(),
        'recipients': [for (final c in e.value) c.toMap()],
        'status': 'sent_by_mentor_app',
        'sentAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    for (final id in byStudent.keys) {
      await GuardianCardService().refresh(id);
    }
    await AuditService().log(
      module: AuditModule.mentoring,
      action: 'Messaged guardians',
      target: '${byStudent.length} student(s)',
      details: '${GuardianChannel.label(channel)} to ${contacts.length} guardian(s): ${subject.trim().isEmpty ? body.trim().split('\n').first : subject.trim()}',
    );
  }

  /// A student's guardian messages, newest first.
  Stream<List<GuardianMessage>> streamForStudent(String studentDocId) => _firestore
      .collection(collection)
      .where('universityId', isEqualTo: AppSession().requireUniversityId)
      .where('studentDocId', isEqualTo: studentDocId)
      .snapshots()
      .map((s) => s.docs.map(GuardianMessage.fromDoc).toList()
        ..sort((a, b) => (b.sentAt ?? DateTime(9999)).compareTo(a.sentAt ?? DateTime(9999))));
}
