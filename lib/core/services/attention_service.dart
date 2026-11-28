import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../auth/rbac_service.dart';
import '../models/assessment_models.dart';
import '../models/attention.dart';
import '../models/mentoring_models.dart';
import '../models/section_models.dart';
import '../session/app_session.dart';
import 'notification_service.dart';

/// Keeps each student's automatic attention status up to date from their
/// assessment marks, and raises alerts:
/// - entering the warning zone: the student and their mentor are notified;
/// - serious attention: a counselling request goes to the mentor (unless an
///   automatic one is still open), and the mentor, student and department
///   coordinator are notified.
class AttentionService {
  static final AttentionService _instance = AttentionService._internal();
  factory AttentionService() => _instance;
  AttentionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Recomputes and stores one student's attention status. Never throws: a
  /// failure must not undo the marks that were just saved.
  Future<StudentAttention?> refresh(String studentDocId) async {
    try {
      final ref = _firestore.collection('students').doc(studentDocId);
      final student = (await ref.get()).data();
      if (student == null) return null;
      final universityId = student['universityId'] as String?;

      final sectionSnap = await _firestore
          .collection('sections')
          .where('universityId', isEqualTo: universityId)
          .where('studentDocIds', arrayContains: studentDocId)
          .get();
      final sections = sectionSnap.docs.map(CourseSection.fromFirestore).toList();
      final courseIds = sections.map((s) => s.courseDocId).toSet();
      final courses = {
        for (final id in courseIds) id: (await _firestore.collection('courses').doc(id).get()).data(),
      };
      final pairs = [
        for (final s in sections) (s, MarkDistribution.fromList(courses[s.courseDocId]?['distribution'])),
      ];

      final previous = StudentAttention.fromMap(student['attention']);
      final current = StudentAttention.evaluate(studentDocId, pairs);
      if (previous.level != current.level || previous.summary != current.summary) {
        await ref.update({
          'attention': {...current.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
        });
      }
      await _alert(studentDocId, student, previous, current);
      return current;
    } catch (e) {
      debugPrint('Attention refresh failed for $studentDocId: $e');
      return null;
    }
  }

  Future<void> _alert(String studentDocId, Map<String, dynamic> student, StudentAttention previous, StudentAttention current) async {
    final name = (student['fullName'] as String?) ?? 'A student';
    final mentorId = student['assignedMentorId'] as String?;
    final account = student['accountUserId'] as String?;

    final newSerious = current.newSeriousSince(previous);
    if (newSerious.isNotEmpty) {
      final reasons = newSerious.map((r) => r.text).join('; ');
      final requested = await _requestCounselling(studentDocId, student, current);
      await NotificationService().send(
        recipientUserIds: [mentorId],
        title: 'Student needs serious attention',
        message: '$name scored below 40%: $reasons.${requested ? ' A counselling request has been created.' : ''}',
        type: NotificationType.counselling,
      );
      await NotificationService().send(
        recipientUserIds: [account],
        title: 'Your marks need serious attention',
        message: 'Below 40% in $reasons.${mentorId != null ? ' Your mentor has been asked to counsel you.' : ''}',
        type: NotificationType.grade,
      );
      await NotificationService().send(
        recipientUserIds: await _coordinatorsOf(student),
        title: 'Student needs serious attention',
        message: '$name (${student['studentId'] ?? ''}): $reasons.${mentorId == null ? ' No mentor is assigned.' : ''}',
        type: NotificationType.counselling,
      );
      return;
    }

    if (current.level == AttentionLevel.warning && previous.level == AttentionLevel.none) {
      final reasons = current.reasons.map((r) => r.text).join('; ');
      await NotificationService().send(
        recipientUserIds: [account],
        title: 'You are in the warning zone',
        message: 'Below 60% in $reasons. Talk to your mentor or teacher about improving.',
        type: NotificationType.grade,
      );
      await NotificationService().send(
        recipientUserIds: [mentorId],
        title: 'Mentee in the warning zone',
        message: '$name is below 60% in $reasons.',
        type: NotificationType.grade,
      );
    }
  }

  /// Creates an automatic counselling request to the student's mentor,
  /// unless one is still pending. Returns true when a request exists.
  Future<bool> _requestCounselling(String studentDocId, Map<String, dynamic> student, StudentAttention attention) async {
    final mentorId = student['assignedMentorId'] as String?;
    if (mentorId == null || mentorId.isEmpty) return false;
    final universityId = student['universityId'] as String?;
    final open = await _firestore
        .collection('counsellingRequests')
        .where('universityId', isEqualTo: universityId)
        .where('studentDocId', isEqualTo: studentDocId)
        .get();
    final hasOpenAuto = open.docs.any((d) => d.data()['autoGenerated'] == true && d.data()['status'] == CounsellingStatus.pending);
    if (hasOpenAuto) return true;

    final serious = attention.reasons.where((r) => r.level == AttentionLevel.serious).map((r) => r.text).toList();
    final warning = attention.reasons.where((r) => r.level == AttentionLevel.warning).map((r) => r.text).toList();
    await _firestore.collection('counsellingRequests').add({
      'universityId': universityId,
      'departmentId': student['departmentId'],
      'studentDocId': studentDocId,
      'studentName': student['fullName'],
      'studentId': student['studentId'],
      'mentorId': mentorId,
      'mentorName': student['assignedMentorName'],
      'requestedById': AppSession().userId,
      'requestedByName': 'Automatic alert',
      'requestedByRole': 'Mantrana',
      'subject': 'Serious attention: marks below 40%',
      'category': 'Academic Performance',
      'message': [
        'Below 40%: ${serious.join('; ')}.',
        if (warning.isNotEmpty) 'Below 60%: ${warning.join('; ')}.',
        'Raised automatically when marks were entered.',
      ].join('\n'),
      'status': CounsellingStatus.pending,
      'autoGenerated': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  Future<List<String>> _coordinatorsOf(Map<String, dynamic> student) async {
    final dept = student['departmentId'] as String?;
    if (dept == null) return const [];
    final snap = await _firestore
        .collection('users')
        .where('universityId', isEqualTo: student['universityId'])
        .where('roleId', isEqualTo: RbacService.coordinatorId)
        .where('departmentId', isEqualTo: dept)
        .get();
    return snap.docs.map((d) => d.id).toList();
  }
}
