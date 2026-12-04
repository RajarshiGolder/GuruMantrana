import 'package:cloud_firestore/cloud_firestore.dart';

/// Where a role sits in the hierarchy. A user can only create accounts for
/// tiers below their own (see [RbacService.assignableTiersFor]).
enum RoleTier {
  platform, // Master Admin
  universityOwner, // University Admin (one per university)
  admin, // Admin Panel Members
  staff, // Coordinators, teachers and custom positions
  student,
}

/// Which dashboard home page a role lands on.
enum RoleHome { master, universityAdmin, adminPanel, coordinator, mentor, student, staff, oversight }

/// The four standard actions on a module: Read, Write (create), Edit, Delete.
class RbacAction {
  static const view = 'view';
  static const create = 'create';
  static const edit = 'edit';
  static const delete = 'delete';
  static const all = [view, create, edit, delete];
}

/// A module that custom positions can be given access to.
class RbacModule {
  final String key;
  final String label;
  final List<String> actions;

  const RbacModule(this.key, this.label, [this.actions = RbacAction.all]);
}

class RbacRole {
  final String id;
  final String name;
  final String description;
  final bool isSystem;
  final bool isActive;
  final List<String> permissions;
  final String defaultDataScope;
  final RoleTier tier;
  final RoleHome home;

  const RbacRole({
    required this.id,
    required this.name,
    required this.description,
    required this.isSystem,
    this.isActive = true,
    required this.permissions,
    required this.defaultDataScope,
    this.tier = RoleTier.staff,
    this.home = RoleHome.staff,
  });

  /// Custom positions saved by Admin Panel Members. Always staff tier.
  factory RbacRole.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return RbacRole(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Unnamed Position',
      description: (data['description'] as String?) ?? '',
      isSystem: false,
      isActive: (data['isActive'] as bool?) ?? true,
      permissions: List<String>.from(data['permissions'] ?? const []),
      defaultDataScope: (data['defaultDataScope'] as String?) ?? 'Department',
      tier: RoleTier.staff,
      home: RoleHome.staff,
    );
  }
}

/// One recorded administrative action.
class AuditLogEntry {
  final String id;
  final String actor;
  final String actorRole;
  final String action;
  final String target;
  final DateTime timestamp;
  final String details;

  /// The module the action belongs to (see [AuditModule]); used to decide
  /// who may read the entry.
  final String module;

  /// Set when the action concerns one department.
  final String? departmentId;

  const AuditLogEntry({
    required this.id,
    required this.actor,
    required this.actorRole,
    required this.action,
    required this.target,
    required this.timestamp,
    required this.details,
    required this.module,
    this.departmentId,
  });

  factory AuditLogEntry.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return AuditLogEntry(
      id: doc.id,
      actor: (data['actorName'] as String?) ?? 'Unknown',
      actorRole: (data['actorRole'] as String?) ?? '',
      action: (data['action'] as String?) ?? '',
      target: (data['target'] as String?) ?? '',
      timestamp: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      details: (data['details'] as String?) ?? '',
      module: (data['module'] as String?) ?? '',
      departmentId: data['departmentId'] as String?,
    );
  }
}

/// Module keys used on audit entries. They match permission module names, so
/// "can view module X" decides who sees entries about X.
class AuditModule {
  static const universities = 'universities';
  static const adminPanel = 'admin_panel';
  static const users = 'users';
  static const roles = 'roles';
  static const academic = 'academic';
  static const students = 'students';
  static const assignments = 'assignments';
  static const mentoring = 'mentoring';
  static const sections = 'sections';
  static const maintenance = 'maintenance';
  static const reports = 'reports';

  static const labels = {
    universities: 'Universities',
    adminPanel: 'Admin Panel',
    users: 'Users & Staff',
    roles: 'Positions & Roles',
    academic: 'Academic',
    students: 'Students',
    assignments: 'Mentor Assignments',
    mentoring: 'Counselling & Meetings',
    sections: 'Course Sections',
    maintenance: 'Maintenance Requests',
    reports: 'Reports',
  };
}
