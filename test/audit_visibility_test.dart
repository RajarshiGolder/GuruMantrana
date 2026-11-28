import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/auth/rbac_models.dart';
import 'package:mantrana/core/auth/rbac_service.dart';
import 'package:mantrana/core/services/audit_service.dart';

AuditLogEntry entry(String module, {String? dept}) => AuditLogEntry(
      id: 'x',
      actor: 'someone',
      actorRole: '',
      action: 'did something',
      target: 'record',
      timestamp: DateTime(2026),
      details: '',
      module: module,
      departmentId: dept,
    );

void main() {
  final rbac = RbacService();
  tearDown(rbac.clear);

  void signInAs(String roleId) => rbac.useRole(RbacService.systemRoleById(roleId)!);

  test('University Admin sees every module, including admin appointments', () {
    signInAs(RbacService.universityAdminId);
    for (final m in AuditModule.labels.keys) {
      expect(AuditService.canSee(entry(m), rbac, null), isTrue, reason: m);
    }
  });

  test('Academic Administrator sees academic entries only', () {
    signInAs('ROLE_ACADEMIC_ADMIN');
    expect(AuditService.canSee(entry(AuditModule.academic), rbac, null), isTrue);
    expect(AuditService.canSee(entry(AuditModule.users), rbac, null), isFalse);
    expect(AuditService.canSee(entry(AuditModule.students), rbac, null), isFalse);
    expect(AuditService.canSee(entry(AuditModule.adminPanel), rbac, null), isFalse);
  });

  test('General Administrator never sees admin appointments', () {
    signInAs(RbacService.generalAdminId);
    expect(AuditService.canSee(entry(AuditModule.users), rbac, null), isTrue);
    expect(AuditService.canSee(entry(AuditModule.roles), rbac, null), isTrue);
    expect(AuditService.canSee(entry(AuditModule.adminPanel), rbac, null), isFalse);
  });

  test('roles without audit access see nothing', () {
    signInAs(RbacService.mentorId);
    expect(AuditService.canSee(entry(AuditModule.students), rbac, null), isFalse);
    signInAs(RbacService.coordinatorId);
    expect(AuditService.canSee(entry(AuditModule.students, dept: 'd1'), rbac, 'd1'), isFalse);
  });
}
