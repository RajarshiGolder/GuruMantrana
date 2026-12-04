import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../firebase_options.dart';

/// Firebase Authentication: sign-in, sign-out, and creating logins for
/// other people.
///
/// Creating a login with the main FirebaseAuth instance would sign the admin
/// out and sign the new user in, so logins for others are created through a
/// second Firebase app that is signed out again straight away.
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const minPasswordLength = 6;
  static const _creatorAppName = 'mantrana-account-creator';

  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// The signed-in Firebase user's ID, if any.
  String? get currentUid => _auth.currentUser?.uid;

  Future<FirebaseAuth> _creatorAuth() async {
    final existing = Firebase.apps.where((a) => a.name == _creatorAppName);
    final app = existing.isNotEmpty
        ? existing.first
        : await Firebase.initializeApp(name: _creatorAppName, options: DefaultFirebaseOptions.currentPlatform);
    final auth = FirebaseAuth.instanceFor(app: app);
    // Never stored: several tabs may create accounts at the same time.
    if (kIsWeb) await auth.setPersistence(Persistence.NONE);
    return auth;
  }

  static String? passwordProblem(String password) =>
      password.length < minPasswordLength ? 'Password must be at least $minPasswordLength characters.' : null;

  /// Creates a login for someone else and returns its user ID; the signed-in
  /// admin stays signed in. If a login with this email already exists and
  /// the password matches it (e.g. the account was deleted and re-created),
  /// that login is reused.
  Future<String> createLogin({required String email, required String password}) async {
    final problem = passwordProblem(password);
    if (problem != null) throw Exception(problem);
    final auth = await _creatorAuth();
    try {
      final cred = await auth.createUserWithEmailAndPassword(email: email, password: password);
      return cred.user!.uid;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        try {
          final cred = await auth.signInWithEmailAndPassword(email: email, password: password);
          return cred.user!.uid;
        } on FirebaseAuthException {
          throw Exception('A login with the email "$email" already exists with a different password. Send a reset email instead.');
        }
      }
      throw Exception(messageFor(e));
    } finally {
      await auth.signOut();
    }
  }

  /// Signs in. Throws [FirebaseAuthException] on failure.
  Future<User> signIn({required String email, required String password}) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    return cred.user!;
  }

  /// Creates a login with the main instance, which also signs it in. Used
  /// for demo accounts and for moving old stored-password accounts over.
  Future<User> registerAndSignIn({required String email, required String password}) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    return cred.user!;
  }

  /// Whether this login is already linked (false when it cannot be read).
  /// Can run while the user record is still loading.
  Future<bool> readLink(String uid) async {
    try {
      return (await FirebaseFirestore.instance.collection('accounts').doc(uid).get()).exists;
    } catch (_) {
      return false;
    }
  }

  /// Links a Firebase login to its record in `users` through
  /// `accounts/{uid}`, which the security rules use to find out who is
  /// asking. Written once; later calls do nothing.
  ///
  /// [known] is a read of the link started earlier (see [readLink]).
  Future<void> linkAccount(String uid, String userDocId, {Future<bool>? known}) async {
    final ref = FirebaseFirestore.instance.collection('accounts').doc(uid);
    try {
      if (await (known ?? readLink(uid))) return;
    } catch (_) {
      // Not readable yet (e.g. created for someone else): just try to write.
    }
    try {
      await ref.set({'userDocId': userDocId});
    } catch (_) {
      // Already linked, or not allowed: sign-in repairs missing links.
    }
  }

  /// Gives an account record that has no login yet a Firebase login with
  /// [password]. The owner is asked to change it after signing in.
  Future<void> setInitialPassword(
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, dynamic> data,
    String password,
  ) async {
    if (data['authUid'] != null) {
      throw Exception(
        'This account already has a login. The owner can change the password from their profile, or you can send a reset email.',
      );
    }
    final email = (data['email'] as String? ?? '').trim();
    if (email.isEmpty) throw Exception('This account has no email address, so it cannot have a login.');
    final uid = await createLogin(email: email, password: password);
    await ref.update({'authUid': uid, 'password': FieldValue.delete(), 'mustChangePassword': true});
    await linkAccount(uid, ref.id);
  }

  /// Emails a password-reset link (only reaches real email addresses).
  Future<void> sendResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(messageFor(e));
    }
  }

  /// The signed-in user changes their own password. [userDocId] is their
  /// record in `users`, whose "must change password" flag is cleared.
  Future<void> changeMyPassword({
    required String currentPassword,
    required String newPassword,
    String? userDocId,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw Exception('Your account has no login yet. Ask your administrator to set a password for it.');
    }
    if (email.endsWith('@demo.mantrana.app')) {
      throw Exception('Demo accounts keep their fixed password.');
    }
    final problem = passwordProblem(newPassword);
    if (problem != null) throw Exception(problem);
    if (newPassword == currentPassword) throw Exception('Choose a password different from the current one.');
    try {
      await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: email, password: currentPassword));
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (isBadCredentials(e)) throw Exception('Your current password is incorrect.');
      throw Exception(messageFor(e));
    }
    if (userDocId != null) {
      await FirebaseFirestore.instance.collection('users').doc(userDocId).update({'mustChangePassword': false});
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Signing out locally never needs to block leaving the app.
    }
  }

  /// True when the error means "no such login or wrong password".
  static bool isBadCredentials(FirebaseAuthException e) =>
      const {'user-not-found', 'wrong-password', 'invalid-credential', 'invalid-login-credentials'}.contains(e.code);

  /// True when Firebase Authentication is not set up for the project.
  static bool isNotConfigured(FirebaseAuthException e) =>
      e.code == 'configuration-not-found' || e.code == 'operation-not-allowed';

  static String messageFor(FirebaseAuthException e) => switch (e.code) {
        'invalid-email' => 'That email address is not valid.',
        'weak-password' => 'Password must be at least $minPasswordLength characters.',
        'email-already-in-use' => 'A login with this email already exists.',
        'user-disabled' => 'This login has been disabled.',
        'too-many-requests' => 'Too many attempts. Please wait a moment and try again.',
        'network-request-failed' => 'Could not reach the server. Check your connection.',
        'operation-not-allowed' || 'configuration-not-found' =>
          'Email/password sign-in is not enabled for this Firebase project (Firebase console → Authentication → Sign-in method).',
        _ when isBadCredentials(e) => 'Invalid Credentials. Verify your User ID and Password.',
        _ => e.message ?? 'Sign-in failed (${e.code}).',
      };
}
