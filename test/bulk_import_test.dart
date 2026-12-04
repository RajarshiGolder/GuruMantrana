import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/auth/rbac_service.dart';
import 'package:mantrana/core/models/department_option.dart';
import 'package:mantrana/core/services/bulk_import.dart';
import 'package:mantrana/core/utils/csv.dart';

const _cse = DepartmentOption(id: 'u1_CSE', code: 'CSE', name: 'Computer Science and Engineering');
const _eee = DepartmentOption(id: 'u1_EEE', code: 'EEE', name: 'Electrical and Electronic Engineering');

void main() {
  group('parseCsv', () {
    test('reads quoted cells, doubled quotes, CRLF and a BOM', () {
      final rows = parseCsv('﻿Name,Note\r\n"Rahim, K","said ""hi"""\r\n\r\nLine,"one\ntwo"\n');
      expect(rows, [
        ['Name', 'Note'],
        ['Rahim, K', 'said "hi"'],
        ['Line', 'one\ntwo'],
      ]);
    });

    test('round-trips what toCsv writes', () {
      final csv = toCsv(['A', 'B'], [
        ['x, y', 'q"z'],
      ]);
      expect(parseCsv(csv), [
        ['A', 'B'],
        ['x, y', 'q"z'],
      ]);
    });
  });

  group('semesters and batches', () {
    const header = 'Student ID,Full Name,Email,Contact Number,Department,Current Semester,Batch';
    test('must be one the university set up; the official spelling is saved', () {
      final plan = BulkImportPlanner.plan(
        ImportKind.students,
        '$header\n'
        'STU-001,A One,a1@example.com,01700000001,CSE,trimester 2,2025-2029\n'
        'STU-002,B Two,b2@example.com,01700000002,CSE,Semester 9,2025-2029\n'
        'STU-003,C Three,c3@example.com,01700000003,CSE,Trimester 1,1999\n',
        departments: const [_cse],
        semesters: const ['Trimester 1', 'Trimester 2'],
        batches: const ['2025-2029'],
      );
      expect(plan.ready.length, 1);
      expect(plan.ready.first.payload['currentSemester'], 'Trimester 2');
      expect(plan.withProblems.map((r) => r.errors.single).toList(), [
        contains('Semester "Semester 9"'),
        contains('Batch "1999"'),
      ]);
    });
    test('any value is accepted while the university has none set up', () {
      final plan = BulkImportPlanner.plan(
        ImportKind.students,
        '$header\nSTU-001,A One,a1@example.com,01700000001,CSE,Whatever,Any\n',
        departments: const [_cse],
      );
      expect(plan.ready.length, 1);
    });
  });

  group('a real university export', () {
    const diuCse = DepartmentOption(id: 'u2_15', code: '15', name: 'Computer Science and Engineering (CSE)');
    const header = 'Student ID,Full Name,Email,Contact Number,Department,Program,Batch,Session,Current Semester,Status,'
        'Date of Birth,Admission Date,CGPA,Credits Completed,Fee Due,ID Expiry';
    test('short department name, month-first dates, "Semester 12" and "Spring  2023" are understood', () {
      final plan = BulkImportPlanner.plan(
        ImportKind.students,
        '$header\n'
        '0242310005101421,Rajarshi Golder,golder23105101421@diu.edu.bd,01521546976,CSE,B.Sc. in CSE,64,Spring  2023,Semester 12,Active,'
        '2/16/2001,10/31/2022,3.45,142,0,12/31/2026\n'
        '0242310005101422,Anik Dey,anik@diu.edu.bd,01521546977,cse,B.Sc. in CSE,64,Spring 2023,Semester 3,Active,3/5/2003,,3.1,40,0,\n',
        departments: const [diuCse],
        semesters: [for (var i = 1; i <= 12; i++) 'Trimester $i'],
        sessions: const ["Spring'23", "Fall'23"],
      );
      expect(plan.withProblems.map((r) => r.errors).toList(), isEmpty);
      final p = plan.ready.first.payload;
      expect(p['departmentId'], 'u2_15');
      expect(p['currentSemester'], 'Trimester 12');
      expect(p['session'], "Spring'23");
      expect(p['dateOfBirth'], startsWith('2001-02-16'));
      expect(p['idExpiry'], startsWith('2026-12-31'));
      // The whole file is month-first, so 3/5/2003 is 5 March.
      expect(plan.ready[1].payload['dateOfBirth'], startsWith('2003-03-05'));
    });
    test('a day-first file stays day-first', () {
      expect(BulkImportPlanner.monthFirstDates(['16/02/2001', '3/5/2003']), isFalse);
      expect(BulkImportPlanner.monthFirstDates(['2/16/2001', '3/5/2003']), isTrue);
    });
  });

  group('parseDate', () {
    test('accepts ISO and day-first dates', () {
      expect(BulkImportPlanner.parseDate('2006-04-15'), DateTime(2006, 4, 15));
      expect(BulkImportPlanner.parseDate('15/04/2006'), DateTime(2006, 4, 15));
    });
    test('rejects impossible or unknown dates', () {
      expect(BulkImportPlanner.parseDate('31/02/2006'), isNull);
      expect(BulkImportPlanner.parseDate('April 15'), isNull);
    });
  });

  group('students', () {
    test('the template checks cleanly', () {
      final plan = BulkImportPlanner.plan(ImportKind.students, BulkImportPlanner.template(ImportKind.students), departments: [_cse]);
      expect(plan.fileErrors, isEmpty);
      expect(plan.ready.length, 1);
      final p = plan.ready.single.payload;
      expect(p['departmentId'], 'u1_CSE');
      expect(p['studentName'], 'Ayesha Rahman');
      expect(p['dateOfBirth'], startsWith('2006-04-15'));
    });

    test('headers match in any case, and unknown columns are reported', () {
      const csv = 'student id,FULL NAME,email,contact_number,Department,Shoe Size\n'
          'STU-001,Ana,ana@x.edu,01712345670,cse,42\n';
      final plan = BulkImportPlanner.plan(ImportKind.students, csv, departments: [_cse]);
      expect(plan.ready.length, 1);
      expect(plan.fileErrors.single, contains('Shoe Size'));
    });

    test('missing required columns stop the file', () {
      final plan = BulkImportPlanner.plan(ImportKind.students, 'Full Name,Email\nAna,a@x.edu\n', departments: [_cse]);
      expect(plan.rows, isEmpty);
      expect(plan.fileErrors.join(), contains('Student ID'));
    });

    test('row problems: duplicates, existing records, bad email/date/department, short phone', () {
      const csv = 'Student ID,Full Name,Email,Contact Number,Department,Date of Birth\n'
          'STU-001,Ana,ana@x.edu,01712345670,CSE,2006-01-01\n' // ok
          'STU-001,Bo,bo@x.edu,01712345680,CSE,\n' // duplicate ID in file
          'STU-002,Cy,ana@x.edu,01712345690,CSE,\n' // duplicate email in file
          'STU-003,Di,not-an-email,01712345700,CSE,\n'
          'S4,Ed,ed@x.edu,01712345750,CSE,\n' // Student ID too short for a password
          'STU-005,Fa,fa@x.edu,01712345710,Physics,\n'
          'STU-006,Gi,gi@x.edu,01712345720,CSE,31/02/2006\n'
          'OLD-001,Ha,ha@x.edu,01712345730,CSE,\n' // existing student ID
          'STU-008,Ia,taken@x.edu,01712345740,CSE,\n'; // existing email
      final plan = BulkImportPlanner.plan(ImportKind.students, csv,
          departments: [_cse], existingStudentIds: {'old-001'}, existingEmails: {'taken@x.edu'});
      expect(plan.ready.map((r) => r.line), [2]);
      final errors = {for (final r in plan.withProblems) r.line: r.errors.join(' | ')};
      expect(errors[3], contains('more than once'));
      expect(errors[4], contains('more than once'));
      expect(errors[5], contains('not a valid email'));
      expect(errors[6], contains('at least'));
      expect(errors[7], contains('does not exist'));
      expect(errors[8], contains('not a date'));
      expect(errors[9], contains('already exists'));
      expect(errors[10], contains('already exists'));
    });

    test('department-scoped importers can only use their own department', () {
      const csv = 'Student ID,Full Name,Email,Contact Number,Department\nSTU-001,Ana,a@x.edu,01712345670,EEE\n';
      final plan = BulkImportPlanner.plan(ImportKind.students, csv, departments: [_cse, _eee], scopeDepartmentId: 'u1_CSE');
      expect(plan.withProblems.single.errors.single, contains('own department'));
    });
  });

  group('employees', () {
    final roles = [RbacService.systemRoleById(RbacService.mentorId)!, RbacService.systemRoleById(RbacService.proctorId)!];

    test('roles by name, phone as default password, department rules', () {
      const csv = 'Full Name,Email,Role,Department,Phone,Password\n'
          'T One,t1@x.edu,Teacher,CSE,01700000010,\n' // phone becomes the password
          'P One,p1@x.edu,proctor,,01700000020,Secret#1\n' // university-wide: no department needed
          'T Two,t2@x.edu,Teacher,,01700000030,\n' // teacher needs a department
          'X One,x1@x.edu,Vice Chancellor,CSE,01700000040,\n'; // role not assignable
      final plan = BulkImportPlanner.plan(ImportKind.employees, csv, departments: [_cse], roles: roles);
      expect(plan.ready.map((r) => r.line), [2, 3]);
      expect(plan.ready.first.payload['password'], '01700000010');
      expect(plan.ready.first.payload['mustChangePassword'], true);
      expect(plan.ready.first.payload['roleId'], RbacService.mentorId);
      expect(plan.ready[1].payload['password'], 'Secret#1');
      final errors = {for (final r in plan.withProblems) r.line: r.errors.join(' | ')};
      expect(errors[4], contains('Department is required'));
      expect(errors[5], contains('not one you can assign'));
    });
  });

  test('phone numbers: optional, checked, and saved with +88', () {
    const head = 'Student ID,Full Name,Email,Contact Number,Department\n';
    ImportRow row(String phone) => BulkImportPlanner.plan(ImportKind.students, '${head}STU-001,Ana,a@x.edu,$phone,CSE\n', departments: [_cse]).rows.single;
    expect(row('01712345678').payload['contactNumber'], '+8801712345678');
    expect(row('1712345678').payload['contactNumber'], '+8801712345678');
    expect(row('').errors, isEmpty);
    expect(row('12345').errors.single, contains('11 digits'));
  });

  test('the problem report lists line, reason and the original values', () {
    final plan = BulkImportPlanner.plan(ImportKind.students, 'Student ID,Full Name,Email,Contact Number,Department\nSTU-001,Ana,bad,01712345670,CSE\n',
        departments: [_cse]);
    final report = parseCsv(BulkImportPlanner.problemReport(ImportKind.students, [(plan.rows.single, 'bad email')]));
    expect(report[0].take(3), ['Line', 'Problem', 'Student ID']);
    expect(report[1].take(4), ['2', 'bad email', 'STU-001', 'Ana']);
  });
}
