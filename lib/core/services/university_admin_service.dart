import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/auth_service.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../models/department_option.dart';
import '../models/mentoring_score.dart';
import '../models/student_counts.dart';
import '../models/attention.dart';
import 'audit_service.dart';
import 'notification_service.dart';
import 'guardian_card_service.dart';
import 'mentoring_service.dart';
import '../session/app_session.dart';
import '../data/live_query_cache.dart';

/// University-level data access. Every document written here carries the
/// signed-in user's `universityId`, and every query is filtered by it, so one
/// university can never read or change another university's records.
class UniversityAdminService {
  static final UniversityAdminService _instance = UniversityAdminService._internal();
  factory UniversityAdminService() => _instance;
  UniversityAdminService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ---------------------------------------------------------------------------
  // Tenant helpers
  // ---------------------------------------------------------------------------

  String get _universityId => AppSession().requireUniversityId;

  /// A query on [collection] limited to the current university.
  Query<Map<String, dynamic>> _scoped(String collection) {
    return _firestore
        .collection(collection)
        .where('universityId', isEqualTo: _universityId);
  }

  /// Document IDs chosen by admins (department or course codes) are prefixed
  /// with the university ID so two universities can both use, e.g., "CSE".
  String _tenantDocId(String code) => '${_universityId}_$code';

  /// Returns the document only if it belongs to the current university.
  Future<DocumentReference<Map<String, dynamic>>> _ownedDoc(
    String collection,
    String docId,
  ) async {
    final ref = _firestore.collection(collection).doc(docId);
    final snap = await ref.get();
    if (!snap.exists || snap.data()?['universityId'] != _universityId) {
      throw Exception('Record not found in your university.');
    }
    return ref;
  }

  /// Resolves the role picked in a user form and checks the signed-in user is
  /// allowed to give it: University Admin → admin positions only, admins and
  /// staff with users.create → staff positions only. University Admin and
  /// Master Admin can never be assigned here.
  Future<RbacRole> _assignableRole(String? roleId) async {
    if (roleId == null || roleId.isEmpty) {
      throw Exception('Select a role for this user.');
    }
    final rbac = RbacService();
    final allowedTiers = RbacService.assignableTiersFor(rbac.currentRole.tier);

    RbacRole? role = RbacService.systemRoleById(roleId);
    if (role == null) {
      final ref = await _ownedDoc('roles', roleId);
      role = RbacRole.fromFirestore(await ref.get());
    }

    if (!allowedTiers.contains(role.tier) || role.tier == RoleTier.universityOwner) {
      throw Exception('You are not allowed to assign the "${role.name}" role.');
    }
    if (role.tier == RoleTier.staff && !rbac.hasPermission('users.manage')) {
      // Coordinators manage teachers but not other staff positions.
      final teacherOnly = rbac.hasPermission('mentors.manage') && role.id == RbacService.mentorId;
      if (!teacherOnly) {
        throw Exception('You do not have permission to create or edit staff accounts.');
      }
    }
    return role;
  }

  /// Roles the signed-in user may pick in a staff form: everything for
  /// user managers, only the teacher (Mentor) role for coordinators.
  Future<List<RbacRole>> assignableStaffRoles() async {
    final rbac = RbacService();
    if (rbac.hasPermission('users.manage')) {
      return [...RbacService.systemRolesOfTier(RoleTier.staff), ...await getCustomRoles()];
    }
    if (rbac.hasPermission('mentors.manage')) {
      return [RbacService.systemRoleById(RbacService.mentorId)!];
    }
    return [];
  }

  // ---------------------------------------------------------------------------
  // Department scope
  // ---------------------------------------------------------------------------

  /// Matches no department, so a department-scoped user without a department
  /// sees nothing rather than everything.
  static const _noDepartment = '__no_department__';

  /// The department the signed-in user is limited to, or null when their role
  /// works across the whole university.
  String? get scopeDepartmentId {
    final rbac = RbacService();
    if (!rbac.hasRole || rbac.currentRole.defaultDataScope != 'Department') return null;
    final id = AppSession().departmentId;
    return (id == null || id.isEmpty) ? _noDepartment : id;
  }

  /// True when the user is department-scoped but has no department assigned.
  bool get isMissingDepartment => scopeDepartmentId == _noDepartment;

  /// [_scoped], further limited to the user's department when their role is
  /// department-scoped.
  Query<Map<String, dynamic>> _inScope(String collection) {
    final dept = scopeDepartmentId;
    final query = _scoped(collection);
    return dept == null ? query : query.where('departmentId', isEqualTo: dept);
  }

  /// Refuses writes that would place a record outside the user's department.
  void _checkDepartmentScope(String? departmentId) {
    final dept = scopeDepartmentId;
    if (dept != null && departmentId != dept) {
      throw Exception('You can only manage records in your own department.');
    }
  }

  Map<String, dynamic> _roleFields(RbacRole role) => {
        'roleId': role.id,
        'role': role.name,
        'roleTier': role.tier.name,
      };

  Timestamp? _toTimestamp(dynamic isoDate) {
    if (isoDate == null) return null;
    return Timestamp.fromDate(DateTime.parse(isoDate as String));
  }

  // ---------------------------------------------------------------------------
  // Students
  // ---------------------------------------------------------------------------

  Future<void> createStudent(Map<String, dynamic> data) async {
    _require('students', RbacAction.create);
    _checkDepartmentScope(data['departmentId'] as String?);
    final dept = await _departmentFields(data['departmentId'] as String?);

    // Every student gets a login: email is the username and the Student
    // ID is the first password (they can change it in their profile).
    final email = (data['email'] as String? ?? '').trim();
    final phone = (data['contactNumber'] as String? ?? '').trim();
    final studentCode = (data['studentId'] as String? ?? '').trim();
    if (studentCode.isEmpty) throw Exception('Student ID is required.');
    if (email.isEmpty) throw Exception('An email address is required; it is the student\'s login.');

    final idTaken = await _scoped('students').where('studentId', isEqualTo: studentCode).limit(1).get();
    if (idTaken.docs.isNotEmpty) {
      throw Exception('A student with the ID "$studentCode" already exists.');
    }
    final emailTaken = await _scoped('users').where('email', isEqualTo: email).limit(1).get();
    if (emailTaken.docs.isNotEmpty) {
      throw Exception('An account with the email "$email" already exists.');
    }
    if (AuthService.passwordProblem(studentCode) != null) {
      throw Exception('The Student ID must be at least ${AuthService.minPasswordLength} characters; it is the student\'s first password.');
    }
    // The student's Firebase login; no password is stored in the database.
    final authUid = await AuthService().createLogin(email: email, password: studentCode);

    try {
      final docRef = _firestore.collection('students').doc();
      final studentId = docRef.id;
      final accountRef = _firestore.collection('users').doc();
      final studentRole = RbacService.systemRoleById(RbacService.studentId)!;

      final studentData = {
        'id': studentId,
        'universityId': _universityId,
        'fullName': data['studentName'],
        'studentId': data['studentId'],
        'contactNumber': data['contactNumber'],
        'email': data['email'],
        'presentAddress': data['presentAddress'],
        'permanentAddress': data['permanentAddress'],
        'dateOfBirth': _toTimestamp(data['dateOfBirth']),
        'fatherName': data['fatherName'],
        'fatherOccupation': data['fatherOccupation'],
        'fatherIncome': data['fatherIncome'],
        'fatherContact': data['fatherContact'],
        'fatherEmail': data['fatherEmail'],
        'motherName': data['motherName'],
        'motherOccupation': data['motherOccupation'],
        'motherIncome': data['motherIncome'],
        'motherContact': data['motherContact'],
        'motherEmail': data['motherEmail'],
        ...dept,
        'program': data['program'],
        'batch': data['batch'],
        'session': data['session'],
        'currentSemester': data['currentSemester'],
        'studentStatus': data['studentStatus'],
        'admissionDate': _toTimestamp(data['admissionDate']),
        'sscInstitution': data['sscInstitution'],
        'sscBoard': data['sscBoard'],
        'sscGroup': data['sscGroup'],
        'sscPassingYear': data['sscPassingYear'],
        'sscGpa': data['sscGpa'],
        'sscRoll': data['sscRoll'],
        'sscReg': data['sscReg'],
        'hscInstitution': data['hscInstitution'],
        'hscBoard': data['hscBoard'],
        'hscGroup': data['hscGroup'],
        'hscPassingYear': data['hscPassingYear'],
        'hscGpa': data['hscGpa'],
        'hscRoll': data['hscRoll'],
        'hscReg': data['hscReg'],
        'semesters': data['semesters'],
        'feeSectors': data['feeSectors'],
        'waivers': data['waivers'],
        ..._figureFields(data),
        'accountUserId': accountRef.id,
        // The random code guardians use with the Student ID (guardian portal).
        'guardianCode': GuardianCardService.newCode(),
        // Inactivity is counted from here until the first activity.
        'lastActiveAt': FieldValue.serverTimestamp(),
        // Every student starts with the full mentoring score.
        'mentoringScore': ScoreRules.startScore,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // The student's login account, linked both ways to the record.
      final accountData = {
        'id': accountRef.id,
        'universityId': _universityId,
        'fullName': data['studentName'],
        'email': email,
        'phone': phone,
        ...dept,
        ..._roleFields(studentRole),
        'studentDocId': studentId,
        'accountStatus': 'Active',
        'activationMethod': 'Default password (Student ID)',
        'authUid': authUid,
        'mustChangePassword': true,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Both documents are written together, so there is never a student
      // without an account or an account without a student.
      final batch = _firestore.batch();
      batch.set(docRef, studentData);
      batch.set(accountRef, accountData);
      await batch.commit();
      await AuthService().linkAccount(authUid, accountRef.id);
      await GuardianCardService().refresh(studentId);

      await AuditService().log(
        module: AuditModule.students,
        action: 'Added student',
        target: '${data['studentName']} ($studentCode)',
        details: 'Department: ${dept['department'] ?? '-'}; login account created for $email',
        departmentId: dept['departmentId'] as String?,
      );
    } on FirebaseException catch (e) {
      throw Exception('Database Error: ${e.message}');
    } catch (e) {
      throw Exception('An unexpected error occurred: $e');
    }
  }

  /// CGPA, credits completed and fee due as entered (e.g. copied from the
  /// university's own system), and the ID card expiry. Blank values are
  /// stored as null, so tables work them out from semesters and fees.
  Map<String, dynamic> _figureFields(Map<String, dynamic> data) {
    num? n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}'.trim());
    final cgpa = n(data['cgpa']);
    if (cgpa != null && (cgpa < 0 || cgpa > 5)) throw Exception('CGPA must be between 0 and 5.');
    final credits = n(data['creditsCompleted']);
    if (credits != null && credits < 0) throw Exception('Credits completed cannot be negative.');
    return {
      'cgpa': cgpa,
      'creditsCompleted': credits,
      'feeDue': n(data['feeDue']),
      'idExpiry': '${data['idExpiry'] ?? ''}'.trim().isEmpty ? null : _toTimestamp(data['idExpiry']),
    };
  }

  /// Saves changes to a student record from the full student form. The email
  /// cannot change here because it is the student's login.
  Future<void> updateStudent(String docId, Map<String, dynamic> data) async {
    _require('students', RbacAction.edit);
    final ref = await _ownedDoc('students', docId);
    final current = (await ref.get()).data() ?? const {};
    if (current['archived'] == true) throw Exception('Restore this student before editing the record.');
    // Both the record's current department and the new one must be in scope.
    _checkDepartmentScope(current['departmentId'] as String?);
    _checkDepartmentScope(data['departmentId'] as String?);
    final dept = await _departmentFields(data['departmentId'] as String?);

    final studentCode = (data['studentId'] as String? ?? '').trim();
    final phone = (data['contactNumber'] as String? ?? '').trim();
    final email = (data['email'] as String? ?? '').trim();
    if (studentCode.isEmpty) throw Exception('Student ID is required.');
    if (email.toLowerCase() != '${current['email'] ?? ''}'.trim().toLowerCase()) {
      throw Exception('The email address is the student\'s login and cannot be changed here.');
    }
    final idTaken = await _scoped('students').where('studentId', isEqualTo: studentCode).limit(2).get();
    if (idTaken.docs.any((d) => d.id != docId)) {
      throw Exception('A student with the ID "$studentCode" already exists.');
    }

    final changes = <String, dynamic>{
      'fullName': data['studentName'],
      'studentId': studentCode,
      'contactNumber': phone,
      'presentAddress': data['presentAddress'],
      'permanentAddress': data['permanentAddress'],
      'dateOfBirth': _toTimestamp(data['dateOfBirth']),
      'fatherName': data['fatherName'],
      'fatherOccupation': data['fatherOccupation'],
      'fatherIncome': data['fatherIncome'],
      'fatherContact': data['fatherContact'],
      'fatherEmail': data['fatherEmail'],
      'motherName': data['motherName'],
      'motherOccupation': data['motherOccupation'],
      'motherIncome': data['motherIncome'],
      'motherContact': data['motherContact'],
      'motherEmail': data['motherEmail'],
      ...dept,
      'program': data['program'],
      'batch': data['batch'],
      'session': data['session'],
      'currentSemester': data['currentSemester'],
      'studentStatus': data['studentStatus'],
      'admissionDate': _toTimestamp(data['admissionDate']),
      'sscInstitution': data['sscInstitution'],
      'sscBoard': data['sscBoard'],
      'sscGroup': data['sscGroup'],
      'sscPassingYear': data['sscPassingYear'],
      'sscGpa': data['sscGpa'],
      'sscRoll': data['sscRoll'],
      'sscReg': data['sscReg'],
      'hscInstitution': data['hscInstitution'],
      'hscBoard': data['hscBoard'],
      'hscGroup': data['hscGroup'],
      'hscPassingYear': data['hscPassingYear'],
      'hscGpa': data['hscGpa'],
      'hscRoll': data['hscRoll'],
      'hscReg': data['hscReg'],
      'semesters': data['semesters'],
      'feeSectors': data['feeSectors'],
      'waivers': data['waivers'],
      ..._figureFields(data),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    try {
      final batch = _firestore.batch();
      batch.update(ref, changes);
      final accountId = current['accountUserId'] as String?;
      if (accountId != null && accountId.isNotEmpty) {
        // Keep the login account's name, phone and department in step.
        batch.update(_firestore.collection('users').doc(accountId), {
          'fullName': data['studentName'],
          'phone': phone,
          ...dept,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } on FirebaseException catch (e) {
      throw Exception('Database Error: ${e.message}');
    }
    await GuardianCardService().refresh(docId);
    await AuditService().log(
      module: AuditModule.students,
      action: 'Edited student',
      target: '${data['studentName']} ($studentCode)',
      details: 'Department: ${dept['department'] ?? '-'}',
      departmentId: dept['departmentId'] as String?,
    );
  }

  /// Archives a student: hidden from every list, login blocked, guardian
  /// card removed. Marks, meetings and history are kept, and the student
  /// can be restored.
  Future<void> archiveStudent(String docId, {String reason = ''}) =>
      _setArchived(docId, archived: true, reason: reason);

  /// Brings an archived student back with their previous status and login.
  Future<void> restoreStudent(String docId) => _setArchived(docId, archived: false);

  Future<void> _setArchived(String docId, {required bool archived, String reason = ''}) async {
    _require('students', archived ? RbacAction.delete : RbacAction.edit);
    final ref = await _ownedDoc('students', docId);
    final current = (await ref.get()).data() ?? const {};
    _checkDepartmentScope(current['departmentId'] as String?);
    if ((current['archived'] == true) == archived) {
      throw Exception(archived ? 'This student is already archived.' : 'This student is not archived.');
    }
    final name = '${current['fullName'] ?? 'Student'} (${current['studentId'] ?? '-'})';
    final accountId = current['accountUserId'] as String?;
    final accountRef = accountId == null || accountId.isEmpty ? null : _firestore.collection('users').doc(accountId);
    final account = accountRef == null ? null : (await accountRef.get()).data();

    try {
      final batch = _firestore.batch();
      if (archived) {
        batch.update(ref, {
          'archived': true,
          'archivedAt': FieldValue.serverTimestamp(),
          'archiveReason': reason.trim(),
          'statusBeforeArchive': current['studentStatus'],
          'studentStatus': 'Archived',
        });
        if (account != null) {
          batch.update(accountRef!, {
            'accountStatus': 'Suspended',
            'statusBeforeArchive': account['accountStatus'] ?? 'Active',
          });
        }
      } else {
        batch.update(ref, {
          'archived': false,
          'archivedAt': FieldValue.delete(),
          'archiveReason': FieldValue.delete(),
          'archiveKind': FieldValue.delete(),
          'inactiveRequestId': FieldValue.delete(),
          'lastActiveAt': FieldValue.serverTimestamp(),
          'statusBeforeArchive': FieldValue.delete(),
          'studentStatus': current['statusBeforeArchive'] ?? 'Active',
          'restoredAt': FieldValue.serverTimestamp(),
        });
        if (account != null) {
          batch.update(accountRef!, {
            'accountStatus': account['statusBeforeArchive'] ?? 'Active',
            'statusBeforeArchive': FieldValue.delete(),
          });
        }
      }
      await batch.commit();
    } on FirebaseException catch (e) {
      throw Exception('Database Error: ${e.message}');
    }
    await GuardianCardService().refresh(docId);
    await AuditService().log(
      module: AuditModule.students,
      action: archived ? 'Archived student' : 'Restored student',
      target: name,
      details: archived
          ? 'Login blocked; records kept.${reason.trim().isEmpty ? '' : ' Reason: ${reason.trim()}'}'
          : 'Login and previous status restored.',
      departmentId: current['departmentId'] as String?,
    );
  }

  // ---------------------------------------------------------------------------
  // Roles
  // ---------------------------------------------------------------------------

  /// Refuses the action unless the signed-in role has [module].[action].
  void _require(String module, String action) {
    if (!RbacService().can(module, action)) {
      throw Exception('You do not have permission to $action $module records.');
    }
  }

  void _requireRolePermission(String action) {
    if (!RbacService().can('roles', action)) {
      throw Exception('You do not have permission to $action positions.');
    }
  }

  /// Creates a custom staff position. Admin-only permissions are stripped,
  /// so a position can never act as an admin role.
  Future<void> createCustomRole({
    required String name,
    required String description,
    required List<String> permissions,
    required String dataScope,
  }) async {
    _requireRolePermission(RbacAction.create);
    final trimmed = name.trim();
    if (RbacService.systemRoleByName(trimmed) != null) {
      throw Exception('"$trimmed" is a built-in role name. Choose another name.');
    }
    final existing = await _scoped('roles').where('name', isEqualTo: trimmed).limit(1).get();
    if (existing.docs.isNotEmpty) {
      throw Exception('A position named "$trimmed" already exists.');
    }

    final docRef = _firestore.collection('roles').doc();
    await docRef.set({
      'id': docRef.id,
      'universityId': _universityId,
      'name': trimmed,
      'description': description.trim(),
      'isSystem': false,
      'isActive': true,
      'tier': RoleTier.staff.name,
      'permissions': RbacService.sanitizeCustomPermissions(permissions),
      'defaultDataScope': dataScope,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await AuditService().log(module: AuditModule.roles, action: 'Created position', target: trimmed, details: 'Data scope: $dataScope');
  }

  Future<void> updateCustomRole(
    String roleId, {
    required String name,
    required String description,
    required List<String> permissions,
    required String dataScope,
  }) async {
    _requireRolePermission(RbacAction.edit);
    final ref = await _ownedDoc('roles', roleId);
    final trimmed = name.trim();
    if (RbacService.systemRoleByName(trimmed) != null) {
      throw Exception('"$trimmed" is a built-in role name. Choose another name.');
    }
    final clash = await _scoped('roles').where('name', isEqualTo: trimmed).limit(2).get();
    if (clash.docs.any((d) => d.id != roleId)) {
      throw Exception('A position named "$trimmed" already exists.');
    }

    await ref.update({
      'name': trimmed,
      'description': description.trim(),
      'permissions': RbacService.sanitizeCustomPermissions(permissions),
      'defaultDataScope': dataScope,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Keep the display name on users holding this position in step.
    final holders = await _scoped('users').where('roleId', isEqualTo: roleId).get();
    if (holders.docs.isNotEmpty) {
      final batch = _firestore.batch();
      for (final doc in holders.docs) {
        batch.update(doc.reference, {'role': trimmed});
      }
      await batch.commit();
    }
    await AuditService().log(module: AuditModule.roles, action: 'Updated position', target: trimmed, details: 'Data scope: $dataScope');
  }

  /// Deletes a custom position. Refused while any user still holds it.
  Future<void> deleteCustomRole(String roleId) async {
    _requireRolePermission(RbacAction.delete);
    final ref = await _ownedDoc('roles', roleId);
    final holders = await _scoped('users').where('roleId', isEqualTo: roleId).limit(1).get();
    if (holders.docs.isNotEmpty) {
      throw Exception('This position is still assigned to users. Reassign them first.');
    }
    final name = (await ref.get()).data()?['name'] ?? roleId;
    await ref.delete();
    await AuditService().log(module: AuditModule.roles, action: 'Deleted position', target: '$name');
  }

  /// Custom positions of the current university.
  Future<List<RbacRole>> getCustomRoles() async {
    final snapshot = await _scoped('roles').get();
    return snapshot.docs.map(RbacService.customRoleFromDoc).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  // ---------------------------------------------------------------------------
  // Streams (all limited to the current university)
  // ---------------------------------------------------------------------------

  /// Admin Panel members, plus former members whose access was revoked
  /// (their records are kept).
  Stream<QuerySnapshot> streamAdminPanelMembers() {
    return LiveQueryCache().share(_key('users/adminPanel'),
        () => _scoped('users').where('roleTier', whereIn: [RoleTier.admin.name, revokedTier]).snapshots());
  }

  /// Role tier of an admin whose position was revoked: the security rules
  /// give this tier no access at all.
  static const revokedTier = 'revoked';

  /// Only the University Admin manages Admin Panel members.
  Future<(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)> _adminMember(String docId) async {
    if (RbacService().currentRole.tier != RoleTier.universityOwner) {
      throw Exception('Only the University Admin can manage Admin Panel members.');
    }
    final ref = await _ownedDoc('users', docId);
    final data = (await ref.get()).data() ?? const {};
    if (data['roleTier'] != RoleTier.admin.name && data['roleTier'] != revokedTier) {
      throw Exception('This account is not an Admin Panel member.');
    }
    if (docId == AppSession().userId) throw Exception('You cannot change your own account here.');
    return (ref, data);
  }

  /// Blocks (or unblocks) an Admin Panel member's sign-in. Takes effect at
  /// once: the security rules refuse every request from a suspended account.
  Future<void> setAdminSuspended(String docId, bool suspended) async {
    final (ref, data) = await _adminMember(docId);
    if (data['roleTier'] == revokedTier) throw Exception('This member\'s access was revoked.');
    await ref.update({
      'accountStatus': suspended ? 'Suspended' : 'Active',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await AuditService().log(
      module: AuditModule.adminPanel,
      action: suspended ? 'Suspended admin' : 'Reactivated admin',
      target: '${data['fullName'] ?? 'Admin'} (${data['email'] ?? '-'})',
      details: suspended ? 'Sign-in blocked.' : 'Sign-in allowed again.',
    );
  }

  /// Removes the member's admin position. The account record and its audit
  /// history are kept, and the member can no longer sign in.
  Future<void> revokeAdmin(String docId, {String reason = ''}) async {
    final (ref, data) = await _adminMember(docId);
    if (data['roleTier'] == revokedTier) throw Exception('Access is already revoked.');
    await ref.update({
      'revokedRoleId': data['roleId'],
      'revokedRole': data['role'],
      'statusBeforeRevoke': data['accountStatus'] ?? 'Active',
      'roleId': '',
      'role': 'Access revoked',
      'roleTier': revokedTier,
      'accountStatus': 'Revoked',
      'revokedAt': FieldValue.serverTimestamp(),
      'revokeReason': reason.trim(),
    });
    await AuditService().log(
      module: AuditModule.adminPanel,
      action: 'Revoked admin access',
      target: '${data['fullName'] ?? 'Admin'} (${data['email'] ?? '-'})',
      details: 'Position "${data['role'] ?? '-'}" removed; record kept.${reason.trim().isEmpty ? '' : ' Reason: ${reason.trim()}'}',
    );
  }

  /// Gives a revoked member their admin position back.
  Future<void> reinstateAdmin(String docId) async {
    final (ref, data) = await _adminMember(docId);
    if (data['roleTier'] != revokedTier) throw Exception('This member\'s access is not revoked.');
    final role = RbacService.systemRoleById('${data['revokedRoleId'] ?? ''}') ??
        RbacService.systemRolesOfTier(RoleTier.admin).first;
    await ref.update({
      ..._roleFields(role),
      'accountStatus': data['statusBeforeRevoke'] ?? 'Active',
      'revokedRoleId': FieldValue.delete(),
      'revokedRole': FieldValue.delete(),
      'statusBeforeRevoke': FieldValue.delete(),
      'revokedAt': FieldValue.delete(),
      'revokeReason': FieldValue.delete(),
      'reinstatedAt': FieldValue.serverTimestamp(),
    });
    await AuditService().log(
      module: AuditModule.adminPanel,
      action: 'Reinstated admin',
      target: '${data['fullName'] ?? 'Admin'} (${data['email'] ?? '-'})',
      details: 'Position "${role.name}" given back.',
    );
  }

  /// Staff accounts (coordinators, mentors, custom positions). Limited to
  /// the user's department for department-scoped roles.
  /// Live queries are shared across pages (see LiveQueryCache): the key
  /// names the collection, university, department scope and filter.
  String _key(String what) => '$what|$_universityId|${scopeDepartmentId ?? '*'}';

  Stream<QuerySnapshot<Map<String, dynamic>>> _sharedInScope(String collection, String what,
          Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>> q) filter) =>
      LiveQueryCache().share(_key('$collection/$what'), () => filter(_inScope(collection)).snapshots());

  Stream<QuerySnapshot> streamEmployees() =>
      _sharedInScope('users', 'staff', (q) => q.where('roleTier', isEqualTo: RoleTier.staff.name));

  /// Teachers (Mentor role), limited to the user's department when scoped.
  Stream<QuerySnapshot> streamMentors() =>
      _sharedInScope('users', 'teachers', (q) => q.where('roleId', isEqualTo: RbacService.mentorId));

  /// Students mentored by the signed-in teacher (their "Assigned Students"
  /// scope). A session without a user ID (demo logins) matches nobody.
  Stream<QuerySnapshot> streamMyMentees() {
    final me = AppSession().userId;
    final id = (me == null || me.isEmpty) ? '__no_user__' : me;
    return LiveQueryCache()
        .share(_key('students/mentees/$id'), () => _scoped('students').where('assignedMentorId', isEqualTo: id).snapshots())
        .map(_ActiveStudents.new);
  }

  /// Students, limited to the user's department when scoped. Archived
  /// students are left out unless [archived] is true, which lists only them.
  /// Active and archived lists share one query.
  Stream<QuerySnapshot> streamStudents({bool archived = false}) {
    // Archived students are few: read only them, not the whole list.
    if (archived) {
      return _sharedInScope('students', 'archived', (q) => q.where('archived', isEqualTo: true))
          .map((s) => _ActiveStudents(s, archivedOnly: true));
    }
    return _sharedInScope('students', 'all', (q) => q).map(_ActiveStudents.new);
  }

  // ---------------------------------------------------------------------------
  // Mentor assignments
  // ---------------------------------------------------------------------------

  /// Assigns [mentorUserId] as mentor of each student in [studentDocIds].
  /// The mentor must hold the Mentor role, and for department-scoped users
  /// both the mentor and the students must be in their department.
  /// Every change is also written to `mentorAssignments` as history.
  Future<void> assignMentor({
    required List<String> studentDocIds,
    required String mentorUserId,
    String remarks = '',
  }) async {
    _require('assignments', RbacAction.create);
    if (studentDocIds.isEmpty) throw Exception('Select at least one student.');

    final mentorRef = await _ownedDoc('users', mentorUserId);
    final mentor = (await mentorRef.get()).data() ?? const {};
    if (mentor['roleId'] != RbacService.mentorId) {
      throw Exception('The selected person is not a mentor.');
    }
    _checkDepartmentScope(mentor['departmentId'] as String?);
    final mentorName = (mentor['fullName'] as String?) ?? 'Mentor';

    final batch = _firestore.batch();
    final newMentees = <String>[];
    final studentAccounts = <String?>[];
    for (final studentDocId in studentDocIds) {
      final studentRef = await _ownedDoc('students', studentDocId);
      final student = (await studentRef.get()).data() ?? const {};
      _checkDepartmentScope(student['departmentId'] as String?);
      if (student['assignedMentorId'] == mentorUserId) continue;
      newMentees.add('${student['fullName']}');
      studentAccounts.add(student['accountUserId'] as String?);

      batch.update(studentRef, {
        'assignedMentorId': mentorUserId,
        'assignedMentorName': mentorName,
        'mentorAssignedAt': FieldValue.serverTimestamp(),
      });
      batch.set(_firestore.collection('mentorAssignments').doc(), {
        'universityId': _universityId,
        'departmentId': student['departmentId'],
        'studentDocId': studentDocId,
        'studentId': student['studentId'],
        'studentName': student['fullName'],
        'previousMentorId': student['assignedMentorId'],
        'previousMentorName': student['assignedMentorName'],
        'mentorId': mentorUserId,
        'mentorName': mentorName,
        'remarks': remarks.trim(),
        'assignedBy': AppSession().fullName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    for (final id in studentDocIds) {
      await GuardianCardService().refresh(id);
      // Counselling requests that were waiting for a mentor move to this one.
      await MentoringService().handOverWaitingRequests(id, mentorUserId, mentorName);
    }
    await AuditService().log(
      module: AuditModule.assignments,
      action: 'Assigned mentor',
      target: mentorName,
      details: '${studentDocIds.length} student(s)${remarks.trim().isEmpty ? '' : ' — ${remarks.trim()}'}',
      departmentId: mentor['departmentId'] as String?,
    );
    if (newMentees.isNotEmpty) {
      await NotificationService().send(
        recipientUserIds: [mentorUserId],
        title: 'New mentee${newMentees.length == 1 ? '' : 's'} assigned',
        message: 'You are now the mentor of ${newMentees.join(', ')}.',
        type: NotificationType.assignment,
      );
      await NotificationService().send(
        recipientUserIds: studentAccounts,
        title: 'Your mentor has been assigned',
        message: '$mentorName is now your mentor.',
        type: NotificationType.assignment,
      );
    }
  }

  /// Assignment history, limited to the user's department when scoped.
  /// Staff accounts plus active students, counted on the server (a count
  /// costs about one read per 1,000 records, instead of reading them all).
  /// Kept for 2 minutes so dashboard rebuilds do not repeat it.
  Future<int> countManagedRecords() {
    final key = _key('count/managed');
    final hit = _countCache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < const Duration(minutes: 2)) return hit.$2;
    Future<int> count(Query<Map<String, dynamic>> q) async => (await q.count().get()).count ?? 0;
    final result = () async {
      final counts = await Future.wait([
        count(_inScope('users').where('roleTier', isEqualTo: RoleTier.staff.name)),
        count(_inScope('students')),
        count(_inScope('students').where('archived', isEqualTo: true)),
      ]);
      return counts[0] + counts[1] - counts[2];
    }();
    _countCache[key] = (DateTime.now(), result);
    result.catchError((_) {
      _countCache.remove(key);
      return 0;
    });
    return result;
  }

  final Map<String, (DateTime, Future<int>)> _countCache = {};

  // ---------------------------------------------------------------------------
  // Large student lists: pages, counts and server-side search
  // ---------------------------------------------------------------------------

  /// Students per page in paged lists.
  static const studentPageSize = 100;

  /// The first [limit] students in scope, in Student ID order (live), as
  /// stored: archived ones included, so the caller can tell from the size
  /// whether more exist. Lists start with one page and grow by "Load more";
  /// nothing beyond is read.
  Stream<QuerySnapshot<Map<String, dynamic>>> streamStudentPage(int limit, {bool descending = false}) => LiveQueryCache().share(
      _key('students/page/$limit${descending ? '/desc' : ''}'),
      () => _inScope('students').orderBy('studentId', descending: descending).limit(limit).snapshots());

  /// The most students one ID range may select.
  static const idRangeMax = 500;

  /// Students in scope whose Student ID is between [from] and [to]
  /// (inclusive, either order), e.g. 0242310005101400 – 0242310005101450.
  /// Numeric IDs are compared as numbers of the same length, so a shorter
  /// or longer ID never slips into the range. Archived students are left out.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> studentsInIdRange(String from, String to) async {
    var a = from.trim(), b = to.trim();
    if (a.isEmpty || b.isEmpty) throw Exception('Enter the first and the last Student ID of the range.');
    final numeric = RegExp(r'^\d+$');
    final sameLengthNumbers = numeric.hasMatch(a) && numeric.hasMatch(b) && a.length == b.length;
    if (numeric.hasMatch(a) && numeric.hasMatch(b) && a.length != b.length) {
      throw Exception('Both Student IDs must have the same number of digits.');
    }
    if (a.compareTo(b) > 0) (a, b) = (b, a);
    final snap = await _inScope('students').orderBy('studentId').startAt([a]).endAt([b]).limit(idRangeMax + 1).get();
    if (snap.size > idRangeMax) {
      throw Exception('More than $idRangeMax students are in this range. Choose a smaller range.');
    }
    return [
      for (final d in snap.docs)
        if (d.data()['archived'] != true &&
            (!sameLengthNumbers || ('${d.data()['studentId']}'.length == a.length && numeric.hasMatch('${d.data()['studentId']}'))))
          d,
    ];
  }

  /// Students in scope whose Student ID or name starts with [text] (up to
  /// 20), found on the server without loading the whole list.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> searchStudents(String text) async {
    final t = text.trim();
    if (t.isEmpty) return const [];
    String title(String s) => s.split(' ').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase()).join(' ');
    final tries = <(String, String)>{('studentId', t), ('studentId', t.toUpperCase()), ('fullName', t), ('fullName', title(t))};
    final results = await Future.wait([
      for (final (field, value) in tries)
        _inScope('students').orderBy(field).startAt([value]).endAt(['$value']).limit(20).get(),
    ]);
    final seen = <String>{};
    return [
      for (final r in results)
        for (final d in r.docs)
          if (d.data()['archived'] != true && seen.add(d.id)) d,
    ].take(20).toList();
  }

  /// Dashboard numbers for the user's scope, or for [departmentId] when a
  /// university-wide user looks at one department. Counted on the server
  /// and kept for 2 minutes. Null if the counts could not be made.
  Future<StudentCounts?> studentCounts({String? departmentId}) async {
    final scope = scopeDepartmentId ?? departmentId;
    final key = 'studentCounts|$_universityId|${scope ?? '*'}';
    final hit = _statsCache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < const Duration(minutes: 2)) return hit.$2;
    final future = () async {
      try {
        Query<Map<String, dynamic>> base() {
          final q = _scoped('students');
          return scope == null ? q : q.where('departmentId', isEqualTo: scope);
        }

        Query<Map<String, dynamic>> filterFor(String k) {
          var q = base();
          if (k.startsWith('archived')) q = q.where('archived', isEqualTo: true);
          if (k.startsWith('ra')) q = q.where('studentStatus', isEqualTo: StudentCounts.requiresAttention);
          // "Has a mentor". (isNotEqualTo: null would be read as "no filter".)
          if (k == 'assigned' || k == 'archivedAssigned') q = q.where('assignedMentorId', isNull: false);
          if (k.contains('evel:')) q = q.where('attention.level', isEqualTo: k.split(':').last);
          if (k.startsWith('status:')) q = q.where('studentStatus', isEqualTo: k.substring(7));
          return q;
        }

        final keys = StudentCounts.rawKeys;
        final values = await Future.wait([for (final k in keys) filterFor(k).count().get()]);
        return StudentCounts.fromRaw({for (var i = 0; i < keys.length; i++) keys[i]: values[i].count ?? 0});
      } catch (e) {
        _statsCache.remove(key);
        return null;
      }
    }();
    _statsCache[key] = (DateTime.now(), future);
    return future;
  }

  final Map<String, (DateTime, Future<StudentCounts?>)> _statsCache = {};

  /// Number of (active) mentees of each teacher, counted on the server.
  Future<Map<String, int>> menteeCounts(List<String> teacherIds) async {
    final key = 'mentees|$_universityId|${teacherIds.join(',')}';
    final hit = _menteeCache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < const Duration(minutes: 2)) return hit.$2;
    final future = () async {
      final counts = await Future.wait([
        for (final id in teacherIds) _scoped('students').where('assignedMentorId', isEqualTo: id).count().get(),
      ]);
      return {for (var i = 0; i < teacherIds.length; i++) teacherIds[i]: counts[i].count ?? 0};
    }();
    _menteeCache[key] = (DateTime.now(), future);
    future.catchError((_) {
      _menteeCache.remove(key);
      return <String, int>{};
    });
    return future;
  }

  final Map<String, (DateTime, Future<Map<String, int>>)> _menteeCache = {};

  /// Students in scope at any risk level or marked "Requires Attention"
  /// (not archived). Usually a small share of all students, so reports can
  /// list them without loading everyone.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> atRiskStudents() async {
    final results = await Future.wait([
      _inScope('students').where('attention.level', whereIn: [AttentionLevel.moderate, AttentionLevel.high, AttentionLevel.serious]).get(),
      _inScope('students').where('studentStatus', isEqualTo: StudentCounts.requiresAttention).get(),
    ]);
    final seen = <String>{};
    return [
      for (final r in results)
        for (final d in r.docs)
          if (d.data()['archived'] != true && seen.add(d.id)) d,
    ];
  }

  /// The [limit] lowest mentoring scores in scope (not archived). Students
  /// without a recorded score (still at the starting 100) are not listed.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> lowestScoreStudents(int limit) async {
    final snap = await _inScope('students').orderBy('mentoringScore').limit(limit).get();
    return snap.docs.where((d) => d.data()['archived'] != true).toList();
  }

  /// Student records by document ID (in scope), 30 per query.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> studentsByIds(Iterable<String> ids) async {
    final list = ids.toList();
    final out = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (var i = 0; i < list.length; i += 30) {
      final chunk = list.sublist(i, i + 30 > list.length ? list.length : i + 30);
      out.addAll((await _scoped('students').where(FieldPath.documentId, whereIn: chunk).get()).docs);
    }
    return out;
  }

  /// Each teacher's mentees and their average mentoring score, worked out
  /// on the server (count / sum / average), so no student is downloaded.
  /// Students without a recorded score count as the starting 100.
  Future<Map<String, MenteeStats>> menteeStats(List<String> teacherIds) async {
    final key = 'menteeStats|$_universityId|${teacherIds.join(',')}';
    final hit = _menteeStatsCache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < const Duration(minutes: 2)) return hit.$2;
    final future = () async {
      // The sum/average query only sees students with a recorded score, so
      // the number of mentees comes from a separate plain count.
      final totalsFuture = menteeCounts(teacherIds);
      totalsFuture.ignore();
      final snaps = await Future.wait([
        for (final id in teacherIds)
          _scoped('students')
              .where('assignedMentorId', isEqualTo: id)
              .aggregate(sum('mentoringScore'), average('mentoringScore'))
              .get(),
      ]);
      final totals = await totalsFuture;
      return {
        for (var i = 0; i < teacherIds.length; i++) teacherIds[i]: MenteeStats.fromAggregate(
            totals[teacherIds[i]] ?? 0, snaps[i].getSum('mentoringScore'), snaps[i].getAverage('mentoringScore')),
      };
    }();
    _menteeStatsCache[key] = (DateTime.now(), future);
    // A failure (e.g. an index still building) is not kept.
    future.catchError((_) {
      _menteeStatsCache.remove(key);
      return <String, MenteeStats>{};
    });
    return future;
  }

  final Map<String, (DateTime, Future<Map<String, MenteeStats>>)> _menteeStatsCache = {};

  /// Department name -> student counts, for every department in scope.
  Future<Map<String, StudentCounts>> departmentCounts() async {
    final scope = scopeDepartmentId;
    final depts = scope == null
        ? (await _scoped('departments').get()).docs
        : [await _firestore.collection('departments').doc(scope).get()];
    final names = [for (final d in depts) '${d.data()?['name'] ?? d.id}'];
    final counts = await Future.wait([for (final d in depts) studentCounts(departmentId: d.id)]);
    return {
      for (var i = 0; i < depts.length; i++)
        if (counts[i] != null) names[i]: counts[i]!,
    };
  }

  Stream<QuerySnapshot> streamAssignmentHistory() => _sharedInScope('mentorAssignments', 'all', (q) => q);

  Stream<QuerySnapshot> streamPendingUserActivations() =>
      _sharedInScope('users', 'pending', (q) => q.where('accountStatus', isEqualTo: 'Pending Activation'));

  // ---------------------------------------------------------------------------
  // Users
  // ---------------------------------------------------------------------------

  Future<void> createUser(Map<String, dynamic> data) async {
    final role = await _assignableRole(data['roleId'] as String?);
    _checkDepartmentScope(data['departmentId'] as String?);
    final dept = await _departmentFields(data['departmentId'] as String?, required: role.tier == RoleTier.staff && role.defaultDataScope != 'University');

    // Emails must be unique: checked here within the university, and across
    // the platform by Firebase Authentication when the login is created.
    final email = (data['email'] as String? ?? '').trim();
    final taken = await _scoped('users').where('email', isEqualTo: email).limit(1).get();
    if (taken.docs.isNotEmpty) {
      throw Exception('An account with the email "$email" already exists.');
    }
    // The Firebase login; the password itself is not stored in the database.
    final authUid = await AuthService().createLogin(email: email, password: (data['password'] as String? ?? '').trim());

    try {
      final docRef = _firestore.collection('users').doc();
      final userId = docRef.id;

      final userData = {
        'id': userId,
        'universityId': _universityId,
        'fullName': data['fullName'],
        'employeeId': data['employeeId'],
        'email': data['email'],
        'phone': data['phone'],
        'emergencyContact': data['emergencyContact'],
        'presentAddress': data['presentAddress'],
        'permanentAddress': data['permanentAddress'],
        'gender': data['gender'],
        'dateOfBirth': _toTimestamp(data['dateOfBirth']),
        ...dept,
        'employeeType': data['employeeType'],
        'designation': data['designation'],
        'employmentStatus': data['employmentStatus'],
        'assignedPrograms': data['assignedPrograms'],
        'joiningDate': _toTimestamp(data['joiningDate']),
        ..._roleFields(role),
        'accountStatus': data['accountStatus'],
        'activationMethod': data['activationMethod'],
        'authUid': authUid,
        // Accounts created with a default password (e.g. CSV import) must
        // choose their own on first sign-in.
        if (data['mustChangePassword'] == true) 'mustChangePassword': true,
        'createdAt': FieldValue.serverTimestamp(),
      };

      await docRef.set(userData);
      await AuthService().linkAccount(authUid, userId);
      await AuditService().log(
        module: role.tier == RoleTier.admin ? AuditModule.adminPanel : AuditModule.users,
        action: role.tier == RoleTier.admin ? 'Appointed admin' : 'Created staff account',
        target: '${data['fullName']} ($email)',
        details: 'Role: ${role.name}',
        departmentId: dept['departmentId'] as String?,
      );
    } on FirebaseException catch (e) {
      throw Exception('Database Error: ${e.message}');
    } catch (e) {
      throw Exception('An unexpected error occurred: $e');
    }
  }

  /// Gives an account (staff, admin or student login) that has no login yet
  /// a password. Allowed for the same people who may edit that account:
  /// students → students.edit; staff/admins → accounts below your own tier,
  /// teachers only for coordinators; department-scoped users only within
  /// their department.
  /// Gives a student a new guardian access code (e.g. the old one was
  /// shared with the wrong person); the old code stops working at once.
  /// Also used to give a code to a student who has none. Returns the code.
  Future<String> regenerateGuardianCode(String studentDocId) async {
    _require('students', RbacAction.edit);
    final ref = await _ownedDoc('students', studentDocId);
    final current = (await ref.get()).data() ?? const <String, dynamic>{};
    _checkDepartmentScope(current['departmentId'] as String?);
    final code = GuardianCardService.newCode();
    await ref.update({'guardianCode': code});
    await GuardianCardService().refresh(studentDocId);
    await AuditService().log(
      module: AuditModule.students,
      action: (current['guardianCode'] as String?)?.isNotEmpty == true ? 'Regenerated guardian access code' : 'Created guardian access code',
      target: '${current['fullName']} (${current['studentId']})',
      departmentId: current['departmentId'] as String?,
    );
    return code;
  }

  Future<void> setAccountPassword(String userDocId, String password) async {
    final ref = await _ownedDoc('users', userDocId);
    final current = (await ref.get()).data() ?? const <String, dynamic>{};
    final isStudent = current['roleId'] == RbacService.studentId;
    if (isStudent) {
      _require('students', RbacAction.edit);
    } else {
      final allowed = RbacService.assignableTiersFor(RbacService().currentRole.tier);
      final tier = RoleTier.values.where((t) => t.name == current['roleTier']).firstOrNull;
      if (tier == null || !allowed.contains(tier)) {
        throw Exception('You are not allowed to set a password for this account.');
      }
      if (!RbacService().hasPermission('users.manage') && current['roleId'] != RbacService.mentorId) {
        throw Exception('You can only set passwords for teacher accounts.');
      }
    }
    _checkDepartmentScope(current['departmentId'] as String?);

    await AuthService().setInitialPassword(ref, current, password);
    await AuditService().log(
      module: isStudent ? AuditModule.students : (current['roleTier'] == RoleTier.admin.name ? AuditModule.adminPanel : AuditModule.users),
      action: 'Set account password',
      target: '${current['fullName']} (${current['email']})',
      departmentId: current['departmentId'] as String?,
    );
  }

  Future<void> updateUser(String docId, Map<String, dynamic> data) async {
    final ref = await _ownedDoc('users', docId);
    final current = (await ref.get()).data() ?? const {};

    // Only accounts below your own tier can be edited (an admin can't edit
    // the University Admin or another admin through the staff screens).
    final allowed = RbacService.assignableTiersFor(RbacService().currentRole.tier);
    final currentTier = RoleTier.values.where((t) => t.name == current['roleTier']).firstOrNull;
    if (currentTier != null && !allowed.contains(currentTier)) {
      throw Exception('You are not allowed to edit this account.');
    }
    // Department-scoped users can only edit accounts in their department,
    // and can't move them to another one.
    _checkDepartmentScope(current['departmentId'] as String?);
    _checkDepartmentScope(data['departmentId'] as String?);
    // Without users.manage (e.g. coordinators) only teacher accounts can be edited.
    if (!RbacService().hasPermission('users.manage') && current['roleId'] != RbacService.mentorId) {
      throw Exception('You can only edit teacher accounts.');
    }
    final role = await _assignableRole(data['roleId'] as String?);
    final dept = await _departmentFields(data['departmentId'] as String?, required: role.tier == RoleTier.staff && role.defaultDataScope != 'University');

    final email = (data['email'] as String? ?? '').trim();
    if (email != current['email']) {
      final taken = await _scoped('users').where('email', isEqualTo: email).limit(1).get();
      if (taken.docs.any((d) => d.id != docId)) {
        throw Exception('An account with the email "$email" already exists.');
      }
    }

    try {
      final userData = {
        'fullName': data['fullName'],
        'employeeId': data['employeeId'],
        'email': data['email'],
        'phone': data['phone'],
        'emergencyContact': data['emergencyContact'],
        'presentAddress': data['presentAddress'],
        'permanentAddress': data['permanentAddress'],
        'gender': data['gender'],
        'dateOfBirth': _toTimestamp(data['dateOfBirth']),
        ...dept,
        'employeeType': data['employeeType'],
        'designation': data['designation'],
        'employmentStatus': data['employmentStatus'],
        'assignedPrograms': data['assignedPrograms'],
        'joiningDate': _toTimestamp(data['joiningDate']),
        ..._roleFields(role),
        'rbacRole': FieldValue.delete(), // replaced by roleId
        'accountStatus': data['accountStatus'],
        'activationMethod': data['activationMethod'],
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await ref.update(userData);
      await AuditService().log(
        module: role.tier == RoleTier.admin ? AuditModule.adminPanel : AuditModule.users,
        action: role.tier == RoleTier.admin ? 'Updated admin' : 'Updated staff account',
        target: '${data['fullName']} ($email)',
        details: 'Role: ${role.name}${current['roleId'] != role.id ? ' (was ${current['role']})' : ''}; status: ${data['accountStatus']}',
        departmentId: dept['departmentId'] as String?,
      );
    } on FirebaseException catch (e) {
      throw Exception('Database Error: ${e.message}');
    } catch (e) {
      throw Exception('An unexpected error occurred: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Lookup lists for forms
  // ---------------------------------------------------------------------------

  /// Departments of the current university, sorted by name, for pickers.
  Future<List<DepartmentOption>> getDepartments() async {
    final snapshot = await _scoped('departments').get();
    final scope = scopeDepartmentId;
    return snapshot.docs
        // Department-scoped users can only pick their own department.
        .where((doc) => scope == null || doc.id == scope)
        .map((doc) => DepartmentOption(
              id: doc.id,
              code: (doc.data()['id'] as String?) ?? '',
              name: (doc.data()['name'] as String?) ?? 'Unnamed department',
            ))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Turns a picked department into the fields stored on a user or student:
  /// `departmentId` links to the department record, and `department` keeps
  /// its current name for display (kept in step by [updateDepartment]).
  Future<Map<String, dynamic>> _departmentFields(String? departmentId, {bool required = true}) async {
    if (departmentId == null || departmentId.isEmpty) {
      if (!required) return {'departmentId': null, 'department': null};
      throw Exception('Select a department.');
    }
    final ref = await _ownedDoc('departments', departmentId);
    final name = (await ref.get()).data()?['name'] as String?;
    return {'departmentId': departmentId, 'department': name};
  }

  /// Applies [data] to every document in [collection] that links to the
  /// department, in batches under Firestore's 500-write limit.
  Future<void> _updateDepartmentHolders(String collection, String departmentId, Map<String, dynamic> data) async {
    final snapshot = await _scoped(collection).where('departmentId', isEqualTo: departmentId).get();
    const maxBatchSize = 450;
    for (var i = 0; i < snapshot.docs.length; i += maxBatchSize) {
      final batch = _firestore.batch();
      for (final doc in snapshot.docs.skip(i).take(maxBatchSize)) {
        batch.update(doc.reference, data);
      }
      await batch.commit();
    }
  }

  Future<List<String>> getAcademicProgramNames() async {
    final snapshot = await _scoped('programs').get();
    return snapshot.docs.map((doc) => (doc.data()['name'] as String?) ?? 'Unknown').toList();
  }

  Future<List<String>> getAcademicSessionNames() async {
    final snapshot = await _scoped('sessions').get();
    return snapshot.docs.map((doc) => (doc.data()['name'] as String?) ?? 'Unknown').toList();
  }

  // ---------------------------------------------------------------------------
  // Semesters and batches (each university sets its own)
  // ---------------------------------------------------------------------------

  /// Collections of simple named lists set up in Academic Management, and
  /// the student field that holds their value.
  static const academicLists = {'semesters': 'currentSemester', 'batches': 'batch'};

  /// Ready-made semester lists an admin can add in one click.
  static const semesterPresets = {
    'Semester 1–8': ['Semester 1', 'Semester 2', 'Semester 3', 'Semester 4', 'Semester 5', 'Semester 6', 'Semester 7', 'Semester 8'],
    'Trimester 1–12': [
      'Trimester 1', 'Trimester 2', 'Trimester 3', 'Trimester 4', 'Trimester 5', 'Trimester 6',
      'Trimester 7', 'Trimester 8', 'Trimester 9', 'Trimester 10', 'Trimester 11', 'Trimester 12',
    ],
    'Year 1–4': ['Year 1', 'Year 2', 'Year 3', 'Year 4'],
  };

  /// Semesters in their set order; batches newest first.
  Stream<List<(String id, String name)>> streamAcademicList(String collection) =>
      LiveQueryCache().share(_key(collection), () => _scoped(collection).snapshots()).map((s) {
        final docs = s.docs.toList();
        if (collection == 'semesters') {
          docs.sort((a, b) => ((a.data()['order'] as num?) ?? 0).compareTo((b.data()['order'] as num?) ?? 0));
        } else {
          docs.sort((a, b) => '${b.data()['name']}'.compareTo('${a.data()['name']}'));
        }
        return [for (final d in docs) (d.id, '${d.data()['name'] ?? ''}')];
      });

  Future<List<String>> getAcademicListNames(String collection) async => [
        for (final (_, name) in await streamAcademicList(collection).first) name,
      ];

  /// Adds [names] (skipping ones that already exist) at the end of the list.
  Future<int> addAcademicListItems(String collection, List<String> names) async {
    _require('academic', RbacAction.create);
    final existing = await _scoped(collection).get();
    final taken = {for (final d in existing.docs) '${d.data()['name']}'.toLowerCase()};
    var order = existing.docs.fold<int>(0, (m, d) => ((d.data()['order'] as num?)?.toInt() ?? 0) > m ? (d.data()['order'] as num).toInt() : m);
    final batch = _firestore.batch();
    var added = 0;
    for (final raw in names) {
      final name = raw.trim();
      if (name.isEmpty || !taken.add(name.toLowerCase())) continue;
      final ref = _firestore.collection(collection).doc();
      batch.set(ref, {
        'id': ref.id,
        'universityId': _universityId,
        'name': name,
        'order': ++order,
        'createdAt': FieldValue.serverTimestamp(),
      });
      added++;
    }
    if (added == 0) throw Exception(names.length == 1 ? '"${names.first.trim()}" already exists.' : 'All of these already exist.');
    await batch.commit();
    await _auditAcademic('Added ${collection == 'semesters' ? 'semester' : 'batch'}${added == 1 ? '' : 'es'}', names.where((n) => n.trim().isNotEmpty).join(', '));
    return added;
  }

  /// Renames an entry and the students that use it.
  Future<void> renameAcademicListItem(String collection, String docId, String newName) async {
    _require('academic', RbacAction.edit);
    final name = newName.trim();
    if (name.isEmpty) throw Exception('Enter a name.');
    final ref = await _ownedDoc(collection, docId);
    final oldName = await _nameOf(ref);
    final clash = await _scoped(collection).where('name', isEqualTo: name).limit(2).get();
    if (clash.docs.any((d) => d.id != docId)) throw Exception('"$name" already exists.');
    await ref.update({'name': name});
    if (oldName != name) await _renameStudentValues(academicLists[collection]!, oldName, name);
    await _auditAcademic('Renamed ${collection == 'semesters' ? 'semester' : 'batch'}', name, details: 'Was "$oldName"');
  }

  /// Moves a semester one place up or down.
  Future<void> moveSemester(String docId, int direction) async {
    _require('academic', RbacAction.edit);
    final list = await streamAcademicList('semesters').first;
    final i = list.indexWhere((e) => e.$1 == docId);
    final j = i + direction;
    if (i < 0 || j < 0 || j >= list.length) return;
    final batch = _firestore.batch();
    batch.update(_firestore.collection('semesters').doc(list[i].$1), {'order': j + 1});
    batch.update(_firestore.collection('semesters').doc(list[j].$1), {'order': i + 1});
    await batch.commit();
  }

  /// Refused while any student still has this value.
  Future<void> deleteAcademicListItem(String collection, String docId) async {
    _require('academic', RbacAction.delete);
    final ref = await _ownedDoc(collection, docId);
    final name = await _nameOf(ref);
    final used = await _scoped('students').where(academicLists[collection]!, isEqualTo: name).count().get();
    if ((used.count ?? 0) > 0) {
      throw Exception('${used.count} student(s) still have "$name". Rename it instead, or move those students first.');
    }
    await ref.delete();
    await _auditAcademic('Deleted ${collection == 'semesters' ? 'semester' : 'batch'}', name);
  }

  /// Updates [field] from [oldValue] to [newValue] on every student of the
  /// university (in batches under Firestore's 500-write limit).
  Future<void> _renameStudentValues(String field, String oldValue, String newValue) async {
    final snap = await _scoped('students').where(field, isEqualTo: oldValue).get();
    for (var i = 0; i < snap.docs.length; i += 400) {
      final batch = _firestore.batch();
      for (final d in snap.docs.skip(i).take(400)) {
        batch.update(d.reference, {field: newValue});
      }
      await batch.commit();
    }
  }

  // ---------------------------------------------------------------------------
  // Departments
  // ---------------------------------------------------------------------------

  Stream<QuerySnapshot> streamDepartments() {
    return LiveQueryCache().share(_key('departments'), () => _scoped('departments').snapshots());
  }

  Future<void> _auditAcademic(String action, String target, {String details = '', String? departmentId}) {
    return AuditService().log(
      module: AuditModule.academic,
      action: action,
      target: target,
      details: details,
      departmentId: departmentId,
    );
  }

  Future<String> _nameOf(DocumentReference<Map<String, dynamic>> ref) async =>
      ((await ref.get()).data()?['name'] as String?) ?? ref.id;

  Future<void> createDepartment(String id, String name) async {
    _require('academic', RbacAction.create);
    final code = id.trim();
    final ref = _firestore.collection('departments').doc(_tenantDocId(code));
    // The document ID comes from the code, so this query also finds the
    // document we would create. (Reading the not-yet-existing document
    // directly is refused by the security rules.)
    final codeTaken = await _scoped('departments').where('id', isEqualTo: code).limit(1).get();
    if (codeTaken.docs.isNotEmpty) {
      throw Exception('A department with the code "$code" already exists.');
    }
    try {
      await ref.set({
        'id': code,
        'universityId': _universityId,
        'name': name.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to create department: $e');
    }
    await _auditAcademic('Created department', '${name.trim()} ($code)', departmentId: ref.id);
  }

  Future<void> updateDepartment(String docId, String newId, String newName) async {
    _require('academic', RbacAction.edit);
    final ref = await _ownedDoc('departments', docId);
    final code = newId.trim();
    final name = newName.trim();
    final codeTaken = await _scoped('departments').where('id', isEqualTo: code).limit(2).get();
    if (codeTaken.docs.any((d) => d.id != docId)) {
      throw Exception('A department with the code "$code" already exists.');
    }
    final oldName = (await ref.get()).data()?['name'];

    // The document ID never changes, so links from users and students stay
    // valid; only the display name copied onto them needs updating.
    await ref.update({'id': code, 'name': name});
    if (oldName != name) {
      await _updateDepartmentHolders('users', docId, {'department': name});
      await _updateDepartmentHolders('students', docId, {'department': name});
    }
    await _auditAcademic(
      'Updated department',
      '$name ($code)',
      details: oldName != name ? 'Renamed from "$oldName"' : '',
      departmentId: docId,
    );
  }

  /// Refused while any user or student still belongs to the department.
  Future<void> deleteDepartment(String docId) async {
    _require('academic', RbacAction.delete);
    final ref = await _ownedDoc('departments', docId);
    for (final collection in ['users', 'students']) {
      final linked = await _scoped(collection).where('departmentId', isEqualTo: docId).limit(1).get();
      if (linked.docs.isNotEmpty) {
        throw Exception('This department still has ${collection == 'users' ? 'staff' : 'students'} assigned. Move them to another department first.');
      }
    }
    final name = await _nameOf(ref);
    await ref.delete();
    await _auditAcademic('Deleted department', name, departmentId: docId);
  }

  // ---------------------------------------------------------------------------
  // Academic programs
  // ---------------------------------------------------------------------------

  Stream<QuerySnapshot> streamAcademicPrograms() {
    return LiveQueryCache().share(_key('programs'), () => _scoped('programs').snapshots());
  }

  Future<void> createAcademicProgram(String name) async {
    _require('academic', RbacAction.create);
    try {
      final docRef = _firestore.collection('programs').doc();
      await docRef.set({
        'id': docRef.id,
        'universityId': _universityId,
        'name': name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to create program: $e');
    }
    await _auditAcademic('Created program', name);
  }

  Future<void> updateAcademicProgram(String docId, String newName) async {
    _require('academic', RbacAction.edit);
    final ref = await _ownedDoc('programs', docId);
    final oldName = await _nameOf(ref);
    await ref.update({'name': newName});
    // Students store the program's name: keep them in step.
    if (oldName != newName) await _renameStudentValues('program', oldName, newName);
    await _auditAcademic('Updated program', newName, details: oldName != newName ? 'Renamed from "$oldName"' : '');
  }

  Future<void> deleteAcademicProgram(String docId) async {
    _require('academic', RbacAction.delete);
    final ref = await _ownedDoc('programs', docId);
    final name = await _nameOf(ref);
    await ref.delete();
    await _auditAcademic('Deleted program', name);
  }

  // ---------------------------------------------------------------------------
  // Courses
  // ---------------------------------------------------------------------------

  Stream<QuerySnapshot> streamCourses() {
    return _scoped('courses').snapshots();
  }

  // Courses are created and edited by department coordinators through
  // AssessmentService (with their type and mark distribution).

  // ---------------------------------------------------------------------------
  // Academic sessions
  // ---------------------------------------------------------------------------

  Stream<QuerySnapshot> streamAcademicSessions() {
    return LiveQueryCache().share(_key('sessions'), () => _scoped('sessions').snapshots());
  }

  Future<void> createAcademicSession(String name) async {
    _require('academic', RbacAction.create);
    try {
      final docRef = _firestore.collection('sessions').doc();
      await docRef.set({
        'id': docRef.id,
        'universityId': _universityId,
        'name': name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to create session: $e');
    }
    await _auditAcademic('Created session', name);
  }

  Future<void> updateAcademicSession(String docId, String newName) async {
    _require('academic', RbacAction.edit);
    final ref = await _ownedDoc('sessions', docId);
    final oldName = await _nameOf(ref);
    await ref.update({'name': newName});
    await _auditAcademic('Updated session', newName, details: oldName != newName ? 'Renamed from "$oldName"' : '');
  }

  Future<void> deleteAcademicSession(String docId) async {
    _require('academic', RbacAction.delete);
    final ref = await _ownedDoc('sessions', docId);
    final name = await _nameOf(ref);
    await ref.delete();
    await _auditAcademic('Deleted session', name);
  }

  // ---------------------------------------------------------------------------
  // Roles & notifications
  // ---------------------------------------------------------------------------

  Stream<QuerySnapshot> streamCustomRoles() {
    return LiveQueryCache().share(_key('roles'), () => _scoped('roles').snapshots());
  }
}

/// A student query result without archived students (or, with
/// [archivedOnly], with nothing but them), so every list hides archived
/// records without each page filtering them itself.
class _ActiveStudents implements QuerySnapshot<Map<String, dynamic>> {
  final QuerySnapshot<Map<String, dynamic>> _source;
  final bool archivedOnly;
  _ActiveStudents(this._source, {this.archivedOnly = false});

  bool _keep(DocumentSnapshot<Map<String, dynamic>> d) => (d.data()?['archived'] == true) == archivedOnly;

  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => _source.docs.where(_keep).toList();

  @override
  List<DocumentChange<Map<String, dynamic>>> get docChanges => _source.docChanges.where((c) => _keep(c.doc)).toList();

  @override
  SnapshotMetadata get metadata => _source.metadata;

  @override
  int get size => docs.length;
}
