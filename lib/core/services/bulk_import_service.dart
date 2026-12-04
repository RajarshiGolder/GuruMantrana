import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'bulk_import.dart';
import 'university_admin_service.dart';

/// Checks an uploaded CSV against the university's data and saves the valid
/// rows through the same functions the single-record forms use, so every
/// permission, scope and uniqueness rule still applies.
class BulkImportService {
  static final BulkImportService _instance = BulkImportService._internal();
  factory BulkImportService() => _instance;
  BulkImportService._internal();

  final _admin = UniversityAdminService();

  /// Who may import what.
  bool get canImportStudents => RbacService().can('students', RbacAction.create);
  bool get canImportEmployees =>
      RbacService().can('users', RbacAction.create) || RbacService().hasPermission('mentors.manage');

  List<ImportKind> get allowedKinds => [
        if (canImportStudents) ImportKind.students,
        if (canImportEmployees) ImportKind.employees,
      ];

  Future<ImportPlan> check(ImportKind kind, String csvText) async {
    if (!allowedKinds.contains(kind)) {
      throw Exception('You do not have permission to add ${kind == ImportKind.students ? 'students' : 'employees'}.');
    }
    final uni = AppSession().requireUniversityId;
    final db = FirebaseFirestore.instance;
    final departments = await _admin.getDepartments();
    final roles = kind == ImportKind.employees ? await _admin.assignableStaffRoles() : <RbacRole>[];
    final users = await db.collection('users').where('universityId', isEqualTo: uni).get();
    final students = kind == ImportKind.students
        ? await db.collection('students').where('universityId', isEqualTo: uni).get()
        : null;
    return BulkImportPlanner.plan(
      kind,
      csvText,
      departments: departments,
      scopeDepartmentId: _admin.scopeDepartmentId,
      roles: roles,
      existingEmails: {for (final d in users.docs) '${d.data()['email'] ?? ''}'.trim().toLowerCase()},
      existingStudentIds: {for (final d in students?.docs ?? const []) '${d.data()['studentId'] ?? ''}'.trim().toLowerCase()},
      semesters: kind == ImportKind.students ? await _admin.getAcademicListNames('semesters') : const [],
      batches: kind == ImportKind.students ? await _admin.getAcademicListNames('batches') : const [],
      sessions: kind == ImportKind.students ? await _admin.getAcademicSessionNames() : const [],
    );
  }

  /// Saves every valid row, one at a time. Returns the rows that failed and
  /// why. [onProgress] gets (done, total) after each row.
  Future<List<(ImportRow, String)>> run(ImportPlan plan, {String fileName = '', void Function(int done, int total)? onProgress}) async {
    final rows = plan.ready;
    final failed = <(ImportRow, String)>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      try {
        if (plan.kind == ImportKind.students) {
          await _admin.createStudent(Map<String, dynamic>.from(row.payload));
        } else {
          await _admin.createUser(Map<String, dynamic>.from(row.payload));
        }
      } catch (e) {
        failed.add((row, e.toString().replaceAll('Exception: ', '').replaceAll('An unexpected error occurred: ', '')));
      }
      onProgress?.call(i + 1, rows.length);
    }
    await AuditService().log(
      module: plan.kind == ImportKind.students ? AuditModule.students : AuditModule.users,
      action: plan.kind == ImportKind.students ? 'Imported students (CSV)' : 'Imported employees (CSV)',
      target: fileName.isEmpty ? 'CSV upload' : fileName,
      details: '${rows.length - failed.length} added, ${failed.length} failed, ${plan.withProblems.length} skipped with problems',
      departmentId: _admin.scopeDepartmentId,
    );
    return failed;
  }
}
