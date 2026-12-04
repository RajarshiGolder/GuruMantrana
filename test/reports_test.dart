import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/mentoring_models.dart';
import 'package:mantrana/core/models/section_models.dart';
import 'package:mantrana/core/utils/csv.dart';
import 'package:mantrana/pages/dashboard/admin/reports/reports_page.dart';

CounsellingRequest _req(String mentorId, String mentorName, String status) => CounsellingRequest(
      id: 'r', studentDocId: 's1', studentName: 'A', studentId: '1', departmentId: 'd',
      mentorId: mentorId, mentorName: mentorName, requestedByName: 'x', requestedByRole: 'Student',
      subject: 's', category: 'c', message: 'm', status: status, mentorResponse: null, meetingId: null,
      createdAt: DateTime(2026),
    );

void main() {
  group('toCsv', () {
    test('quotes commas, quotes and line breaks', () {
      final csv = toCsv(['Name', 'Note'], [
        ['Rahim, K', 'said "hi"'],
        ['Line', 'one\ntwo'],
        [null, 5],
      ]);
      expect(csv, '﻿Name,Note\r\n"Rahim, K","said ""hi"""\r\nLine,"one\ntwo"\r\n,5\r\n');
    });

    test('neutralises formula-looking text but keeps negative numbers', () {
      final csv = toCsv(['A'], [['=SUM(A1)'], ['-3.5'], ['@cmd']]);
      expect(csv, "﻿A\r\n'=SUM(A1)\r\n-3.5\r\n'@cmd\r\n");
    });
  });

  group('ReportBuilder', () {
    final students = [
      {'_docId': 's1', 'fullName': 'Ana', 'studentId': '1', 'department': 'CSE', 'studentStatus': 'Active', 'assignedMentorId': 't1', 'assignedMentorName': 'Tina'},
      {'_docId': 's2', 'fullName': 'Bo', 'studentId': '2', 'department': 'CSE', 'studentStatus': 'Requires Attention'},
      {'_docId': 's3', 'fullName': 'Cy', 'studentId': '3', 'department': 'EEE', 'studentStatus': 'Active', 'assignedMentorId': 't1',
        'attention': {'level': 'warning', 'reasons': [{'courseCode': 'C1', 'assessment': 'Quiz', 'score': 5, 'outOf': 10, 'level': 'warning'}]}},
    ];
    final teachers = [
      {'_docId': 't1', 'fullName': 'Tina', 'department': 'CSE'},
      {'_docId': 't2', 'fullName': 'Tom', 'department': 'EEE'},
    ];
    final sections = [
      CourseSection(
        id: 'x', courseDocId: 'c', courseCode: 'C1', courseName: 'Course', sectionName: 'A', session: 'S26',
        departmentId: 'd', departmentName: 'CSE', teacherId: 't1', teacherName: 'Tina',
        studentDocIds: const ['s1', 's2', 's3'],
        grades: const {
          's1': StudentGrade(marks: 80, letter: 'A', point: 4),
          's2': StudentGrade(marks: 30, letter: 'F', point: 0),
        },
      ),
    ];
    final b = ReportBuilder(
      students: students,
      teachers: teachers,
      sections: sections,
      requests: [_req('t1', 'Tina', 'Pending'), _req('t1', 'Tina', 'Completed'), _req('t2', 'Tom', 'Accepted')],
    );

    test('students by department, with a total row', () {
      final t = b.byDepartment();
      expect(t.rows, [
        ['CSE', 2, 1, 1, 1, 0, 0, 1],
        ['EEE', 1, 1, 1, 0, 1, 0, 0],
        ['Total', 3, 2, 2, 1, 1, 0, 1],
      ]);
    });

    test('mentor load counts mentees, flags and open counselling', () {
      final t = b.mentorLoad();
      expect(t.rows.first, ['Tina', 'CSE', 2, 1, 0, 1, 1]);
      expect(t.rows.last, ['Tom', 'EEE', 0, 0, 0, 1, 0]);
    });

    test('grades per course', () {
      expect(b.gradesPerCourse().rows.single, ['C1', 'Course', 'A', 'S26', 'Tina', 3, 2, '55.0', '80.0', '30.0', 1, 1]);
    });

    test('attention list puts serious first and lists reasons', () {
      final rows = b.attentionList().rows;
      expect(rows.map((r) => r.first), ['Bo', 'Cy']);
      expect(rows.first[5], 'Marked "Requires Attention" by staff');
      expect(rows.last[5], contains('Quiz'));
    });

    test('counselling summary per mentor', () {
      expect(b.counsellingSummary().rows, [
        ['Tina', 2, 1, 0, 1, 0],
        ['Tom', 1, 0, 1, 0, 0],
        ['Total', 3, 1, 1, 1, 0],
      ]);
    });
  });
}
