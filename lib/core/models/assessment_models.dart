import 'package:cloud_firestore/cloud_firestore.dart';
import 'grading.dart';

/// Course types; each has its own kind of mark distribution.
class CourseType {
  static const theory = 'theory';
  static const lab = 'lab';
  static const all = [theory, lab];
  static String label(String type) => type == lab ? 'Lab' : 'Theory';
}

/// Which course types an assessment type is used for.
class AppliesTo {
  static const theory = 'theory';
  static const lab = 'lab';
  static const both = 'both';
  static const all = [both, theory, lab];
  static String label(String v) => v == theory ? 'Theory only' : (v == lab ? 'Lab only' : 'Theory and Lab');
  static bool matches(String appliesTo, String courseType) => appliesTo == both || appliesTo == courseType;
}

/// How the items of a repeated assessment (e.g. 4 class tests) are counted.
class CountMethod {
  static const single = 'single';
  static const best = 'best';
  static const average = 'average';
  static const all = [single, best, average];
  static String label(String m) => m == best ? 'Best of' : (m == average ? 'Average of all' : 'Single');
}

/// An assessment category a department uses, e.g. "Class Test", "Midterm",
/// "Lab Report". Created by the department coordinator.
class AssessmentType {
  final String id;
  final String universityId;
  final String departmentId;
  final String name;
  final String appliesTo;

  const AssessmentType({
    required this.id,
    required this.universityId,
    required this.departmentId,
    required this.name,
    required this.appliesTo,
  });

  factory AssessmentType.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return AssessmentType(
      id: doc.id,
      universityId: (d['universityId'] as String?) ?? '',
      departmentId: (d['departmentId'] as String?) ?? '',
      name: (d['name'] as String?) ?? 'Assessment',
      appliesTo: (d['appliesTo'] as String?) ?? AppliesTo.both,
    );
  }
}

/// One line of a course's mark distribution, e.g.
/// "Class Test — 15 marks — 4 tests, best 3 counted — each out of 20".
class AssessmentComponent {
  /// The assessment type's ID; marks are stored under this key.
  final String key;
  final String name;

  /// Marks this component contributes to the course total (out of 100).
  final double marks;

  /// How many items the teacher records (1 for a single exam).
  final int items;
  final String method;

  /// With [CountMethod.best]: how many of the best items count.
  final int bestOf;

  /// The full marks of each item as the teacher enters it (e.g. a class
  /// test out of 20, scaled to [marks]).
  final double itemOutOf;

  const AssessmentComponent({
    required this.key,
    required this.name,
    required this.marks,
    this.items = 1,
    this.method = CountMethod.single,
    this.bestOf = 1,
    double? itemOutOf,
  }) : itemOutOf = itemOutOf ?? marks;

  bool get repeated => items > 1;

  /// e.g. "4 items, best 3" / "3 items, average" / "single".
  String get countingLabel {
    if (!repeated) return 'Single';
    if (method == CountMethod.best) return '$items items, best $bestOf counted';
    return '$items items, average of all';
  }

  Map<String, dynamic> toMap() => {
        'key': key,
        'name': name,
        'marks': marks,
        'items': items,
        'method': repeated ? method : CountMethod.single,
        'bestOf': bestOf,
        'itemOutOf': itemOutOf,
      };

  factory AssessmentComponent.fromMap(Map<String, dynamic> m) {
    final marks = (m['marks'] as num?)?.toDouble() ?? 0;
    return AssessmentComponent(
      key: (m['key'] as String?) ?? '',
      name: (m['name'] as String?) ?? 'Assessment',
      marks: marks,
      items: (m['items'] as num?)?.toInt() ?? 1,
      method: (m['method'] as String?) ?? CountMethod.single,
      bestOf: (m['bestOf'] as num?)?.toInt() ?? 1,
      itemOutOf: (m['itemOutOf'] as num?)?.toDouble() ?? marks,
    );
  }

  /// Why this line is invalid, or null.
  String? problem() {
    if (key.isEmpty) return 'Choose an assessment type for every line.';
    if (marks <= 0) return '$name: marks must be more than 0.';
    if (items < 1) return '$name: there must be at least 1 item.';
    if (itemOutOf <= 0) return '$name: each item must be out of more than 0.';
    if (repeated && method == CountMethod.best && (bestOf < 1 || bestOf > items)) {
      return '$name: "best of" must be between 1 and $items.';
    }
    return null;
  }

  /// This component's score out of [marks] from the entered item marks, or
  /// null when nothing is entered yet. Missing items are left out until
  /// entered (so the score is provisional while [isComplete] is false).
  double? score(List<double?> entries) {
    final entered = [for (var i = 0; i < items && i < entries.length; i++) if (entries[i] != null) entries[i]!];
    if (entered.isEmpty) return null;
    final List<double> counted;
    if (repeated && method == CountMethod.best) {
      final sorted = [...entered]..sort((a, b) => b.compareTo(a));
      counted = sorted.take(bestOf).toList();
    } else {
      counted = entered;
    }
    final average = counted.reduce((a, b) => a + b) / counted.length;
    return average / itemOutOf * marks;
  }

  /// True when every item has been entered.
  bool isComplete(List<double?> entries) =>
      entries.length >= items && entries.take(items).every((e) => e != null);
}

/// A course's full mark distribution.
class MarkDistribution {
  final List<AssessmentComponent> components;
  const MarkDistribution(this.components);

  static const empty = MarkDistribution([]);
  static const totalMarks = 100.0;

  bool get isEmpty => components.isEmpty;
  double get total => components.fold(0, (s, c) => s + c.marks);

  List<Map<String, dynamic>> toList() => [for (final c in components) c.toMap()];

  factory MarkDistribution.fromList(Object? list) => MarkDistribution([
        for (final m in (list as List? ?? const []).whereType<Map>()) AssessmentComponent.fromMap(Map<String, dynamic>.from(m)),
      ]);

  /// Why the distribution cannot be saved, or null.
  String? problem() {
    if (components.isEmpty) return 'Add at least one assessment to the mark distribution.';
    final keys = <String>{};
    for (final c in components) {
      final p = c.problem();
      if (p != null) return p;
      if (!keys.add(c.key)) return '${c.name} is listed more than once.';
    }
    if ((total - totalMarks).abs() > 0.001) {
      return 'The marks must add up to 100 (now ${_fmt(total)}).';
    }
    return null;
  }

  /// The result of one student from their entered marks
  /// (component key -> item marks).
  AssessmentResult resultFor(Map<String, List<double?>> marks) {
    final scores = <String, double?>{};
    var total = 0.0;
    var complete = components.isNotEmpty;
    var anyEntered = false;
    for (final c in components) {
      final entries = marks[c.key] ?? const [];
      final s = c.score(entries);
      scores[c.key] = s;
      if (s != null) {
        total += s;
        anyEntered = true;
      }
      if (!c.isComplete(entries)) complete = false;
    }
    // Round to 2 decimals so totals like 79.999 don't drop a grade.
    total = (total * 100).round() / 100;
    return AssessmentResult(
      scores: scores,
      total: anyEntered ? total : null,
      complete: complete,
    );
  }
}

class AssessmentResult {
  /// Component key -> score out of that component's marks (null: not entered).
  final Map<String, double?> scores;

  /// Sum of the entered component scores, or null when nothing is entered.
  final double? total;

  /// Every item of every component has been entered.
  final bool complete;

  const AssessmentResult({required this.scores, required this.total, required this.complete});

  /// The final grade once every mark is in.
  StudentGrade? get grade => complete && total != null ? StudentGrade.fromMarks(total!.clamp(0, 100).toDouble()) : null;
}

/// Reads stored marks (component key -> list of item marks, nulls allowed).
Map<String, List<double?>> marksFromMap(Object? map) => {
      for (final e in ((map as Map?) ?? const {}).entries)
        '${e.key}': [for (final v in (e.value as List? ?? const [])) (v as num?)?.toDouble()],
    };

String _fmt(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);
String formatMarks(double v) => _fmt((v * 100).round() / 100);
