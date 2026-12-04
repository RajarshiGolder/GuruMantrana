import 'package:cloud_firestore/cloud_firestore.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'assessment_models.dart';
import 'section_models.dart';

/// Risk levels from assessment marks, mildest to worst. The thresholds come
/// from the department's [RiskZones] (default: moderate below 60%, serious
/// below 40%). A serious level also requests counselling automatically.
class AttentionLevel {
  static const none = 'none';

  /// Moderate risk. Stored as 'warning' (its original name) so existing
  /// records keep working.
  static const warning = 'warning';
  static const moderate = warning;
  static const high = 'high';
  static const serious = 'serious';

  /// Every risk level, mildest first.
  static const all = [moderate, high, serious];

  /// The level for a percentage under [zones] (the default zones if none).
  static String forPercent(double percent, [RiskZones? zones]) => (zones ?? RiskZones.defaults).levelFor(percent);

  static int rank(String level) => switch (level) {
        serious => 3,
        high => 2,
        warning => 1,
        _ => 0,
      };
  static String worst(String a, String b) => rank(a) >= rank(b) ? a : b;

  /// True for any risk level (moderate, high or serious).
  static bool isAtRisk(String level) => rank(level) > 0;

  /// Name of a risk category as people choose it, e.g. "High risk".
  static String categoryName(String level) => switch (level) {
        serious => 'Serious risk',
        high => 'High risk',
        warning => 'Moderate risk',
        _ => 'On track',
      };

  static String label(String level) => categoryName(level);

  static Color color(String level) => switch (level) {
        serious => Colors.red.shade700,
        high => Colors.deepOrange.shade700,
        warning => Colors.amber.shade800,
        _ => Colors.green.shade700,
      };

  static Color background(String level) => switch (level) {
        serious => Colors.red.shade50,
        high => Colors.deepOrange.shade50,
        warning => Colors.amber.shade50,
        _ => Colors.green.shade50,
      };
}

/// One risk zone: a category and the percentage below which it applies.
class RiskZone {
  final String level;
  final double below;
  const RiskZone(this.level, this.below);

  Map<String, dynamic> toMap() => {'level': level, 'below': below};

  factory RiskZone.fromMap(Map m) => RiskZone(
        AttentionLevel.all.contains(m['level']) ? m['level'] as String : AttentionLevel.moderate,
        (m['below'] as num?)?.toDouble() ?? 0,
      );

  @override
  bool operator ==(Object other) => other is RiskZone && other.level == level && other.below == below;
  @override
  int get hashCode => Object.hash(level, below);
}

/// A department's (or the university's) risk zones: up to one zone per
/// category, each with a "below X%" threshold. Worse categories must have
/// lower thresholds (e.g. moderate < 60, high < 50, serious < 40).
class RiskZones {
  final List<RiskZone> zones;
  const RiskZones(this.zones);

  /// The built-in zones used until a department or university sets its own.
  static const defaults = RiskZones([RiskZone(AttentionLevel.moderate, 60), RiskZone(AttentionLevel.serious, 40)]);

  /// Zones from the worst (lowest threshold) to the mildest.
  List<RiskZone> get ordered => [...zones]..sort((a, b) => a.below.compareTo(b.below));

  String levelFor(double percent) {
    for (final z in ordered) {
      if (percent < z.below) return z.level;
    }
    return AttentionLevel.none;
  }

  /// Threshold of [level], or null if this set has no such zone.
  double? belowFor(String level) => zones.where((z) => z.level == level).firstOrNull?.below;

  /// e.g. "Moderate risk below 60% • Serious risk below 40%".
  String describe() => [
        for (final z in [...zones]..sort((a, b) => AttentionLevel.rank(a.level).compareTo(AttentionLevel.rank(b.level))))
          '${AttentionLevel.categoryName(z.level)} below ${_pct(z.below)}%',
      ].join(' • ');

  static String _pct(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  /// Problems that stop these zones being saved; empty when valid.
  List<String> problems() {
    final out = <String>[];
    if (zones.isEmpty) out.add('Add at least one zone.');
    final seen = <String>{};
    for (final z in zones) {
      if (!seen.add(z.level)) out.add('${AttentionLevel.categoryName(z.level)} is used more than once.');
      if (z.below <= 0 || z.below > 100) out.add('${AttentionLevel.categoryName(z.level)}: the value must be between 1 and 100.');
    }
    final byRank = [...zones]..sort((a, b) => AttentionLevel.rank(a.level).compareTo(AttentionLevel.rank(b.level)));
    for (var i = 1; i < byRank.length; i++) {
      if (byRank[i].below >= byRank[i - 1].below) {
        out.add('${AttentionLevel.categoryName(byRank[i].level)} must start below ${AttentionLevel.categoryName(byRank[i - 1].level)} '
            '(${_pct(byRank[i - 1].below)}%).');
      }
    }
    return out;
  }

  List<Map<String, dynamic>> toList() => [for (final z in zones) z.toMap()];

  factory RiskZones.fromList(Object? list) {
    final zones = [for (final m in (list as List? ?? const []).whereType<Map>()) RiskZone.fromMap(m)];
    return zones.isEmpty ? defaults : RiskZones(zones);
  }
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
  /// compared with [zones]. Courses without a mark distribution use
  /// their final total.
  static StudentAttention evaluate(String studentDocId, Iterable<(CourseSection, MarkDistribution)> sections, {RiskZones zones = RiskZones.defaults}) {
    final reasons = <AttentionReason>[];
    for (final (section, distribution) in sections) {
      if (distribution.isEmpty) {
        final grade = section.grades[studentDocId];
        if (grade == null) continue;
        final level = AttentionLevel.forPercent(grade.marks, zones);
        if (level != AttentionLevel.none) {
          reasons.add(AttentionReason(courseCode: section.courseCode, assessment: 'Total', score: grade.marks, outOf: 100, level: level));
        }
        continue;
      }
      final result = distribution.resultFor(section.assessmentMarks[studentDocId] ?? const {});
      for (final c in distribution.components) {
        final score = result.scores[c.key];
        if (score == null || c.marks <= 0) continue;
        final level = AttentionLevel.forPercent(score / c.marks * 100, zones);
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
