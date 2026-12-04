import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/dropout_request.dart';

Map<String, dynamic> student({String? mentor = 'm1', String level = 'serious'}) => {
      'assignedMentorId': ?mentor,
      'attention': {
        'level': level,
        'reasons': level == 'none'
            ? <Map<String, dynamic>>[]
            : [
                {'level': level, 'courseCode': 'CSE-301', 'assessment': 'Midterm', 'text': 'Midterm 30%', 'percent': 30.0},
              ],
      },
    };

void main() {
  const reason = 'Has not attended any meeting this term.';

  test('the mentor of a serious-zone mentee may ask', () {
    expect(DropoutRequest.problem(student: student(), mentorUserId: 'm1', hasPendingRequest: false, reason: reason), isNull);
  });

  test('only the assigned mentor may ask', () {
    expect(DropoutRequest.problem(student: student(), mentorUserId: 'm2', hasPendingRequest: false, reason: reason), contains('mentor'));
    expect(DropoutRequest.problem(student: student(mentor: null), mentorUserId: 'm1', hasPendingRequest: false, reason: reason), isNotNull);
    expect(DropoutRequest.problem(student: student(), mentorUserId: null, hasPendingRequest: false, reason: reason), isNotNull);
  });

  test('only while the mentee is in the serious zone', () {
    for (final level in ['none', 'warning', 'high']) {
      expect(DropoutRequest.problem(student: student(level: level), mentorUserId: 'm1', hasPendingRequest: false, reason: reason),
          contains('serious'), reason: level);
    }
  });

  test('one open request at a time, and a reason is needed', () {
    expect(DropoutRequest.problem(student: student(), mentorUserId: 'm1', hasPendingRequest: true, reason: reason), contains('already'));
    expect(DropoutRequest.problem(student: student(), mentorUserId: 'm1', hasPendingRequest: false, reason: '  short '), contains('Explain'));
  });
}
