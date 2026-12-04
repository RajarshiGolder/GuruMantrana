import 'package:cloud_firestore/cloud_firestore.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'attention.dart';

/// Where a mentoring score change came from.
class ScoreCategory {
  static const grade = 'grade';
  static const riskZone = 'riskZone';
  static const teacherAcademic = 'teacherAcademic';
  static const teacherBehaviour = 'teacherBehaviour';
  static const proctorRecord = 'proctorRecord';
  static const sessionRating = 'sessionRating';

  static String label(String c) => switch (c) {
        grade => 'Course grade',
        riskZone => 'Risk zone',
        teacherAcademic => 'Teacher feedback (academic)',
        teacherBehaviour => 'Teacher feedback (behaviour)',
        proctorRecord => 'Proctor office',
        sessionRating => 'Mentoring session',
        _ => 'Other',
      };

  static IconData icon(String c) => switch (c) {
        grade => Icons.school_outlined,
        riskZone => Icons.warning_amber_rounded,
        teacherAcademic => Icons.menu_book_outlined,
        teacherBehaviour => Icons.emoji_people_outlined,
        proctorRecord => Icons.gavel_outlined,
        sessionRating => Icons.question_answer_outlined,
        _ => Icons.circle_outlined,
      };
}

/// Kinds of proctor office record.
class ProctorRecordType {
  static const commendation = 'commendation';
  static const complaintMinor = 'complaintMinor';
  static const complaintMajor = 'complaintMajor';
  static const complaintSevere = 'complaintSevere';
  static const all = [commendation, complaintMinor, complaintMajor, complaintSevere];

  static String label(String t) => switch (t) {
        commendation => 'Commendation (good review)',
        complaintMinor => 'Complaint: minor',
        complaintMajor => 'Complaint: major',
        complaintSevere => 'Complaint: severe',
        _ => t,
      };
}

/// How many points each event is worth. Each university's Proctor can
/// change them; [defaults] apply until then.
class ScoreRules {
  /// Letter grade -> points when the grade is published.
  final Map<String, double> grades;

  /// Risk level -> points (negative) while an assessment is in that zone.
  final Map<String, double> zones;

  /// Teacher rating 1..5 -> points (index 0 = rating 1), for academics and
  /// behaviour separately.
  final List<double> feedback;

  /// Proctor record type -> points.
  final Map<String, double> proctor;

  /// Mentoring session rating 1..5 -> points.
  final List<double> session;

  const ScoreRules({required this.grades, required this.zones, required this.feedback, required this.proctor, required this.session});

  static const startScore = 100.0;

  static const defaults = ScoreRules(
    grades: {'A+': 3, 'A': 2, 'A-': 2, 'B+': 1, 'B': 1, 'B-': 0, 'C+': 0, 'C': -2, 'D': -4, 'F': -8},
    zones: {AttentionLevel.moderate: -2, AttentionLevel.high: -4, AttentionLevel.serious: -6},
    feedback: [-4, -2, 0, 2, 4],
    proctor: {
      ProctorRecordType.commendation: 5,
      ProctorRecordType.complaintMinor: -5,
      ProctorRecordType.complaintMajor: -10,
      ProctorRecordType.complaintSevere: -15,
    },
    session: [-2, -1, 0, 1, 2],
  );

  double forGrade(String? letter) => letter == null ? 0 : (grades[letter] ?? 0);
  double forZone(String level) => zones[level] ?? 0;
  double forFeedback(int rating) => feedback[(rating - 1).clamp(0, 4)];
  double forProctor(String type) => proctor[type] ?? 0;
  double forSession(int rating) => session[(rating - 1).clamp(0, 4)];

  Map<String, dynamic> toMap() => {
        'grades': grades,
        'zones': zones,
        'feedback': feedback,
        'proctor': proctor,
        'session': session,
      };

  static Map<String, double> _map(Object? m, Map<String, double> fallback) {
    if (m is! Map) return fallback;
    return {for (final k in fallback.keys) k: (m[k] as num?)?.toDouble() ?? fallback[k]!};
  }

  static List<double> _list(Object? l, List<double> fallback) {
    if (l is! List || l.length != fallback.length) return fallback;
    return [for (var i = 0; i < l.length; i++) (l[i] as num?)?.toDouble() ?? fallback[i]];
  }

  factory ScoreRules.fromMap(Map<String, dynamic>? m) {
    if (m == null) return defaults;
    return ScoreRules(
      grades: _map(m['grades'], defaults.grades),
      zones: _map(m['zones'], defaults.zones),
      feedback: _list(m['feedback'], defaults.feedback),
      proctor: _map(m['proctor'], defaults.proctor),
      session: _list(m['session'], defaults.session),
    );
  }

  /// Problems that stop the rules being saved; empty when valid.
  List<String> problems() {
    final out = <String>[];
    void range(String what, double v) {
      if (v.abs() > 50) out.add('$what: use a value between -50 and 50.');
    }

    grades.forEach((k, v) => range('Grade $k', v));
    zones.forEach((k, v) {
      range(AttentionLevel.categoryName(k), v);
      if (v > 0) out.add('${AttentionLevel.categoryName(k)} should take points away (0 or less).');
    });
    for (var i = 0; i < 5; i++) {
      range('Teacher rating ${i + 1}', feedback[i]);
      range('Session rating ${i + 1}', session[i]);
    }
    proctor.forEach((k, v) => range(ProctorRecordType.label(k), v));
    return out;
  }
}

/// One change to a student's mentoring score.
class ScoreEvent {
  final String id;
  final String studentDocId;
  final String category;
  final double points;
  final double scoreAfter;
  final String reason;
  final String comment;
  final String byName;
  final DateTime? createdAt;

  const ScoreEvent({
    required this.id,
    required this.studentDocId,
    required this.category,
    required this.points,
    required this.scoreAfter,
    required this.reason,
    required this.comment,
    required this.byName,
    required this.createdAt,
  });

  factory ScoreEvent.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return ScoreEvent(
      id: doc.id,
      studentDocId: (d['studentDocId'] as String?) ?? '',
      category: (d['category'] as String?) ?? '',
      points: (d['points'] as num?)?.toDouble() ?? 0,
      scoreAfter: (d['scoreAfter'] as num?)?.toDouble() ?? 0,
      reason: (d['reason'] as String?) ?? '',
      comment: (d['comment'] as String?) ?? '',
      byName: (d['byName'] as String?) ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// A student's mentoring score and how to describe it.
class MentoringScore {
  static double of(Map<String, dynamic> student) => (student['mentoringScore'] as num?)?.toDouble() ?? ScoreRules.startScore;

  /// Applying [points] to [current]; the score never drops below 0.
  static double apply(double current, double points) => (current + points) < 0 ? 0 : current + points;

  static String format(double v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);
  static String formatChange(double v) => v > 0 ? '+${format(v)}' : format(v);

  /// A plain-language band for the score.
  static String band(double score) => score >= 115
      ? 'Excellent'
      : score >= 100
          ? 'Good'
          : score >= 85
              ? 'Fair'
              : score >= 70
                  ? 'Concerning'
                  : 'Poor';

  static Color color(double score) => score >= 100
      ? Colors.green.shade700
      : score >= 85
          ? Colors.amber.shade800
          : score >= 70
              ? Colors.deepOrange.shade700
              : Colors.red.shade700;
}
