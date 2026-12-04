import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../models/attention.dart';
import '../models/mentoring_score.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'section_service.dart';

/// The mentoring score: every student starts at 100; course grades, risk
/// zones, teacher feedback, proctor office records and mentoring session
/// ratings move it up or down. Every change is kept in `scoreEvents`, so the
/// score can always be explained years later.
class MentoringScoreService {
  static final MentoringScoreService _instance = MentoringScoreService._internal();
  factory MentoringScoreService() => _instance;
  MentoringScoreService._internal();

  static const eventsCollection = 'scoreEvents';
  static const rulesCollection = 'scoreRules';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Map<String, ScoreRules> _rulesCache = {};

  // ---------------------------------------------------------------------------
  // Point rules
  // ---------------------------------------------------------------------------

  Future<ScoreRules> rules({String? universityId, bool fresh = false}) async {
    final uni = universityId ?? AppSession().universityId;
    if (uni == null) return ScoreRules.defaults;
    if (!fresh && _rulesCache.containsKey(uni)) return _rulesCache[uni]!;
    try {
      final doc = await _firestore.collection(rulesCollection).doc(uni).get();
      return _rulesCache[uni] = ScoreRules.fromMap(doc.data()?['rules'] as Map<String, dynamic>?);
    } catch (_) {
      return ScoreRules.defaults;
    }
  }

  bool get canEditRules {
    final rbac = RbacService();
    return rbac.hasRole && (rbac.currentRole.id == RbacService.proctorId || rbac.currentRole.tier == RoleTier.platform);
  }

  Future<void> saveRules(ScoreRules rules) async {
    if (!canEditRules) throw Exception('Only the Proctor can change the mentoring score rules.');
    final problems = rules.problems();
    if (problems.isNotEmpty) throw Exception(problems.first);
    final uni = AppSession().requireUniversityId;
    await _firestore.collection(rulesCollection).doc(uni).set({
      'universityId': uni,
      'rules': rules.toMap(),
      'updatedByName': AppSession().fullName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _rulesCache[uni] = rules;
    await AuditService().log(module: AuditModule.students, action: 'Changed mentoring score rules', target: 'Mentoring score');
  }

  // ---------------------------------------------------------------------------
  // Reading
  // ---------------------------------------------------------------------------

  /// A student's score history, newest first.
  Stream<List<ScoreEvent>> streamEvents(String studentDocId) {
    final uni = AppSession().requireUniversityId;
    return _firestore
        .collection(eventsCollection)
        .where('universityId', isEqualTo: uni)
        .where('studentDocId', isEqualTo: studentDocId)
        .snapshots()
        .map((s) => s.docs.map(ScoreEvent.fromDoc).toList()
          ..sort((a, b) => (b.createdAt ?? DateTime(9999)).compareTo(a.createdAt ?? DateTime(9999))));
  }

  // ---------------------------------------------------------------------------
  // Recording
  // ---------------------------------------------------------------------------

  /// Adds [points] to a student's score and records why. The score and the
  /// history entry are written together.
  Future<void> _record(
    String studentDocId, {
    required String category,
    required double points,
    required String reason,
    String comment = '',
    String? sourceKey,
    String? byName,
  }) async {
    if (points == 0 && sourceKey != null) return;
    final studentRef = _firestore.collection('students').doc(studentDocId);
    final eventRef = _firestore.collection(eventsCollection).doc();
    await _firestore.runTransaction((tx) async {
      final student = (await tx.get(studentRef)).data();
      if (student == null) throw Exception('Student not found.');
      final after = MentoringScore.apply(MentoringScore.of(student), points);
      // lastScoreEventId ties the new score to this history entry; the
      // security rules accept a score change only with it.
      tx.update(studentRef, {
        'mentoringScore': after,
        'mentoringScoreUpdatedAt': FieldValue.serverTimestamp(),
        'lastScoreEventId': eventRef.id,
      });
      tx.set(eventRef, {
        'universityId': student['universityId'],
        'departmentId': student['departmentId'],
        'studentDocId': studentDocId,
        'category': category,
        'points': points,
        'scoreAfter': after,
        'reason': reason,
        'comment': comment,
        'sourceKey': ?sourceKey,
        'byId': AppSession().userId,
        'byName': byName ?? AppSession().fullName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Makes the automatic entries of one [category] match [desired]
  /// (sourceKey -> points and reason). Each key's entries add up to its
  /// desired points: a change records only the difference, and a key that
  /// is no longer wanted is given back. [onlyKeys] limits the sync to those
  /// keys (e.g. one section's grade). Never throws.
  Future<void> _sync(String studentDocId, String universityId, String category, Map<String, (double, String)> desired, {String byName = 'Automatic', Set<String>? onlyKeys}) async {
    try {
      final existing = await _firestore
          .collection(eventsCollection)
          .where('universityId', isEqualTo: universityId)
          .where('studentDocId', isEqualTo: studentDocId)
          .where('category', isEqualTo: category)
          .get();
      final sums = <String, double>{};
      for (final d in existing.docs) {
        final key = d.data()['sourceKey'] as String?;
        if (key == null) continue;
        sums[key] = (sums[key] ?? 0) + ((d.data()['points'] as num?)?.toDouble() ?? 0);
      }
      final keys = onlyKeys ?? {...sums.keys, ...desired.keys};
      for (final key in keys) {
        final want = desired[key]?.$1 ?? 0;
        final delta = want - (sums[key] ?? 0);
        if (delta.abs() < 0.001) continue;
        final reason = desired[key]?.$2 ?? 'No longer applies: ${key.split(':').skip(1).join(':')}';
        await _record(studentDocId, category: category, points: delta, reason: reason, sourceKey: key, byName: byName);
      }
    } catch (e) {
      debugPrint('Mentoring score sync ($category) failed for $studentDocId: $e');
    }
  }

  /// Course grades: one entry per section, matching its current grade.
  Future<void> syncGrade(String studentDocId, String universityId, String sectionId, String courseTitle, String? letter) async {
    final rules = await this.rules(universityId: universityId);
    await _sync(studentDocId, universityId, ScoreCategory.grade, {
      if (letter != null) 'grade:$sectionId': (rules.forGrade(letter), 'Grade $letter in $courseTitle'),
    }, byName: 'Automatic (grades)', onlyKeys: {'grade:$sectionId'});
  }

  /// Risk zones: one entry per assessment while it is in a zone.
  Future<void> syncZones(String studentDocId, String universityId, StudentAttention attention) async {
    final rules = await this.rules(universityId: universityId);
    await _sync(studentDocId, universityId, ScoreCategory.riskZone, {
      for (final r in attention.reasons)
        'zone:${r.courseCode}|${r.assessment}': (rules.forZone(r.level), '${AttentionLevel.categoryName(r.level)}: ${r.text}'),
    }, byName: 'Automatic (risk zones)');
  }

  /// A mentor's rating of a completed mentoring session (1–5).
  Future<void> rateSession(String studentDocId, int rating, {required String meetingTitle, required String meetingId}) async {
    final rules = await this.rules();
    await _record(studentDocId,
        category: ScoreCategory.sessionRating,
        points: rules.forSession(rating),
        reason: 'Session "$meetingTitle" rated $rating/5',
        sourceKey: 'session:$meetingId');
  }

  /// Whether the signed-in user may give teacher feedback on a student: the
  /// student's mentor, or a teacher of one of their sections.
  Future<bool> canGiveFeedback(Map<String, dynamic> student, String studentDocId) async {
    final me = AppSession().userId;
    if (me == null || RbacService().currentRole.id != RbacService.mentorId) return false;
    if (student['assignedMentorId'] == me) return true;
    return SectionService().teachesStudent(studentDocId);
  }

  /// Teacher feedback: academic and behaviour ratings (1–5) with a comment.
  Future<void> giveFeedback(String studentDocId, Map<String, dynamic> student, {required int academic, required int behaviour, String comment = ''}) async {
    if (!await canGiveFeedback(student, studentDocId)) {
      throw Exception('Only the student\'s mentor or one of their teachers can give feedback.');
    }
    final rules = await this.rules();
    await _record(studentDocId,
        category: ScoreCategory.teacherAcademic,
        points: rules.forFeedback(academic),
        reason: 'Academic performance rated $academic/5',
        comment: comment.trim());
    await _record(studentDocId,
        category: ScoreCategory.teacherBehaviour,
        points: rules.forFeedback(behaviour),
        reason: 'Behaviour rated $behaviour/5',
        comment: comment.trim());
    await AuditService().log(
      module: AuditModule.students,
      action: 'Gave teacher feedback',
      target: '${student['fullName']} (${student['studentId']})',
      details: 'Academic $academic/5, behaviour $behaviour/5',
      departmentId: student['departmentId'] as String?,
    );
  }

  bool get canAddProctorRecord {
    final rbac = RbacService();
    return rbac.hasRole && rbac.currentRole.id == RbacService.proctorId;
  }

  /// A proctor office record: a commendation or a complaint.
  Future<void> addProctorRecord(String studentDocId, Map<String, dynamic> student, {required String type, required String description}) async {
    if (!canAddProctorRecord) throw Exception('Only the Proctor can add proctor office records.');
    if (description.trim().isEmpty) throw Exception('Describe what happened.');
    final rules = await this.rules();
    await _record(studentDocId,
        category: ScoreCategory.proctorRecord,
        points: rules.forProctor(type),
        reason: ProctorRecordType.label(type),
        comment: description.trim());
    await AuditService().log(
      module: AuditModule.students,
      action: 'Added proctor office record',
      target: '${student['fullName']} (${student['studentId']})',
      details: ProctorRecordType.label(type),
      departmentId: student['departmentId'] as String?,
    );
  }
}
