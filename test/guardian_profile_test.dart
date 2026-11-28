import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/pages/guardian_guest/models/guardian_models.dart';

GuardianStudentProfile _profile(List<double> points) => GuardianStudentProfile(
      studentId: 'S-1',
      fullName: 'Test',
      universityName: 'U',
      department: 'D',
      program: 'P',
      batch: 'B',
      session: 'S',
      semester: '1',
      academicStatus: 'Active',
      mentor: null,
      grades: [
        for (final p in points)
          GuardianCourseGrade(courseCode: 'C', courseName: 'N', sectionName: 'A', session: '', letter: 'X', point: p),
      ],
      meetings: const [],
    );

void main() {
  test('average grade point is null without grades', () {
    expect(_profile([]).averagePoint, isNull);
  });

  test('average grade point is the plain mean of points', () {
    expect(_profile([4.0, 3.5, 3.0]).averagePoint, closeTo(3.5, 1e-9));
  });
}
