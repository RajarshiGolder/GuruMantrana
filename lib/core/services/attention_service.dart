import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../auth/rbac_service.dart';
import '../models/assessment_models.dart';
import '../models/attention.dart';
import '../models/mentoring_models.dart';
import '../models/section_models.dart';
import '../session/app_session.dart';
import 'notification_service.dart';
import 'risk_zone_service.dart';
import 'mentoring_score_service.dart';

/// Keeps each student's automatic attention status up to date from their
/// assessment marks, and raises alerts:
/// - entering a worse risk zone (moderate or high): the student and their
///   mentor are notified;
/// - the serious zone: a counselling request goes to the mentor (unless an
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
      final courses = {for (final id in courseIds) id: await _course(id)};
      final pairs = [
        for (final s in sections) (s, MarkDistribution.fromList(courses[s.courseDocId]?['distribution'])),
      ];

      final previous = StudentAttention.fromMap(student['attention']);
      // The student's department decides where each risk zone starts.
      final zones = await RiskZoneService().forDepartment(student['departmentId'] as String?, universityId: universityId);
      final current = StudentAttention.evaluate(studentDocId, pairs, zones: zones);
      if (previous.level != current.level || previous.summary != current.summary) {
        await ref.update({
          'attention': {...current.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
        });
      }
      await _alert(studentDocId, student, previous, current, zones);
      // Each assessment in a risk zone costs mentoring score points (given
      // back when it recovers).
      if (universityId != null) await MentoringScoreService().syncZones(studentDocId, universityId, current);
      return current;
    } catch (e) {
      debugPrint('Attention refresh failed for $studentDocId: $e');
      return null;
    }
  }

  /// Course records (with their mark distribution), kept for 5 minutes:
  /// saving a section's marks refreshes every student in it, and they all
  /// share the same course.
  final Map<String, (DateTime, Map<String, dynamic>?)> _courseCache = {};
  Future<Map<String, dynamic>?> _course(String id) async {
    final hit = _courseCache[id];
    if (hit != null && DateTime.now().difference(hit.$1) < const Duration(minutes: 5)) return hit.$2;
    final data = (await _firestore.collection('courses').doc(id).get()).data();
    _courseCache[id] = (DateTime.now(), data);
    return data;
  }

  Future<void> _alert(String studentDocId, Map<String, dynamic> student, StudentAttention previous, StudentAttention current, RiskZones zones) async {
    final name = (student['fullName'] as String?) ?? 'A student';
    final mentorId = student['assignedMentorId'] as String?;
    final account = student['accountUserId'] as String?;
    final seriousZone = _zoneText(zones, AttentionLevel.serious);

    final newSerious = current.newSeriousSince(previous);
    if (newSerious.isNotEmpty) {
      final reasons = newSerious.map((r) => r.text).join('; ');
      final requested = await _requestCounselling(studentDocId, student, current, zones);
      await NotificationService().send(
        recipientUserIds: [mentorId],
        title: 'Student in the serious risk zone',
        message: '$name is in the $seriousZone: $reasons.${requested ? ' A counselling request has been created.' : ''}',
        type: NotificationType.counselling,
      );
      await NotificationService().send(
        recipientUserIds: [account],
        title: 'Your marks are in the serious risk zone',
        message: '$seriousZone: $reasons.${mentorId != null ? ' Your mentor has been asked to counsel you.' : ''}',
        type: NotificationType.grade,
      );
      await NotificationService().send(
        recipientUserIds: await _coordinatorsOf(student),
        title: 'Student in the serious risk zone',
        message: '$name (${student['studentId'] ?? ''}): $reasons.${mentorId == null ? ' No mentor is assigned.' : ''}',
        type: NotificationType.counselling,
      );
      return;
    }

    // Moving into a worse (but not serious) zone: tell the student and mentor.
    if (AttentionLevel.isAtRisk(current.level) &&
        current.level != AttentionLevel.serious &&
        AttentionLevel.rank(current.level) > AttentionLevel.rank(previous.level)) {
      final zone = _zoneText(zones, current.level);
      final reasons = current.reasons.where((r) => r.level == current.level).map((r) => r.text).join('; ');
      await NotificationService().send(
        recipientUserIds: [account],
        title: 'You are in the ${AttentionLevel.categoryName(current.level).toLowerCase()} zone',
        message: '$zone: $reasons. Talk to your mentor or teacher about improving.',
        type: NotificationType.grade,
      );
      await NotificationService().send(
        recipientUserIds: [mentorId],
        title: 'Mentee in the ${AttentionLevel.categoryName(current.level).toLowerCase()} zone',
        message: '$name — $zone: $reasons.',
        type: NotificationType.grade,
      );
    }
  }

  /// e.g. "Serious risk zone (below 40%)".
  static String _zoneText(RiskZones zones, String level) {
    final below = zones.belowFor(level);
    final name = '${AttentionLevel.categoryName(level)} zone';
    return below == null ? name : '$name (below ${below == below.roundToDouble() ? below.toInt() : below}%)';
  }

  /// Creates an automatic counselling request to the student's mentor,
  /// unless one is still pending. Returns true when a request exists.
  Future<bool> _requestCounselling(String studentDocId, Map<String, dynamic> student, StudentAttention attention, RiskZones zones) async {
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

    final lines = [
      for (final level in [AttentionLevel.serious, AttentionLevel.high, AttentionLevel.moderate])
        if (attention.reasons.any((r) => r.level == level))
          '${_zoneText(zones, level)}: ${attention.reasons.where((r) => r.level == level).map((r) => r.text).join('; ')}.',
    ];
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
      'requestedByRole': 'Guru Mantrana',
      'subject': 'Serious risk: ${_zoneText(zones, AttentionLevel.serious)}',
      'category': 'Academic Performance',
      'message': [...lines, 'Raised automatically when marks were entered.'].join('\n'),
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
