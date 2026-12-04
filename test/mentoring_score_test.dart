import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/attention.dart';
import 'package:mantrana/core/models/mentoring_score.dart';

void main() {
  const r = ScoreRules.defaults;

  test('new students start at 100; a missing score reads as 100', () {
    expect(ScoreRules.startScore, 100);
    expect(MentoringScore.of({}), 100);
    expect(MentoringScore.of({'mentoringScore': 87.5}), 87.5);
  });

  test('the score never drops below 0 and has no upper limit', () {
    expect(MentoringScore.apply(5, -15), 0);
    expect(MentoringScore.apply(140, 3), 143);
  });

  test('default point table', () {
    expect(r.forGrade('A+'), 3);
    expect(r.forGrade('F'), -8);
    expect(r.forGrade(null), 0);
    expect(r.forZone(AttentionLevel.moderate), -2);
    expect(r.forZone(AttentionLevel.high), -4);
    expect(r.forZone(AttentionLevel.serious), -6);
    expect([for (var i = 1; i <= 5; i++) r.forFeedback(i)], [-4, -2, 0, 2, 4]);
    expect([for (var i = 1; i <= 5; i++) r.forSession(i)], [-2, -1, 0, 1, 2]);
    expect(r.forProctor(ProctorRecordType.commendation), 5);
    expect(r.forProctor(ProctorRecordType.complaintSevere), -15);
  });

  test('saved rules read back; missing parts fall back to the defaults', () {
    final custom = ScoreRules.fromMap({
      'grades': {'A+': 5},
      'feedback': [-5, -3, 0, 3, 5],
      'session': [1, 2], // wrong length: ignored
    });
    expect(custom.forGrade('A+'), 5);
    expect(custom.forGrade('F'), -8);
    expect(custom.forFeedback(5), 5);
    expect(custom.session, r.session);
    expect(ScoreRules.fromMap(r.toMap()).toMap(), r.toMap());
  });

  test('validation: zones must not add points; values within ±50', () {
    expect(r.problems(), isEmpty);
    final bad = ScoreRules(grades: {...r.grades, 'A+': 80}, zones: {...r.zones, AttentionLevel.high: 2}, feedback: r.feedback, proctor: r.proctor, session: r.session);
    final problems = bad.problems().join(' | ');
    expect(problems, contains('Grade A+'));
    expect(problems, contains('High risk should take points away'));
  });

  test('bands and formatting', () {
    expect(MentoringScore.band(120), 'Excellent');
    expect(MentoringScore.band(100), 'Good');
    expect(MentoringScore.band(90), 'Fair');
    expect(MentoringScore.band(75), 'Concerning');
    expect(MentoringScore.band(40), 'Poor');
    expect(MentoringScore.formatChange(3), '+3');
    expect(MentoringScore.formatChange(-2.5), '-2.5');
  });
}
