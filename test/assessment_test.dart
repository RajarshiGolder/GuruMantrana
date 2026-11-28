import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/assessment_models.dart';

const classTestsBest = AssessmentComponent(
  key: 'ct', name: 'Class Test', marks: 15, items: 4, method: CountMethod.best, bestOf: 3, itemOutOf: 20,
);
const assignmentsAvg = AssessmentComponent(
  key: 'as', name: 'Assignment', marks: 10, items: 2, method: CountMethod.average, itemOutOf: 10,
);
const midterm = AssessmentComponent(key: 'mid', name: 'Midterm', marks: 25);
const finalExam = AssessmentComponent(key: 'fin', name: 'Final', marks: 40);
const attendance = AssessmentComponent(key: 'att', name: 'Attendance', marks: 10);

const theory = MarkDistribution([classTestsBest, assignmentsAvg, midterm, finalExam, attendance]);

void main() {
  test('best 3 of 4 class tests out of 20, scaled to 15', () {
    // Best three: 18, 16, 14 -> average 16 / 20 * 15 = 12
    expect(classTestsBest.score([10, 18, 16, 14]), closeTo(12, 1e-9));
  });

  test('average of all items', () {
    // (8 + 6) / 2 = 7 out of 10 -> 7 of 10 marks
    expect(assignmentsAvg.score([8, 6]), closeTo(7, 1e-9));
  });

  test('single exam is taken as entered', () {
    expect(midterm.score([20]), 20);
    expect(midterm.score([null]), isNull);
  });

  test('a distribution must add up to exactly 100', () {
    expect(theory.problem(), isNull);
    expect(const MarkDistribution([midterm, finalExam]).problem(), contains('add up to 100'));
    expect(MarkDistribution.empty.problem(), isNotNull);
  });

  test('best of cannot exceed the number of items', () {
    const bad = AssessmentComponent(key: 'x', name: 'Quiz', marks: 100, items: 3, method: CountMethod.best, bestOf: 4);
    expect(const MarkDistribution([bad]).problem(), contains('best of'));
  });

  test('the same assessment type cannot appear twice', () {
    const a = AssessmentComponent(key: 'mid', name: 'Midterm', marks: 50);
    expect(const MarkDistribution([a, a]).problem(), contains('more than once'));
  });

  test('complete marks give a total and a letter grade', () {
    final r = theory.resultFor({
      'ct': [10, 18, 16, 14], // 12
      'as': [8, 6], // 7
      'mid': [20], // 20
      'fin': [32], // 32
      'att': [9], // 9
    });
    expect(r.complete, isTrue);
    expect(r.total, closeTo(80, 1e-9));
    expect(r.grade!.letter, 'A+');
  });

  test('partial marks give a provisional total but no grade', () {
    final r = theory.resultFor({'mid': [20], 'ct': [18, null, null, null]});
    expect(r.complete, isFalse);
    expect(r.total, closeTo(20 + 18 / 20 * 15, 1e-9));
    expect(r.grade, isNull);
  });

  test('stored components round-trip', () {
    final back = MarkDistribution.fromList(theory.toList());
    expect(back.total, 100);
    expect(back.components.first.bestOf, 3);
    expect(back.components.first.itemOutOf, 20);
  });
}
