import 'package:cloud_firestore/cloud_firestore.dart';

/// Figures shown in student tables. A value entered on the record (by hand
/// or CSV import, e.g. copied from the university's own system) wins; when
/// it is missing, it is worked out from the semester results and fee sectors.
class StudentFigures {
  static double? _num(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}'.trim());

  static List<Map> _semesters(Map<String, dynamic> d) => (d['semesters'] as List? ?? const []).whereType<Map>().toList();

  /// Stored `cgpa`, or the credit-weighted average of semester GPAs.
  static double? cgpa(Map<String, dynamic> d) {
    final stored = _num(d['cgpa']);
    if (stored != null) return stored;
    double points = 0, credits = 0;
    for (final s in _semesters(d)) {
      final gpa = _num(s['sgpa']), cr = _num(s['creditCompleted']);
      if (gpa == null || cr == null || cr <= 0) continue;
      points += gpa * cr;
      credits += cr;
    }
    return credits == 0 ? null : double.parse((points / credits).toStringAsFixed(2));
  }

  /// Stored `creditsCompleted`, or the sum over semester results.
  static double? creditsCompleted(Map<String, dynamic> d) {
    final stored = _num(d['creditsCompleted']);
    if (stored != null) return stored;
    final list = _semesters(d).map((s) => _num(s['creditCompleted'])).whereType<double>().toList();
    return list.isEmpty ? null : list.fold<double>(0, (a, b) => a + b);
  }

  /// Stored `feeDue`, or total charge minus paid over the fee sectors.
  static double? feeDue(Map<String, dynamic> d) {
    final stored = _num(d['feeDue']);
    if (stored != null) return stored;
    final fees = (d['feeSectors'] as List? ?? const []).whereType<Map>();
    double? due;
    for (final f in fees) {
      final total = _num(f['totalCharge']);
      if (total == null) continue;
      due = (due ?? 0) + total - (_num(f['paidAmount']) ?? 0);
    }
    return due;
  }

  /// The student ID card's expiry date.
  static DateTime? idExpiry(Map<String, dynamic> d) {
    final v = d['idExpiry'];
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return v is String ? DateTime.tryParse(v) : null;
  }

  /// Number text without a needless ".0".
  static String format(double? v, {int decimals = 2}) {
    if (v == null) return '—';
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(decimals);
  }

  static String date(DateTime? d) => d == null ? '—' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// One column filter box: plain text matches anywhere (any case); a number
/// with >, <, >=, <= or = compares numbers (e.g. "<2.5", ">=1000").
bool matchesColumnFilter(String filter, {required String text, Object? value}) {
  final f = filter.trim();
  if (f.isEmpty) return true;
  final m = RegExp(r'^(>=|<=|>|<|=)\s*(-?\d+(\.\d+)?)$').firstMatch(f);
  if (m != null) {
    final n = value is num ? value.toDouble() : double.tryParse(text.trim());
    if (n == null) return false;
    final target = double.parse(m.group(2)!);
    switch (m.group(1)) {
      case '>':
        return n > target;
      case '<':
        return n < target;
      case '>=':
        return n >= target;
      case '<=':
        return n <= target;
      default:
        return n == target;
    }
  }
  return text.toLowerCase().contains(f.toLowerCase());
}
