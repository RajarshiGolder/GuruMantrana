import 'package:cloud_firestore/cloud_firestore.dart';
import 'rbac_models.dart';

/// Thrown when a user's stored role can't be turned into a valid role.
class RoleResolutionException implements Exception {
  final String message;
  const RoleResolutionException(this.message);
  @override
  String toString() => message;
}

/// Holds the signed-in user's role and answers permission checks.
///
/// Permissions are strings of the form `module.action`, where action is one
/// of view / create / edit / delete (Read, Write, Edit, Delete), plus a few
/// special actions such as `students.view_assigned`.
class RbacService {
  static final RbacService _instance = RbacService._internal();
  factory RbacService() => _instance;
  RbacService._internal();

  // ---------------------------------------------------------------------------
  // System roles (defined in code, the same for every university)
  // ---------------------------------------------------------------------------

  static const masterAdminId = 'ROLE_MASTER_ADMIN';
  static const universityAdminId = 'ROLE_UNIV_ADMIN';
  static const generalAdminId = 'ROLE_ADMIN_MEMBER';
  static const coordinatorId = 'ROLE_COORD';
  static const mentorId = 'ROLE_MENTOR';
  static const studentId = 'ROLE_STUDENT';
  static const proctorId = 'ROLE_PROCTOR';
  static const deptHeadId = 'ROLE_DEPT_HEAD';

  static List<String> _crud(String module) =>
      RbacAction.all.map((a) => '$module.$a').toList();

  /// View-only access shared by the Proctor (whole university) and the
  /// Department Head (own department).
  static const List<String> _oversightPermissions = [
    'dashboard.view', 'students.view', 'mentors.view', 'sections.view', 'assessments.view',
    'counselling.view', 'activities.view', 'reports.view', 'reports.export',
    'notifications.view', 'maintenance.create', 'riskzones.manage',
  ];

  static final List<RbacRole> systemRoles = [
    RbacRole(
      id: masterAdminId,
      name: 'Master Admin',
      description: 'Guru Mantrana platform ownership and global administration',
      isSystem: true,
      tier: RoleTier.platform,
      home: RoleHome.master,
      permissions: [
        'dashboard.view', ..._crud('universities'), 'platform_audit.view', 'maintenance.view',
      ],
      defaultDataScope: 'Platform',
    ),
    RbacRole(
      id: universityAdminId,
      name: 'University Admin',
      description: 'Links the university to Guru Mantrana and appoints Admin Panel Members',
      isSystem: true,
      tier: RoleTier.universityOwner,
      home: RoleHome.universityAdmin,
      permissions: [
        'dashboard.view', ..._crud('admin_panel'), 'audit.view', 'maintenance.view', 'maintenance.create', 'maintenance.edit',
      ],
      defaultDataScope: 'University',
    ),
    // --- Admin Panel Member positions (created only by the University Admin)
    RbacRole(
      id: generalAdminId,
      name: 'General Administrator',
      description: 'Full university operations: users, positions, academic structure and students',
      isSystem: true,
      tier: RoleTier.admin,
      home: RoleHome.adminPanel,
      permissions: [
        'dashboard.view', ..._crud('users'), ..._crud('roles'), ..._crud('academic'),
        ..._crud('students'), 'reports.view', 'reports.export', 'maintenance.view', 'maintenance.create', 'maintenance.edit', 'notifications.view', 'audit.view',
      ],
      defaultDataScope: 'University',
    ),
    RbacRole(
      id: 'ROLE_ACADEMIC_ADMIN',
      name: 'Academic Administrator',
      description: 'Manages departments, programs, sessions and semesters',
      isSystem: true,
      tier: RoleTier.admin,
      home: RoleHome.adminPanel,
      permissions: ['dashboard.view', ..._crud('academic'), 'maintenance.create', 'audit.view'],
      defaultDataScope: 'University',
    ),
    RbacRole(
      id: 'ROLE_HR_ADMIN',
      name: 'HR Administrator',
      description: 'Manages employee accounts and positions',
      isSystem: true,
      tier: RoleTier.admin,
      home: RoleHome.adminPanel,
      permissions: ['dashboard.view', ..._crud('users'), ..._crud('roles'), 'maintenance.create', 'audit.view'],
      defaultDataScope: 'University',
    ),
    RbacRole(
      id: 'ROLE_STUDENT_ADMIN',
      name: 'Student Administrator',
      description: 'Manages student records and academic profiles',
      isSystem: true,
      tier: RoleTier.admin,
      home: RoleHome.adminPanel,
      permissions: ['dashboard.view', ..._crud('students'), 'reports.view', 'reports.export', 'maintenance.create', 'audit.view'],
      defaultDataScope: 'University',
    ),
    RbacRole(
      id: 'ROLE_REPORT_ADMIN',
      name: 'Report Administrator',
      description: 'Views and exports university reports',
      isSystem: true,
      tier: RoleTier.admin,
      home: RoleHome.adminPanel,
      permissions: ['dashboard.view', 'reports.view', 'reports.export', 'maintenance.create', 'audit.view'],
      defaultDataScope: 'University',
    ),
    // --- Staff roles (created by Admin Panel Members)
    RbacRole(
      id: coordinatorId,
      name: 'Department Coordinator',
      description: 'Manages students, teachers and mentoring in one department',
      isSystem: true,
      tier: RoleTier.staff,
      home: RoleHome.coordinator,
      permissions: [
        'dashboard.view', ..._crud('mentors'), ..._crud('students'), ..._crud('assignments'), ..._crud('sections'), ..._crud('assessments'),
        'activities.view', 'reports.view', 'reports.export', 'maintenance.create', 'notifications.view', 'riskzones.manage',
      ],
      defaultDataScope: 'Department',
    ),
    RbacRole(
      id: mentorId,
      name: 'Teacher',
      description: 'Teaches courses and mentors assigned students throughout their studies',
      isSystem: true,
      tier: RoleTier.staff,
      home: RoleHome.mentor,
      permissions: [
        'dashboard.view', 'students.view_assigned', 'meetings.manage',
        'counselling.manage', 'activities.view', 'maintenance.create', 'notifications.view',
      ],
      defaultDataScope: 'Assigned Students',
    ),
    // --- Oversight roles (created by Admin Panel Members): see everything in
    // their scope, change nothing outside their own duties.
    RbacRole(
      id: proctorId,
      name: 'Proctor',
      description: 'University-wide oversight of every department: students, mentoring, results and counselling',
      isSystem: true,
      tier: RoleTier.staff,
      home: RoleHome.oversight,
      permissions: _oversightPermissions,
      defaultDataScope: 'University',
    ),
    RbacRole(
      id: deptHeadId,
      name: 'Department Head',
      description: 'Overview of everything in their own department: students, teachers, mentoring and results',
      isSystem: true,
      tier: RoleTier.staff,
      home: RoleHome.oversight,
      permissions: _oversightPermissions,
      defaultDataScope: 'Department',
    ),
    RbacRole(
      id: studentId,
      name: 'Student',
      description: 'Views own performance and requests counselling',
      isSystem: true,
      tier: RoleTier.student,
      home: RoleHome.student,
      permissions: ['dashboard.view'],
      defaultDataScope: 'Self',
    ),
  ];

  /// Older records stored these names before roles had IDs.
  static const Map<String, String> _legacyNames = {
    'Admin Panel Member': generalAdminId,
    'General Administrator (Admin Panel)': generalAdminId,
    'Student Portal': studentId,
    'Mentor': mentorId, // the Teacher role was called Mentor before
  };

  /// Modules custom positions may be given. Admin-only areas (positions,
  /// admin panel, universities, audit) are deliberately left out, so an Admin
  /// Panel Member can never create an admin-level role.
  static const List<RbacModule> customRoleModules = [
    RbacModule('users', 'Users & Employees'),
    RbacModule('students', 'Students'),
    RbacModule('academic', 'Departments, Programs & Courses'),
    RbacModule('assessments', 'Courses, Assessment Types & Mark Distribution'),
    RbacModule('mentors', 'Mentors'),
    RbacModule('assignments', 'Mentor Assignments'),
    RbacModule('sections', 'Course Sections'),
    RbacModule('reports', 'Reports', [RbacAction.view]),
    RbacModule('maintenance', 'Maintenance Requests', [RbacAction.view, RbacAction.create]),
  ];

  static final Set<String> _allowedCustomPermissions = {
    'dashboard.view',
    for (final m in customRoleModules)
      for (final a in m.actions) '${m.key}.$a',
  };

  /// Removes anything a custom position is not allowed to hold.
  static List<String> sanitizeCustomPermissions(Iterable<String> permissions) {
    final cleaned = permissions.where(_allowedCustomPermissions.contains).toSet();
    cleaned.add('dashboard.view');
    return cleaned.toList()..sort();
  }

  /// Reads a custom position, keeping only the permissions it may hold.
  static RbacRole customRoleFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final raw = RbacRole.fromFirestore(doc);
    return RbacRole(
      id: raw.id,
      name: raw.name,
      description: raw.description,
      isSystem: false,
      isActive: raw.isActive,
      permissions: sanitizeCustomPermissions(raw.permissions),
      defaultDataScope: raw.defaultDataScope,
    );
  }

  static RbacRole? systemRoleById(String? id) {
    if (id == null) return null;
    for (final r in systemRoles) {
      if (r.id == id) return r;
    }
    return null;
  }

  static RbacRole? systemRoleByName(String? name) {
    if (name == null) return null;
    final legacyId = _legacyNames[name];
    if (legacyId != null) return systemRoleById(legacyId);
    for (final r in systemRoles) {
      if (r.name == name) return r;
    }
    return null;
  }

  /// System roles of one tier, for role pickers.
  static List<RbacRole> systemRolesOfTier(RoleTier tier) =>
      systemRoles.where((r) => r.tier == tier).toList();

  /// Which tiers a user of [tier] may create accounts for.
  /// Master Admin → University Admin (only through university registration),
  /// University Admin → admins, admins and staff with users.create → staff.
  static Set<RoleTier> assignableTiersFor(RoleTier tier) {
    switch (tier) {
      case RoleTier.platform:
        return {RoleTier.universityOwner};
      case RoleTier.universityOwner:
        return {RoleTier.admin};
      case RoleTier.admin:
      case RoleTier.staff:
        return {RoleTier.staff};
      case RoleTier.student:
        return {};
    }
  }

  // ---------------------------------------------------------------------------
  // Current user's role
  // ---------------------------------------------------------------------------

  RbacRole? _current;

  bool get hasRole => _current != null;

  RbacRole get currentRole {
    final role = _current;
    if (role == null) throw StateError('No role loaded for the current session.');
    return role;
  }

  void useRole(RbacRole role) => _current = role;

  void clear() => _current = null;

  /// Works out a user's role from their user record.
  ///
  /// New records store `roleId` (a system role ID or a custom position's
  /// document ID). Older records only have the role name in `role`/`rbacRole`.
  /// Anything that doesn't resolve is refused — never silently upgraded.
  Future<RbacRole> resolveUserRole(Map<String, dynamic> userData, String? universityId) async {
    final roleId = userData['roleId'] as String?;

    if (roleId != null && roleId.isNotEmpty) {
      final system = systemRoleById(roleId);
      if (system != null) return system;

      // Custom position: must exist and belong to the user's university.
      final doc = await FirebaseFirestore.instance.collection('roles').doc(roleId).get();
      if (!doc.exists || doc.data()?['universityId'] != universityId) {
        throw const RoleResolutionException('Your assigned position no longer exists. Contact your administrator.');
      }
      final custom = customRoleFromDoc(doc);
      if (!custom.isActive) {
        throw const RoleResolutionException('Your assigned position has been disabled. Contact your administrator.');
      }
      return custom;
    }

    // Legacy records: prefer the specific position, then the broad role.
    final legacy = systemRoleByName(userData['rbacRole'] as String?) ??
        systemRoleByName(userData['role'] as String?);
    if (legacy != null) return legacy;

    throw const RoleResolutionException('Your account has no valid role. Contact your administrator.');
  }

  // ---------------------------------------------------------------------------
  // Permission checks
  // ---------------------------------------------------------------------------

  /// `x.manage` means any of create/edit/delete on module x, and `x.view`
  /// is also granted by any write action on x.
  bool hasPermission(String permission) {
    final role = _current;
    if (role == null) return false;
    final perms = role.permissions;
    if (perms.contains(permission)) return true;

    final dot = permission.lastIndexOf('.');
    if (dot < 0) return false;
    final module = permission.substring(0, dot);
    final action = permission.substring(dot + 1);

    if (action == 'manage') {
      return perms.contains('$module.create') ||
          perms.contains('$module.edit') ||
          perms.contains('$module.delete');
    }
    if (action == RbacAction.view) {
      // Only the standard write actions imply view; special actions such as
      // `students.view_assigned` must not unlock the full module.
      return perms.contains('$module.create') ||
          perms.contains('$module.edit') ||
          perms.contains('$module.delete');
    }
    return false;
  }

  bool can(String module, String action) => hasPermission('$module.$action');
}
