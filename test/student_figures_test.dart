import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/student_figures.dart';

void main() {
  final semesters = [
    {'sgpa': '3.50', 'creditCompleted': '18'},
    {'sgpa': '3.00', 'creditCompleted': '12'},
  ];

  test('CGPA: stored value wins, otherwise credit-weighted from semesters', () {
    expect(StudentFigures.cgpa({'cgpa': 3.8, 'semesters': semesters}), 3.8);
    expect(StudentFigures.cgpa({'cgpa': '', 'semesters': semesters}), 3.3); // (3.5*18 + 3*12) / 30
    expect(StudentFigures.cgpa({}), isNull);
  });

  test('credits and fee due fall back to semesters and fee sectors', () {
    expect(StudentFigures.creditsCompleted({'semesters': semesters}), 30);
    expect(StudentFigures.creditsCompleted({'creditsCompleted': 78, 'semesters': semesters}), 78);
    final fees = [
      {'sector': 'Tuition', 'totalCharge': '50000', 'paidAmount': '45000'},
      {'sector': 'Lab', 'totalCharge': '3000', 'paidAmount': ''},
    ];
    expect(StudentFigures.feeDue({'feeSectors': fees}), 8000);
    expect(StudentFigures.feeDue({'feeDue': 0, 'feeSectors': fees}), 0);
    expect(StudentFigures.feeDue({}), isNull);
  });

  test('ID expiry reads timestamps and text', () {
    final d = DateTime(2027, 12, 31);
    expect(StudentFigures.idExpiry({'idExpiry': Timestamp.fromDate(d)}), d);
    expect(StudentFigures.date(StudentFigures.idExpiry({'idExpiry': '2027-12-31'})), '2027-12-31');
    expect(StudentFigures.date(null), '—');
  });

  test('column filters: text anywhere, or number comparisons', () {
    expect(matchesColumnFilter('', text: 'anything'), isTrue);
    expect(matchesColumnFilter('rahman', text: 'Dr. Anisur Rahman'), isTrue);
    expect(matchesColumnFilter('<2.5', text: '2.31', value: 2.31), isTrue);
    expect(matchesColumnFilter('<2.5', text: '3.10', value: 3.1), isFalse);
    expect(matchesColumnFilter('>=1000', text: '868', value: 868), isFalse);
    expect(matchesColumnFilter('>0', text: '—', value: null), isFalse);
    expect(matchesColumnFilter('=78', text: '78'), isTrue);
  });
}
