import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/assessment_models.dart';
import 'package:mantrana/core/models/attention.dart';
import 'package:mantrana/core/models/section_models.dart';

const dist = MarkDistribution([
  AssessmentComponent(key: 'ct', name: 'Class Test', marks: 15, items: 4, method: CountMethod.best, bestOf: 3, itemOutOf: 20),
  AssessmentComponent(key: 'mid', name: 'Midterm', marks: 25),
  AssessmentComponent(key: 'fin', name: 'Semester Final', marks: 60),
]);

CourseSection section(Map<String, List<double?>> marks) => CourseSection(
      id: 's',
      courseDocId: 'c',
      courseCode: 'CSE-301',
      courseName: 'DBMS',
      sectionName: 'A',
      session: '',
      departmentId: 'd',
      departmentName: 'CSE',
      teacherId: 't',
      teacherName: 'T',
      studentDocIds: const ['stu'],
      assessmentMarks: {'stu': marks},
    );

void main() {
  test('thresholds: below 60% warning, below 40% serious', () {
    expect(AttentionLevel.forPercent(75), AttentionLevel.none);
    expect(AttentionLevel.forPercent(60), AttentionLevel.none);
    expect(AttentionLevel.forPercent(59.9), AttentionLevel.warning);
    expect(AttentionLevel.forPercent(40), AttentionLevel.warning);
    expect(AttentionLevel.forPercent(39.9), AttentionLevel.serious);
  });

  test('good marks everywhere: on track', () {
    final a = StudentAttention.evaluate('stu', [(section({'ct': [18, 16, 17, null], 'mid': [20], 'fin': [50]}), dist)]);
    expect(a.level, AttentionLevel.none);
    expect(a.reasons, isEmpty);
  });

  test('midterm at 56% puts the student in the warning zone', () {
    final a = StudentAttention.evaluate('stu', [(section({'mid': [14]}), dist)]);
    expect(a.level, AttentionLevel.warning);
    expect(a.reasons.single.text, 'CSE-301 Midterm: 14/25 (56%)');
  });

  test('class test average below 40% is serious, and serious reasons come first', () {
    // Best 3 of (6, 5, 7) = 6/20 = 30%
    final a = StudentAttention.evaluate('stu', [(section({'ct': [6, 5, 7, null], 'mid': [14]}), dist)]);
    expect(a.level, AttentionLevel.serious);
    expect(a.reasons.first.assessment, 'Class Test');
    expect(a.reasons.first.level, AttentionLevel.serious);
    expect(a.reasons.last.level, AttentionLevel.warning);
  });

  test('assessments with no marks yet are not flagged', () {
    final a = StudentAttention.evaluate('stu', [(section({}), dist)]);
    expect(a.isClear, isTrue);
  });

  test('only newly serious assessments trigger a new alert', () {
    final before = StudentAttention.evaluate('stu', [(section({'mid': [8]}), dist)]);
    final after = StudentAttention.evaluate('stu', [(section({'mid': [8], 'fin': [20]}), dist)]);
    expect(after.newSeriousSince(before).single.assessment, 'Semester Final');
    expect(after.newSeriousSince(after), isEmpty);
  });

  test('stored attention round-trips', () {
    final a = StudentAttention.evaluate('stu', [(section({'mid': [8]}), dist)]);
    final back = StudentAttention.fromMap(a.toMap());
    expect(back.level, AttentionLevel.serious);
    expect(back.summary, a.summary);
  });

  test('a manual "Requires Attention" status counts as serious', () {
    expect(effectiveAttentionLevel({'studentStatus': 'Requires Attention'}), AttentionLevel.serious);
    expect(effectiveAttentionLevel({'attention': {'level': 'warning'}}), AttentionLevel.warning);
    expect(effectiveAttentionLevel({}), AttentionLevel.none);
  });
}
