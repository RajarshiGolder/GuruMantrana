import 'package:cloud_firestore/cloud_firestore.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'assessment_models.dart';
import 'section_models.dart';

/// Automatic attention levels from assessment marks:
/// - below 60% in any assessment (class tests, midterm, final...): warning;
/// - below 40%: serious attention, with counselling.
class AttentionLevel {
  static const none = 'none';
  static const warning = 'warning';
  static const serious = 'serious';

  static const warningBelow = 60.0;
  static const seriousBelow = 40.0;

  static String forPercent(double percent) =>
      percent < seriousBelow ? serious : (percent < warningBelow ? warning : none);

  static int rank(String level) => level == serious ? 2 : (level == warning ? 1 : 0);
  static String worst(String a, String b) => rank(a) >= rank(b) ? a : b;

  static String label(String level) => switch (level) {
        serious => 'Serious attention',
        warning => 'Warning zone',
        _ => 'On track',
      };

  static Color color(String level) => switch (level) {
        serious => Colors.red.shade700,
        warning => Colors.amber.shade800,
        _ => Colors.green.shade700,
      };

  static Color background(String level) => switch (level) {
        serious => Colors.red.shade50,
        warning => Colors.amber.shade50,
        _ => Colors.green.shade50,
      };
}

/// One assessment that put the student below a threshold.
class AttentionReason {
  final String courseCode;
  final String assessment;
  final double score;
  final double outOf;
  final String level;

  const AttentionReason({
    required this.courseCode,
    required this.assessment,
    required this.score,
    required this.outOf,
    required this.level,
  });

  double get percent => outOf <= 0 ? 0 : score / outOf * 100;

  /// e.g. "CSE-301 Midterm: 9/25 (36%)".
  String get text => '$courseCode $assessment: ${formatMarks(score)}/${formatMarks(outOf)} (${percent.round()}%)';

  Map<String, dynamic> toMap() => {
        'courseCode': courseCode,
        'assessment': assessment,
        'score': score,
        'outOf': outOf,
        'level': level,
      };

  factory AttentionReason.fromMap(Map<String, dynamic> m) => AttentionReason(
        courseCode: (m['courseCode'] as String?) ?? '',
        assessment: (m['assessment'] as String?) ?? '',
        score: (m['score'] as num?)?.toDouble() ?? 0,
        outOf: (m['outOf'] as num?)?.toDouble() ?? 0,
        level: (m['level'] as String?) ?? AttentionLevel.warning,
      );
}

/// A student's automatic attention status across all their courses.
class StudentAttention {
  final String level;
  final List<AttentionReason> reasons;
  final DateTime? updatedAt;

  const StudentAttention({required this.level, required this.reasons, this.updatedAt});

  static const clear = StudentAttention(level: AttentionLevel.none, reasons: []);

  bool get isClear => level == AttentionLevel.none;

  /// The reasons as one line, worst first.
  String get summary => reasons.isEmpty ? '' : reasons.map((r) => r.text).join(' • ');

  Map<String, dynamic> toMap() => {
        'level': level,
        'reasons': [for (final r in reasons) r.toMap()],
      };

  factory StudentAttention.fromMap(Object? map) {
    if (map is! Map) return clear;
    return StudentAttention(
      level: (map['level'] as String?) ?? AttentionLevel.none,
      reasons: [
        for (final r in (map['reasons'] as List? ?? const []).whereType<Map>()) AttentionReason.fromMap(Map<String, dynamic>.from(r)),
      ],
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Works out the attention status from the student's sections: every
  /// assessment's score (including running averages of entered items) is
  /// compared with the thresholds. Courses without a mark distribution use
  /// their final total.
  static StudentAttention evaluate(String studentDocId, Iterable<(CourseSection, MarkDistribution)> sections) {
    final reasons = <AttentionReason>[];
    for (final (section, distribution) in sections) {
      if (distribution.isEmpty) {
        final grade = section.grades[studentDocId];
        if (grade == null) continue;
        final level = AttentionLevel.forPercent(grade.marks);
        if (level != AttentionLevel.none) {
          reasons.add(AttentionReason(courseCode: section.courseCode, assessment: 'Total', score: grade.marks, outOf: 100, level: level));
        }
        continue;
      }
      final result = distribution.resultFor(section.assessmentMarks[studentDocId] ?? const {});
      for (final c in distribution.components) {
        final score = result.scores[c.key];
        if (score == null || c.marks <= 0) continue;
        final level = AttentionLevel.forPercent(score / c.marks * 100);
        if (level != AttentionLevel.none) {
          reasons.add(AttentionReason(courseCode: section.courseCode, assessment: c.name, score: score, outOf: c.marks, level: level));
        }
      }
    }
    reasons.sort((a, b) {
      final byLevel = AttentionLevel.rank(b.level).compareTo(AttentionLevel.rank(a.level));
      return byLevel != 0 ? byLevel : a.percent.compareTo(b.percent);
    });
    final level = reasons.fold(AttentionLevel.none, (l, r) => AttentionLevel.worst(l, r.level));
    return StudentAttention(level: level, reasons: reasons);
  }

  /// New serious reasons compared with [previous] (to decide on alerts).
  List<AttentionReason> newSeriousSince(StudentAttention previous) {
    final before = {for (final r in previous.reasons) if (r.level == AttentionLevel.serious) '${r.courseCode}|${r.assessment}'};
    return [for (final r in reasons) if (r.level == AttentionLevel.serious && !before.contains('${r.courseCode}|${r.assessment}')) r];
  }
}

/// The level shown for a student record: the automatic level, or serious
/// when staff set the status to "Requires Attention" by hand.
String effectiveAttentionLevel(Map<String, dynamic> student) {
  final auto = StudentAttention.fromMap(student['attention']).level;
  final manual = student['studentStatus'] == 'Requires Attention' ? AttentionLevel.serious : AttentionLevel.none;
  return AttentionLevel.worst(auto, manual);
}
