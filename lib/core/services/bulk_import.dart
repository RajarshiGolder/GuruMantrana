import '../forms/input_checks.dart';
import '../auth/auth_service.dart';
import '../auth/rbac_models.dart';
import '../models/department_option.dart';
import '../utils/csv.dart';

/// What a CSV file adds.
enum ImportKind { students, employees }

/// One column of an import template.
class ImportColumn {
  final String key;
  final String header;
  final bool required;
  final String example;
  final String help;
  const ImportColumn(this.key, this.header, {this.required = false, this.example = '', this.help = ''});
}

/// One data row of an uploaded file, checked and ready (or not) to save.
class ImportRow {
  /// Line number in the file (the header is line 1).
  final int line;
  final Map<String, String> values;
  final List<String> errors;

  /// What is sent to the create function when the row is valid.
  final Map<String, dynamic> payload;

  ImportRow(this.line, this.values, this.errors, this.payload);

  bool get isValid => errors.isEmpty;
  String get label => values['fullName']?.isNotEmpty == true ? values['fullName']! : (values['email'] ?? 'Row $line');
}

/// The result of checking a whole file.
class ImportPlan {
  final ImportKind kind;
  final List<ImportRow> rows;

  /// Problems with the file itself (missing columns, empty file…).
  final List<String> fileErrors;

  const ImportPlan(this.kind, this.rows, this.fileErrors);

  List<ImportRow> get ready => rows.where((r) => r.isValid).toList();
  List<ImportRow> get withProblems => rows.where((r) => !r.isValid).toList();
}

/// Checks CSV files against the templates. Pure (no database), so it can be
/// tested; [BulkImportService] supplies departments and roles and saves rows.
class BulkImportPlanner {
  static const maxRows = 500;

  static const studentColumns = [
    ImportColumn('studentId', 'Student ID', required: true, example: '0242310005101001', help: 'Also their first password'),
    ImportColumn('fullName', 'Full Name', required: true, example: 'Ayesha Rahman'),
    ImportColumn('email', 'Email', required: true, example: 'ayesha.rahman@student.example.edu', help: 'Their login'),
    ImportColumn('contactNumber', 'Contact Number', example: '01712345678', help: '11 digits starting with 01'),
    ImportColumn('department', 'Department', required: true, example: 'CSE', help: 'Department code or name'),
    ImportColumn('program', 'Program', example: 'B.Sc. in Computer Science and Engineering'),
    ImportColumn('batch', 'Batch', example: '2026'),
    ImportColumn('session', 'Session', example: 'Spring 2026'),
    ImportColumn('currentSemester', 'Current Semester', example: 'Semester 1'),
    ImportColumn('studentStatus', 'Status', example: 'Active', help: 'Defaults to Active'),
    ImportColumn('dateOfBirth', 'Date of Birth', example: '2006-04-15', help: 'YYYY-MM-DD, DD/MM/YYYY or MM/DD/YYYY'),
    ImportColumn('admissionDate', 'Admission Date', example: '2026-01-10'),
    ImportColumn('presentAddress', 'Present Address', example: 'Dhaka'),
    ImportColumn('permanentAddress', 'Permanent Address', example: 'Cumilla'),
    ImportColumn('fatherName', 'Father Name', example: 'Abdur Rahman'),
    ImportColumn('fatherContact', 'Father Contact', example: '01811111111'),
    ImportColumn('fatherEmail', 'Father Email', example: 'abdur.rahman@example.com', help: 'For guardian messages'),
    ImportColumn('motherName', 'Mother Name', example: 'Salma Begum'),
    ImportColumn('motherContact', 'Mother Contact', example: '01911111111'),
    ImportColumn('motherEmail', 'Mother Email', example: 'salma.begum@example.com', help: 'For guardian messages'),
    ImportColumn('cgpa', 'CGPA', example: '3.45', help: '0 to 5; leave blank to work it out from semester results'),
    ImportColumn('creditsCompleted', 'Credits Completed', example: '78'),
    ImportColumn('feeDue', 'Fee Due', example: '0', help: 'Amount still owed'),
    ImportColumn('idExpiry', 'ID Expiry', example: '2030-12-31', help: 'Student ID card expiry date'),
  ];

  static const employeeColumns = [
    ImportColumn('fullName', 'Full Name', required: true, example: 'Dr. Kamal Hossain'),
    ImportColumn('email', 'Email', required: true, example: 'kamal.hossain@example.edu', help: 'Their login'),
    ImportColumn('role', 'Role', required: true, example: 'Teacher', help: 'A position you may assign, e.g. Teacher'),
    ImportColumn('department', 'Department', example: 'CSE', help: 'Code or name; required except for university-wide roles'),
    ImportColumn('phone', 'Phone', example: '01700000000', help: '11 digits starting with 01'),
    ImportColumn('password', 'Password', example: '', help: 'Optional; when blank the phone number is the first password'),
    ImportColumn('employeeId', 'Employee ID', example: 'EMP-001'),
    ImportColumn('designation', 'Designation', example: 'Lecturer'),
    ImportColumn('employeeType', 'Employee Type', example: 'Faculty / Teacher'),
    ImportColumn('gender', 'Gender', example: 'Male'),
    ImportColumn('dateOfBirth', 'Date of Birth', example: '1985-02-20'),
    ImportColumn('joiningDate', 'Joining Date', example: '2026-01-01'),
    ImportColumn('presentAddress', 'Present Address', example: 'Dhaka'),
  ];

  static List<ImportColumn> columnsFor(ImportKind kind) => kind == ImportKind.students ? studentColumns : employeeColumns;

  /// A template file: the headers and one example row.
  static String template(ImportKind kind) {
    final cols = columnsFor(kind);
    return toCsv([for (final c in cols) c.header], [
      [for (final c in cols) c.example],
    ]);
  }

  /// Matches a header to a column, ignoring case, spaces, '_', '-' and '*'.
  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s_\-*]'), '');

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static final _shortDate = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})$');

  /// Reads YYYY-MM-DD, DD/MM/YYYY or (with [monthFirst]) MM/DD/YYYY, also
  /// with '-' or '.'. Null if invalid.
  static DateTime? parseDate(String s, {bool monthFirst = false}) {
    s = s.trim();
    var m = RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})$').firstMatch(s);
    int? y, mo, d;
    if (m != null) {
      y = int.parse(m[1]!);
      mo = int.parse(m[2]!);
      d = int.parse(m[3]!);
    } else {
      m = _shortDate.firstMatch(s);
      if (m == null) return null;
      d = int.parse(m[monthFirst ? 2 : 1]!);
      mo = int.parse(m[monthFirst ? 1 : 2]!);
      y = int.parse(m[3]!);
    }
    final date = DateTime(y, mo, d);
    // Reject impossible dates such as 31/02/2006.
    if (date.year != y || date.month != mo || date.day != d) return null;
    return date;
  }

  /// Whether the file writes short dates month first (MM/DD/YYYY, as Excel
  /// often saves them) rather than day first. Decided once for the whole
  /// file from any date that can only be read one way (a part above 12);
  /// day first when nothing tells.
  static bool monthFirstDates(Iterable<String> values) {
    var dayFirst = false, monthFirst = false;
    for (final v in values) {
      final m = _shortDate.firstMatch(v.trim());
      if (m == null) continue;
      if (int.parse(m[1]!) > 12) dayFirst = true;
      if (int.parse(m[2]!) > 12) monthFirst = true;
    }
    return monthFirst && !dayFirst;
  }

  /// "Semester 12" → the university's "Trimester 12": when no name matches,
  /// the term with the same number is used (only if exactly one has it).
  static String? matchByNumber(String value, List<String> allowed) {
    final n = RegExp(r'(\d+)\s*$').firstMatch(value.trim())?[1];
    if (n == null) return null;
    final same = allowed.where((a) => RegExp(r'(\d+)\s*$').firstMatch(a.trim())?[1] == n).toList();
    return same.length == 1 ? same.single : null;
  }

  /// "Spring 2023", "spring-23", "Spring'23" → the university's own
  /// spelling of that session, or null when it has none like it.
  static String? matchSession(String value, List<String> sessions) {
    String? key(String s) {
      final m = RegExp(r'(spring|summer|fall|autumn|winter)\W*(\d{4}|\d{2})\b', caseSensitive: false).firstMatch(s);
      if (m == null) return null;
      final season = m[1]!.toLowerCase() == 'autumn' ? 'fall' : m[1]!.toLowerCase();
      return '$season${m[2]!.substring(m[2]!.length - 2)}';
    }

    final k = key(value);
    if (k == null) return null;
    return sessions.where((s) => key(s) == k).firstOrNull;
  }

  /// Department by code, full name, "Name (CODE)", or the short name in
  /// brackets — e.g. "CSE" finds "Computer Science and Engineering (CSE)".
  static DepartmentOption? findDepartment(String v, List<DepartmentOption> departments) {
    String norm(String s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final n = norm(v);
    if (n.isEmpty) return null;
    Set<String> names(DepartmentOption d) {
      final bracket = RegExp(r'^(.*?)\s*\(([^()]+)\)\s*$').firstMatch(d.name);
      return {
        norm(d.code),
        norm(d.name),
        norm(d.label),
        if (bracket != null) ...{norm(bracket[1]!), norm(bracket[2]!)},
      }..remove('');
    }

    return departments.where((d) => names(d).contains(n)).firstOrNull;
  }

  /// Checks [csvText] for [kind].
  ///
  /// [departments]: the university's departments. [scopeDepartmentId]: the
  /// only department the importer may use (null = any). [roles]: positions
  /// the importer may assign (employees only).
  static ImportPlan plan(
    ImportKind kind,
    String csvText, {
    required List<DepartmentOption> departments,
    String? scopeDepartmentId,
    List<RbacRole> roles = const [],
    Set<String> existingEmails = const {},
    Set<String> existingStudentIds = const {},
    // The university's own semesters / batches; empty means any value.
    List<String> semesters = const [],
    List<String> batches = const [],
    // The university's sessions; a matching one is saved in its spelling.
    List<String> sessions = const [],
  }) {
    final table = parseCsv(csvText);
    if (table.isEmpty) return ImportPlan(kind, const [], const ['The file is empty.']);

    final cols = columnsFor(kind);
    final header = table.first;
    final index = <String, int>{};
    final unknown = <String>[];
    for (var i = 0; i < header.length; i++) {
      final col = cols.where((c) => _norm(c.header) == _norm(header[i]) || _norm(c.key) == _norm(header[i])).firstOrNull;
      if (col == null) {
        if (header[i].isNotEmpty) unknown.add(header[i]);
      } else {
        index[col.key] = i;
      }
    }
    final fileErrors = <String>[
      for (final c in cols)
        if (c.required && !index.containsKey(c.key)) 'Missing column "${c.header}". Download the template to see every column.',
    ];
    if (table.length == 1) fileErrors.add('The file has a header but no data rows.');
    if (table.length - 1 > maxRows) fileErrors.add('At most $maxRows rows per file; this one has ${table.length - 1}. Split it into smaller files.');
    if (fileErrors.isNotEmpty) return ImportPlan(kind, const [], fileErrors);

    DepartmentOption? findDept(String v) => findDepartment(v, departments);

    // Short dates are read the same way across the whole file.
    final dateKeys = [for (final c in cols) if (c.key == 'dateOfBirth' || c.key.endsWith('Date') || c.key == 'idExpiry') c.key];
    final monthFirst = monthFirstDates([
      for (var r = 1; r < table.length; r++)
        for (final k in dateKeys)
          if (index[k] != null && index[k]! < table[r].length) table[r][index[k]!],
    ]);

    RbacRole? findRole(String v) {
      final n = v.trim().toLowerCase();
      return roles.where((r) => r.name.toLowerCase() == n || r.id.toLowerCase() == n).firstOrNull;
    }

    final seenEmails = <String>{};
    final seenIds = <String>{};
    final rows = <ImportRow>[];
    for (var r = 1; r < table.length; r++) {
      final cells = table[r];
      final values = <String, String>{
        for (final e in index.entries) e.key: e.value < cells.length ? cells[e.value] : '',
      };
      String v(String key) => values[key]?.trim() ?? '';
      final errors = <String>[];
      // Phone numbers: 11 digits starting with 01, saved with +88.
      String phoneOf(String key, String label) {
        if (v(key).isEmpty) return '';
        if (!BdPhone.isValid(v(key))) {
          errors.add('$label "${v(key)}" must be 11 digits starting with 01');
          return v(key);
        }
        return BdPhone.save(v(key));
      }
      for (final c in cols) {
        if (c.required && v(c.key).isEmpty) errors.add('${c.header} is required');
      }

      final email = v('email').toLowerCase();
      if (email.isNotEmpty) {
        if (!_email.hasMatch(email)) {
          errors.add('"${v('email')}" is not a valid email');
        } else if (existingEmails.contains(email)) {
          errors.add('An account with this email already exists');
        } else if (!seenEmails.add(email)) {
          errors.add('This email appears more than once in the file');
        }
      }

      String? isoDate(String key, String label) {
        final s = v(key);
        if (s.isEmpty) return null;
        final d = parseDate(s, monthFirst: monthFirst);
        if (d == null) {
          errors.add('$label "$s" is not a date (use YYYY-MM-DD, DD/MM/YYYY or MM/DD/YYYY)');
          return null;
        }
        return d.toIso8601String();
      }

      DepartmentOption? dept;
      if (v('department').isNotEmpty) {
        dept = findDept(v('department'));
        if (dept == null) {
          errors.add('Department "${v('department')}" does not exist');
        } else if (scopeDepartmentId != null && dept.id != scopeDepartmentId) {
          errors.add('You can only add people to your own department');
        }
      }

      final Map<String, dynamic> payload;
      if (kind == ImportKind.students) {
        final id = v('studentId');
        if (id.isNotEmpty) {
          if (existingStudentIds.contains(id.toLowerCase())) {
            errors.add('Student ID "$id" already exists');
          } else if (!seenIds.add(id.toLowerCase())) {
            errors.add('Student ID "$id" appears more than once in the file');
          } else if (AuthService.passwordProblem(id) != null) {
            errors.add('Student ID must be at least ${AuthService.minPasswordLength} characters (it is the first password)');
          }
        }
        final phone = phoneOf('contactNumber', 'Contact number');
        double? number(String key, String label, {double? min, double? max}) {
          final s = v(key).replaceAll(',', '');
          if (s.isEmpty) return null;
          final n = double.tryParse(s);
          if (n == null) {
            errors.add('$label "${v(key)}" is not a number');
          } else if ((min != null && n < min) || (max != null && n > max)) {
            errors.add('$label must be between ${min ?? '…'} and ${max ?? '…'}');
          }
          return n;
        }

        // Semester / batch must be one the university set up (any case;
        // the official spelling is saved).
        String fromList(String key, String label, List<String> allowed) {
          final value = v(key);
          if (value.isEmpty || allowed.isEmpty) return value;
          final match = allowed.where((a) => a.toLowerCase() == value.toLowerCase()).firstOrNull ?? matchByNumber(value, allowed);
          if (match == null) {
            final shown = allowed.length > 6 ? '${allowed.take(6).join(', ')}…' : allowed.join(', ');
            errors.add('$label "$value" is not one of your university\'s ${label.toLowerCase()}s ($shown)');
            return value;
          }
          return match;
        }

        final semester = fromList('currentSemester', 'Semester', semesters);
        final batchValue = fromList('batch', 'Batch', batches);

        for (final (key, label) in [('fatherEmail', 'Father email'), ('motherEmail', 'Mother email')]) {
          if (v(key).isNotEmpty && !_email.hasMatch(v(key))) errors.add('$label "${v(key)}" is not a valid email');
        }
        payload = {
          'fatherEmail': v('fatherEmail'),
          'motherEmail': v('motherEmail'),
          'cgpa': number('cgpa', 'CGPA', min: 0, max: 5),
          'creditsCompleted': number('creditsCompleted', 'Credits completed', min: 0),
          'feeDue': number('feeDue', 'Fee due'),
          'idExpiry': isoDate('idExpiry', 'ID expiry'),
          'studentId': id,
          'studentName': v('fullName'),
          'email': email,
          'contactNumber': phone,
          'departmentId': dept?.id,
          'program': v('program'),
          'batch': batchValue,
          'session': matchSession(v('session'), sessions) ?? v('session').replaceAll(RegExp(r'\s+'), ' '),
          'currentSemester': semester,
          'studentStatus': v('studentStatus').isEmpty ? 'Active' : v('studentStatus'),
          'dateOfBirth': isoDate('dateOfBirth', 'Date of birth'),
          'admissionDate': isoDate('admissionDate', 'Admission date'),
          'presentAddress': v('presentAddress'),
          'permanentAddress': v('permanentAddress'),
          'fatherName': v('fatherName'),
          'fatherContact': phoneOf('fatherContact', 'Father contact'),
          'motherName': v('motherName'),
          'motherContact': phoneOf('motherContact', 'Mother contact'),
          'semesters': const [],
          'feeSectors': const [],
          'waivers': const [],
        };
      } else {
        RbacRole? role;
        if (v('role').isNotEmpty) {
          role = findRole(v('role'));
          if (role == null) {
            errors.add('Role "${v('role')}" is not one you can assign (${roles.map((r) => r.name).join(', ')})');
          } else if (dept == null && v('department').isEmpty && role.defaultDataScope != 'University') {
            errors.add('Department is required for the ${role.name} role');
          }
        }
        // The phone number as the person types it (01…) is the first password.
        final password = v('password').isNotEmpty ? v('password') : BdPhone.local(v('phone'));
        if (password.isEmpty) {
          errors.add('Give a password or a phone number (used as the first password)');
        } else if (AuthService.passwordProblem(password) != null) {
          errors.add(v('password').isNotEmpty
              ? 'Password must be at least ${AuthService.minPasswordLength} characters'
              : 'Phone number is too short to be the first password; add a Password column value');
        }
        payload = {
          'fullName': v('fullName'),
          'email': email,
          'roleId': role?.id,
          'departmentId': dept?.id,
          'phone': phoneOf('phone', 'Phone'),
          'password': password,
          'mustChangePassword': true,
          'employeeId': v('employeeId'),
          'designation': v('designation'),
          'employeeType': v('employeeType'),
          'gender': v('gender'),
          'dateOfBirth': isoDate('dateOfBirth', 'Date of birth'),
          'joiningDate': isoDate('joiningDate', 'Joining date'),
          'presentAddress': v('presentAddress'),
          'permanentAddress': v('presentAddress'),
          'emergencyContact': '',
          'assignedPrograms': const <String>[],
          'employmentStatus': 'Active',
          'accountStatus': 'Active',
          'activationMethod': 'Bulk import (CSV)',
        };
      }
      rows.add(ImportRow(r + 1, values, errors, payload));
    }
    return ImportPlan(kind, rows, unknown.isEmpty ? const [] : ['Ignored unknown column(s): ${unknown.join(', ')}']);
  }

  /// A CSV of the rows that were not imported and why, to fix and re-upload.
  static String problemReport(ImportKind kind, List<(ImportRow, String)> failed) {
    final cols = columnsFor(kind);
    return toCsv(
      ['Line', 'Problem', for (final c in cols) c.header],
      [
        for (final (row, reason) in failed) [row.line, reason, for (final c in cols) row.values[c.key] ?? ''],
      ],
    );
  }
}
