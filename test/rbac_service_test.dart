import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/auth/rbac_models.dart';
import 'package:mantrana/core/auth/rbac_service.dart';

void main() {
  final rbac = RbacService();

  tearDown(rbac.clear);

  group('resolveUserRole', () {
    test('uses roleId for system roles', () async {
      final role = await rbac.resolveUserRole({'roleId': RbacService.mentorId}, 'uni-1');
      expect(role.name, 'Teacher');
    });

    test('legacy "Employee" record resolves to its picked position', () async {
      final role = await rbac.resolveUserRole({'role': 'Employee', 'rbacRole': 'Mentor'}, 'uni-1');
      expect(role.id, RbacService.mentorId);
    });

    test('legacy Admin Panel Member resolves to General Administrator', () async {
      final role = await rbac.resolveUserRole({'role': 'Admin Panel Member'}, 'uni-1');
      expect(role.id, RbacService.generalAdminId);
    });

    test('unknown role is refused instead of becoming University Admin', () async {
      expect(
        () => rbac.resolveUserRole({'role': 'Employee'}, 'uni-1'),
        throwsA(isA<RoleResolutionException>()),
      );
    });
  });

  group('hasPermission', () {
    test('manage is granted by any write action', () {
      rbac.useRole(RbacService.systemRoleById(RbacService.coordinatorId)!);
      expect(rbac.hasPermission('students.manage'), isTrue);
      expect(rbac.hasPermission('users.manage'), isFalse);
    });

    test('special actions do not unlock the full module', () {
      rbac.useRole(RbacService.systemRoleById(RbacService.mentorId)!);
      expect(rbac.hasPermission('students.view_assigned'), isTrue);
      expect(rbac.can('students', RbacAction.view), isFalse);
    });

    test('no role means no permissions', () {
      expect(rbac.hasPermission('dashboard.view'), isFalse);
    });
  });

  group('custom positions', () {
    test('admin-level permissions are stripped', () {
      final cleaned = RbacService.sanitizeCustomPermissions([
        'students.view',
        'roles.create',
        'admin_panel.create',
        'universities.delete',
        'audit.view',
      ]);
      expect(cleaned, containsAll(['students.view', 'dashboard.view']));
      expect(cleaned.any((p) => p.startsWith('roles.')), isFalse);
      expect(cleaned.any((p) => p.startsWith('admin_panel.')), isFalse);
      expect(cleaned.any((p) => p.startsWith('universities.')), isFalse);
      expect(cleaned.contains('audit.view'), isFalse);
    });
  });

  group('who can create whom', () {
    test('University Admin creates admins only', () {
      expect(RbacService.assignableTiersFor(RoleTier.universityOwner), {RoleTier.admin});
    });

    test('admins create staff only, never admins or University Admins', () {
      final tiers = RbacService.assignableTiersFor(RoleTier.admin);
      expect(tiers, {RoleTier.staff});
    });

    test('there is no system role an admin can assign that is admin tier', () {
      final staffRoles = RbacService.systemRolesOfTier(RoleTier.staff);
      expect(staffRoles.map((r) => r.name), containsAll(['Department Coordinator', 'Teacher']));
      expect(staffRoles.any((r) => r.tier != RoleTier.staff), isFalse);
    });
  });
}
