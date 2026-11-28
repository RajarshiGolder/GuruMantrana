import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../session/app_session.dart';

/// Records important administrative actions in Firestore and reads them back
/// for the Audit Logs page.
///
/// Entries live in `auditLogs/{scope}/entries`, where scope is a university ID
/// or [AppSession.platformScopeId] for Master Admin actions. Keeping each
/// university in its own sub-collection keeps tenants apart and lets the page
/// sort by time without a composite index.
class AuditService {
  static final AuditService _instance = AuditService._internal();
  factory AuditService() => _instance;
  AuditService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// How many of the newest entries the page loads.
  static const pageSize = 300;

  CollectionReference<Map<String, dynamic>> entries(String scopeId) =>
      _firestore.collection('auditLogs').doc(scopeId).collection('entries');

  String get _currentScope => AppSession().isPlatformLevel
      ? AppSession.platformScopeId
      : (AppSession().universityId ?? AppSession.platformScopeId);

  /// Records an action. Failures are logged but never block the action that
  /// was already completed.
  Future<void> log({
    required String module,
    required String action,
    required String target,
    String details = '',
    String? departmentId,
    String? scopeId,
  }) async {
    try {
      final rbac = RbacService();
      await entries(scopeId ?? _currentScope).add({
        'module': module,
        'action': action,
        'target': target,
        'details': details,
        'departmentId': departmentId,
        'actorId': AppSession().userId,
        'actorName': AppSession().fullName,
        'actorRole': rbac.hasRole ? rbac.currentRole.name : '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Audit log write failed: $e');
    }
  }

  /// Entries the signed-in user may see, newest first:
  /// - Master Admin: platform actions.
  /// - University Admin: everything in their university.
  /// - Other admins: only modules they can view, and only their department
  ///   when their role is department-scoped.
  Stream<List<AuditLogEntry>> streamVisible() {
    final rbac = RbacService();
    if (!rbac.hasRole) return Stream.value(const []);
    final myDept = AppSession().departmentId;

    return entries(_currentScope)
        .orderBy('createdAt', descending: true)
        .limit(pageSize)
        .snapshots()
        .map((snap) => snap.docs
            .map(AuditLogEntry.fromFirestore)
            .where((e) => canSee(e, rbac, myDept))
            .toList());
  }

  /// Whether the signed-in role (held by [rbac]) may see [entry]. Entries are
  /// already limited to the viewer's university (or the platform) by where
  /// they are stored.
  static bool canSee(AuditLogEntry entry, RbacService rbac, String? myDepartmentId) {
    final role = rbac.currentRole;
    if (role.tier == RoleTier.platform || role.tier == RoleTier.universityOwner) return true;
    if (!rbac.can('audit', RbacAction.view)) return false;
    if (!rbac.can(entry.module, RbacAction.view)) return false;
    if (role.defaultDataScope == 'Department' && entry.departmentId != myDepartmentId) return false;
    return true;
  }

  /// Deletes every audit entry of a university (used when it is removed).
  Future<void> deleteScope(String scopeId) async {
    const maxBatchSize = 450;
    while (true) {
      final snap = await entries(scopeId).limit(maxBatchSize).get();
      if (snap.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
