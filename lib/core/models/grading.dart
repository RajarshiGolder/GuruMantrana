import 'package:cloud_firestore/cloud_firestore.dart';

/// A letter grade with its grade point and the lowest marks that earn it.
class GradeBand {
  final String letter;
  final double point;
  final double minMarks;

  const GradeBand(this.letter, this.point, this.minMarks);
}

/// The marks-to-grade scale (out of 100), highest band first. This is the
/// common UGC scale used by universities in Bangladesh.
class GradingScale {
  static const bands = [
    GradeBand('A+', 4.00, 80),
    GradeBand('A', 3.75, 75),
    GradeBand('A-', 3.50, 70),
    GradeBand('B+', 3.25, 65),
    GradeBand('B', 3.00, 60),
    GradeBand('B-', 2.75, 55),
    GradeBand('C+', 2.50, 50),
    GradeBand('C', 2.25, 45),
    GradeBand('D', 2.00, 40),
    GradeBand('F', 0.00, 0),
  ];

  /// The band for [marks] (0–100). Throws for marks outside that range.
  static GradeBand bandFor(double marks) {
    if (marks.isNaN || marks < 0 || marks > 100) {
      throw ArgumentError('Marks must be between 0 and 100.');
    }
    return bands.firstWhere((b) => marks >= b.minMarks);
  }
}

/// One student's result in one course section.
class StudentGrade {
  final double marks;
  final String letter;
  final double point;
  final String remarks;
  final DateTime? updatedAt;

  const StudentGrade({
    required this.marks,
    required this.letter,
    required this.point,
    this.remarks = '',
    this.updatedAt,
  });

  factory StudentGrade.fromMarks(double marks, {String remarks = ''}) {
    final band = GradingScale.bandFor(marks);
    return StudentGrade(marks: marks, letter: band.letter, point: band.point, remarks: remarks);
  }

  factory StudentGrade.fromMap(Map<String, dynamic> m) => StudentGrade(
        marks: (m['marks'] as num?)?.toDouble() ?? 0,
        letter: (m['letter'] as String?) ?? '',
        point: (m['point'] as num?)?.toDouble() ?? 0,
        remarks: (m['remarks'] as String?) ?? '',
        updatedAt: (m['updatedAt'] as Timestamp?)?.toDate(),
      );

  /// e.g. "A (3.75) • 78 marks".
  String get summary => '$letter (${point.toStringAsFixed(2)}) • ${marks % 1 == 0 ? marks.toInt() : marks} marks';
}
