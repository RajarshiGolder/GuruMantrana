import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../session/app_session.dart';
import 'auth_service.dart';
import 'rbac_models.dart';
import 'rbac_service.dart';

/// Turns a signed-in account into the app session (role, university,
/// department), both at login and when the page is reloaded.
class SessionService {
  static final SessionService _instance = SessionService._internal();
  factory SessionService() => _instance;
  SessionService._internal();

  static const demoEmailDomain = 'demo.mantrana.app';

  /// Built-in demo logins: short ID → system role. Their passwords are part
  /// of the app, so anyone can use them: they only reach the demo
  /// university. There is deliberately no demo Master Admin (it would open
  /// every university's data); use a real Master Admin account instead.
  static const demoRoles = {
    'uadmin': RbacService.universityAdminId,
    'adminp': RbacService.generalAdminId,
    'dept': RbacService.coordinatorId,
    'mentor': RbacService.mentorId,
    'student': RbacService.studentId,
  };

  static String demoEmail(String demoId) => '$demoId@$demoEmailDomain';
  static String demoPassword(String demoId) => 'mantrana-demo-$demoId';

  /// Starts a demo session for [demoId] (e.g. "uadmin").
  void startDemo(String demoId) {
    final role = RbacService.systemRoleById(demoRoles[demoId]!)!;
    AppSession().start(
      role: role.name,
      fullName: 'Demo ${role.name}',
      // Demo accounts (other than Master Admin) share one demo university.
      universityId: role.tier == RoleTier.platform ? null : AppSession.demoUniversityId,
    );
    RbacService().useRole(role);
  }

  /// Starts a session for a user record. Returns an error message instead
  /// when the account or its university may not sign in.
  Future<String?> startForUser(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data() ?? const <String, dynamic>{};
    final tenantId = data['universityId'] as String?;
    if (data['accountStatus'] == 'Revoked' || data['roleTier'] == 'revoked') {
      return 'Your access has been revoked. Contact your administrator.';
    }
    // Started now and used below. Anyone may read one university, so it
    // does not have to wait for the role.
    final university = tenantId == null || tenantId.isEmpty ? null : _readUniversity(tenantId);
    final RbacRole role;
    try {
      role = await RbacService().resolveUserRole(data, tenantId);
    } on RoleResolutionException catch (e) {
      return e.message;
    }
    if (data['accountStatus'] == 'Suspended') {
      return 'Your account is suspended. Contact your administrator.';
    }
    if (role.tier != RoleTier.platform) {
      final problem = await _universityProblem(university);
      if (problem != null) return problem;
    }
    AppSession().start(
      role: role.name,
      userId: doc.id,
      universityId: tenantId,
      fullName: data['fullName'] as String?,
      departmentId: data['departmentId'] as String?,
      departmentName: data['department'] as String?,
      studentDocId: data['studentDocId'] as String?,
    );
    RbacService().useRole(role);
    return null;
  }

  /// After a page reload: rebuilds the session from the Firebase login the
  /// browser remembered. Returns true when the user is signed in again.
  Future<bool> restore() async {
    if (AppSession().isSignedIn && RbacService().hasRole) return true;
    final User? user;
    try {
      user = await FirebaseAuth.instance.authStateChanges().first;
    } catch (_) {
      return false;
    }
    if (user == null) return false;

    // Built-in demo logins were removed: a @demo.mantrana.app login is
    // treated like any other and only works with a real user record.

    try {
      final link = AuthService().readLink(user.uid);
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('authUid', isEqualTo: user.uid)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        // Link first: the rules need it to read the university and role.
        await AuthService().linkAccount(user.uid, snap.docs.first.id, known: link);
        if (await startForUser(snap.docs.first) == null) return true;
      }
    } catch (_) {
      // Fall through: treat as signed out.
    }
    // The login no longer matches an allowed account (deleted, suspended…).
    await AuthService().signOut();
    return false;
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _readUniversity(String id) {
    final read = FirebaseFirestore.instance.collection('universities').doc(id).get();
    // If sign-in stops earlier nobody waits for this read.
    read.ignore();
    return read;
  }

  /// Error message when the university is missing or not active.
  Future<String?> _universityProblem(Future<DocumentSnapshot<Map<String, dynamic>>>? university) async {
    if (university == null) {
      return 'This account is not linked to a university. Contact your administrator.';
    }
    final uniDoc = await university;
    if (!uniDoc.exists) return 'Your university is no longer registered on Guru Mantrana.';
    AppSession().universityName = uniDoc.data()?['name'] as String?;
    final status = uniDoc.data()?['status'] as String?;
    if (status == 'Suspended') return 'Your university\'s access is suspended. Contact your administrator.';
    if (status == 'Expired') return 'Your university\'s subscription has expired. Contact your administrator.';
    return null;
  }
}
