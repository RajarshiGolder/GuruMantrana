// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/auth/auth_service.dart';
import '../../core/auth/session_service.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/geometric_background.dart';
import '../../app/routes.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _obscurePassword = true;
  bool _isLoading = true; // until the remembered-login check finishes

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  /// If the browser still remembers a Firebase login (e.g. after a page
  /// reload), go straight to the dashboard.
  Future<void> _restoreSession() async {
    final restored = await SessionService().restore();
    if (!mounted) return;
    if (restored) {
      // After a reload on /dashboard this page sits underneath it; only
      // navigate when it is the page being shown.
      if (ModalRoute.of(context)?.isCurrent ?? true) {
        Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _handleLogin() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final id = _emailController.text.trim();
    final pwd = _passwordController.text.trim();
    setState(() => _isLoading = true);

    String? loginError;
    var signedIn = false;

    // 1. Built-in demo logins (e.g. madmin / madmin).
    final lowerId = id.toLowerCase();
    final demoId = lowerId.endsWith('@university.edu') ? lowerId.split('@').first : lowerId;
    if (SessionService.demoRoles.containsKey(demoId) && pwd == demoId) {
      await _signInDemo(demoId);
      SessionService().startDemo(demoId);
      signedIn = true;
    } else {
      // 2. Real accounts: Firebase Authentication, then the user's record.
      try {
        final account = await _signInAccount(id, pwd);
        if (account != null) {
          loginError = await SessionService().startForUser(account);
          if (loginError == null) {
            signedIn = true;
          } else {
            await AuthService().signOut();
          }
        }
      } on FirebaseAuthException catch (e) {
        loginError = AuthService.messageFor(e);
      } catch (e) {
        debugPrint('Sign-in failed: $e');
        loginError = 'Sign-in failed. Check your connection and try again.';
      }
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
    if (!signedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loginError ?? 'Invalid Credentials. Verify your User ID and Password.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
  }

  /// Demo logins are backed by real Firebase logins with fixed internal
  /// passwords, created on first use, so the demo works without any real
  /// email inbox and survives page reloads. If Firebase sign-in is
  /// unavailable the demo still opens, just without a Firebase session.
  Future<void> _signInDemo(String demoId) async {
    final email = SessionService.demoEmail(demoId);
    final password = SessionService.demoPassword(demoId);
    try {
      await AuthService().signIn(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      if (!AuthService.isBadCredentials(e)) {
        debugPrint('Demo sign-in without Firebase session: ${e.code}');
        return;
      }
      try {
        await AuthService().registerAndSignIn(email: email, password: password);
      } on FirebaseAuthException catch (e) {
        debugPrint('Demo sign-in without Firebase session: ${e.code}');
      }
    }
  }

  /// Signs a real account in and returns its user record, or null when the
  /// email has no record. Accounts created before Firebase sign-in (with a
  /// stored password) are moved to a Firebase login on their first sign-in,
  /// and the stored password is removed.
  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _signInAccount(String email, String password) async {
    final users = FirebaseFirestore.instance.collection('users');
    var authAvailable = true;
    try {
      final user = await AuthService().signIn(email: email, password: password);
      // The record linked to this login; otherwise one with this email that
      // is not linked to any login yet.
      final byUid = await users.where('authUid', isEqualTo: user.uid).limit(1).get();
      QueryDocumentSnapshot<Map<String, dynamic>>? doc = byUid.docs.firstOrNull;
      if (doc == null) {
        final byEmail = await users.where('email', isEqualTo: email).where('authUid', isNull: true).limit(1).get();
        doc = byEmail.docs.firstOrNull;
        if (doc != null) await doc.reference.update({'authUid': user.uid});
      }
      if (doc == null) {
        await AuthService().signOut();
        return null;
      }
      // The security rules identify the user through this link.
      await AuthService().linkAccount(user.uid, doc.id);
      return doc;
    } on FirebaseAuthException catch (e) {
      if (AuthService.isNotConfigured(e)) {
        authAvailable = false;
      } else if (!AuthService.isBadCredentials(e)) {
        rethrow;
      }
    }

    // No Firebase login yet: an older account with a stored password. Under
    // the security rules this lookup is refused before sign-in, which simply
    // means the details are wrong.
    final QuerySnapshot<Map<String, dynamic>> byEmail;
    try {
      byEmail = await users.where('email', isEqualTo: email).get();
    } on FirebaseException {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    final legacy = byEmail.docs.where((d) => d.data()['authUid'] == null && d.data()['password'] == password);
    if (legacy.isEmpty) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    final doc = legacy.first;
    if (!authAvailable || AuthService.passwordProblem(password) != null) {
      // Firebase sign-in is not set up yet, or the password is too short
      // for it: keep the old sign-in for now.
      return doc;
    }
    final user = await AuthService().registerAndSignIn(email: email, password: password);
    await doc.reference.update({'authUid': user.uid, 'password': FieldValue.delete()});
    await AuthService().linkAccount(user.uid, doc.id);
    return doc;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: GeometricBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
                  decoration: BoxDecoration(
                    color: AppColors.inputBackground,
                    borderRadius: BorderRadius.circular(24.0),
                    border: Border.all(
                      color: AppColors.containerBorder,
                      width: 1.0,
                    ),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Branding
                        Center(
                          child: Image.asset(
                            'MantranaLogo.png',
                            height: 150,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Mantrana',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 28),
                        
                        // Email Input
                        const Text(
                          'Email address',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          cursorColor: AppColors.textPrimary,
                          decoration: const InputDecoration(
                            hintText: 'Enter your email',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter Email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        
                        // Password Input
                        const Text(
                          'Password',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          cursorColor: AppColors.textPrimary,
                          onFieldSubmitted: (_) => _handleLogin(),
                          decoration: InputDecoration(
                            hintText: 'Enter your password',
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                color: AppColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                              splashRadius: 20,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your password';
                            }
                            return null;
                          },
                        ),
                        
                        // Forgot Password
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Ask your university administrator to reset your password.')),
                              );
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        
                        // Sign In Button
                        ElevatedButton(
                          onPressed: _isLoading ? null : _handleLogin,
                          child: _isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.textPrimary),
                                  ),
                                )
                              : const Text('Sign In'),
                        ),
                        const SizedBox(height: 20),

                        // Guardian Guest Access Link
                        Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            const Text(
                              "For parental access ",
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.pushNamed(context, AppRoutes.guardianSearch);
                              },
                              child: const Text(
                                "click here",
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
