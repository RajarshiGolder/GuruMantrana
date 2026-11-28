import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/grading.dart';

void main() {
  test('band edges map to the right grade', () {
    expect(GradingScale.bandFor(100).letter, 'A+');
    expect(GradingScale.bandFor(80).letter, 'A+');
    expect(GradingScale.bandFor(79.5).letter, 'A');
    expect(GradingScale.bandFor(75).letter, 'A');
    expect(GradingScale.bandFor(64.9).letter, 'B');
    expect(GradingScale.bandFor(59.9).letter, 'B-');
    expect(GradingScale.bandFor(40).letter, 'D');
    expect(GradingScale.bandFor(39.99).letter, 'F');
    expect(GradingScale.bandFor(0).letter, 'F');
  });

  test('grade points follow the scale', () {
    expect(StudentGrade.fromMarks(78).point, 3.75);
    expect(StudentGrade.fromMarks(52).point, 2.50);
    expect(StudentGrade.fromMarks(10).point, 0);
  });

  test('marks outside 0-100 are rejected', () {
    expect(() => GradingScale.bandFor(-1), throwsArgumentError);
    expect(() => GradingScale.bandFor(101), throwsArgumentError);
  });

  test('summary reads naturally', () {
    expect(StudentGrade.fromMarks(78).summary, 'A (3.75) • 78 marks');
    expect(StudentGrade.fromMarks(72.5).summary, 'A- (3.50) • 72.5 marks');
  });
}
