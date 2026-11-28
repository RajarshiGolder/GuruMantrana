import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/auth_service.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../models/department_option.dart';
import 'audit_service.dart';
import 'notification_service.dart';
import 'guardian_card_service.dart';
import '../session/app_session.dart';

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

    // Every student gets a login: email is the username and the contact
    // number is the first password.
    final email = (data['email'] as String? ?? '').trim();
    final phone = (data['contactNumber'] as String? ?? '').trim();
    final studentCode = (data['studentId'] as String? ?? '').trim();
    if (studentCode.isEmpty) throw Exception('Student ID is required.');
    if (email.isEmpty) throw Exception('An email address is required; it is the student\'s login.');
    if (phone.isEmpty) throw Exception('A contact number is required; it is the student\'s first password.');

    final idTaken = await _scoped('students').where('studentId', isEqualTo: studentCode).limit(1).get();
    if (idTaken.docs.isNotEmpty) {
      throw Exception('A student with the ID "$studentCode" already exists.');
    }
    final emailTaken = await _scoped('users').where('email', isEqualTo: email).limit(1).get();
    if (emailTaken.docs.isNotEmpty) {
      throw Exception('An account with the email "$email" already exists.');
    }
    if (AuthService.passwordProblem(phone) != null) {
      throw Exception('The contact number must be at least ${AuthService.minPasswordLength} characters; it is the student\'s first password.');
    }
    // The student's Firebase login; no password is stored in the database.
    final authUid = await AuthService().createLogin(email: email, password: phone);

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
        'accountUserId': accountRef.id,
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
        'activationMethod': 'Default password (contact number)',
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

  Stream<QuerySnapshot> streamAdminPanelMembers() {
    return _scoped('users')
        .where('roleTier', isEqualTo: RoleTier.admin.name)
        .snapshots();
  }

  /// Staff accounts (coordinators, mentors, custom positions). Limited to
  /// the user's department for department-scoped roles.
  Stream<QuerySnapshot> streamEmployees() {
    return _inScope('users')
        .where('roleTier', isEqualTo: RoleTier.staff.name)
        .snapshots();
  }

  /// Teachers (Mentor role), limited to the user's department when scoped.
  Stream<QuerySnapshot> streamMentors() {
    return _inScope('users')
        .where('roleId', isEqualTo: RbacService.mentorId)
        .snapshots();
  }

  /// Students mentored by the signed-in teacher (their "Assigned Students"
  /// scope). A session without a user ID (demo logins) matches nobody.
  Stream<QuerySnapshot> streamMyMentees() {
    final me = AppSession().userId;
    return _scoped('students')
        .where('assignedMentorId', isEqualTo: (me == null || me.isEmpty) ? '__no_user__' : me)
        .snapshots();
  }

  /// Students, limited to the user's department when scoped.
  Stream<QuerySnapshot> streamStudents() {
    return _inScope('students').snapshots();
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
  Stream<QuerySnapshot> streamAssignmentHistory() {
    return _inScope('mentorAssignments').snapshots();
  }

  Stream<QuerySnapshot> streamPendingUserActivations() {
    return _inScope('users')
        .where('accountStatus', isEqualTo: 'Pending Activation')
        .snapshots();
  }

  // ---------------------------------------------------------------------------
  // Users
  // ---------------------------------------------------------------------------

  Future<void> createUser(Map<String, dynamic> data) async {
    final role = await _assignableRole(data['roleId'] as String?);
    _checkDepartmentScope(data['departmentId'] as String?);
    final dept = await _departmentFields(data['departmentId'] as String?, required: role.tier == RoleTier.staff);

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
    final dept = await _departmentFields(data['departmentId'] as String?, required: role.tier == RoleTier.staff);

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
  // Departments
  // ---------------------------------------------------------------------------

  Stream<QuerySnapshot> streamDepartments() {
    return _scoped('departments').snapshots();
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
    final codeTaken = await _scoped('departments').where('id', isEqualTo: code).limit(1).get();
    if ((await ref.get()).exists || codeTaken.docs.isNotEmpty) {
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
    return _scoped('programs').snapshots();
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
    return _scoped('sessions').snapshots();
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
    return _scoped('roles').snapshots();
  }
}
