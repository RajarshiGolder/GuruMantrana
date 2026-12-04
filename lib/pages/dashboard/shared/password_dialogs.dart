// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/notice.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/master_admin_service.dart';
import '../../../core/services/university_admin_service.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/session/app_session.dart';

void _toast(BuildContext context, String message, {bool error = false}) {
  if (error) return showProblem(context, message);
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message),
    behavior: SnackBarBehavior.floating,
  ));
}

String _errorText(Object e) => '$e'.replaceFirst('Exception: ', '');

/// Admin action on an account: set a first password when it has no login
/// yet, or send a reset email when it already has one.
Future<void> showAccountPasswordDialog(
  BuildContext context, {
  required String name,
  required String email,
  required bool hasLogin,
  required Future<void> Function(String password) onSetPassword,
}) {
  return showDialog(
    context: context,
    builder: (_) => _AccountPasswordDialog(name: name, email: email, hasLogin: hasLogin, onSetPassword: onSetPassword),
  );
}

/// The signed-in user changes their own password.
Future<void> showChangeMyPasswordDialog(BuildContext context) {
  return showDialog(context: context, builder: (_) => const _ChangeMyPasswordDialog());
}

InputDecoration _decoration(String hint, bool obscured, VoidCallback toggle) => InputDecoration(
      hintText: hint,
      suffixIcon: IconButton(
        icon: Icon(obscured ? Icons.visibility_off : Icons.visibility, size: 20, color: AppColors.textSecondary),
        onPressed: toggle,
      ),
    );

class _AccountPasswordDialog extends StatefulWidget {
  final String name;
  final String email;
  final bool hasLogin;
  final Future<void> Function(String password) onSetPassword;

  const _AccountPasswordDialog({
    required this.name,
    required this.email,
    required this.hasLogin,
    required this.onSetPassword,
  });

  @override
  State<_AccountPasswordDialog> createState() => _AccountPasswordDialogState();
}

class _AccountPasswordDialogState extends State<_AccountPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      Navigator.pop(context);
      _toast(context, success);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(context, _errorText(e), error: true);
    }
  }

  void _setPassword() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      showWarning(context, formIncomplete);
      return;
    }
    _run(
      () => widget.onSetPassword(_password.text.trim()),
      'Password set. ${widget.name} can now sign in with ${widget.email}.',
    );
  }

  void _sendReset() => _run(
        () => AuthService().sendResetEmail(widget.email),
        'Reset email sent to ${widget.email}. It only arrives if this is a real inbox.',
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(widget.hasLogin ? 'Reset password' : 'Set password', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(
        width: 400,
        child: widget.hasLogin
            ? Text(
                '${widget.name} already has a login (${widget.email}).\n\n'
                'They can change their password from their profile. If they forgot it, send a reset email; '
                'it only arrives if the address is a real inbox.',
                style: const TextStyle(fontSize: 14, height: 1.4),
              )
            : Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.name} has no login yet. Set a temporary password; they sign in with ${widget.email} and should change it from their profile.',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: _decoration('New password (at least ${AuthService.minPasswordLength} characters)', _obscure,
                          () => setState(() => _obscure = !_obscure)),
                      validator: (v) => AuthService.passwordProblem((v ?? '').trim()),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirm,
                      obscureText: _obscure,
                      decoration: const InputDecoration(hintText: 'Confirm password'),
                      validator: (v) => (v ?? '').trim() != _password.text.trim() ? 'Passwords do not match.' : null,
                      onFieldSubmitted: (_) => _setPassword(),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _busy ? null : (widget.hasLogin ? _sendReset : _setPassword),
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(widget.hasLogin ? 'Send reset email' : 'Set password'),
        ),
      ],
    );
  }
}

class _ChangeMyPasswordDialog extends StatefulWidget {
  const _ChangeMyPasswordDialog();

  @override
  State<_ChangeMyPasswordDialog> createState() => _ChangeMyPasswordDialogState();
}

class _ChangeMyPasswordDialogState extends State<_ChangeMyPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      showWarning(context, formIncomplete);
      return;
    }
    setState(() => _busy = true);
    try {
      await AuthService().changeMyPassword(
        currentPassword: _current.text.trim(),
        newPassword: _next.text.trim(),
        userDocId: AppSession().userId,
      );
      if (!mounted) return;
      Navigator.pop(context);
      _toast(context, 'Your password has been changed.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(context, _errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    void toggle() => setState(() => _obscure = !_obscure);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Change password', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _current,
                obscureText: _obscure,
                decoration: _decoration('Current password', _obscure, toggle),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your current password.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _next,
                obscureText: _obscure,
                decoration: InputDecoration(hintText: 'New password (at least ${AuthService.minPasswordLength} characters)'),
                validator: (v) => AuthService.passwordProblem((v ?? '').trim()),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirm,
                obscureText: _obscure,
                decoration: const InputDecoration(hintText: 'Confirm new password'),
                validator: (v) => (v ?? '').trim() != _next.text.trim() ? 'Passwords do not match.' : null,
                onFieldSubmitted: (_) => _save(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Change password'),
        ),
      ],
    );
  }
}

/// "Set / Reset Password" for a staff or admin account in `users`.
Future<void> showUserPasswordDialog(BuildContext context, String userDocId, Map<String, dynamic> user) {
  return showAccountPasswordDialog(
    context,
    name: (user['fullName'] as String?) ?? 'This user',
    email: (user['email'] as String?) ?? '',
    hasLogin: user['authUid'] != null,
    onSetPassword: (password) => UniversityAdminService().setAccountPassword(userDocId, password),
  );
}

/// "Set / Reset Password" for a student, via their login account record.
Future<void> showStudentPasswordDialog(BuildContext context, Map<String, dynamic> student) async {
  final accountId = student['accountUserId'] as String?;
  if (accountId == null) {
    _toast(context, '${student['fullName'] ?? 'This student'} has no login account.', error: true);
    return;
  }
  final account = (await FirebaseFirestore.instance.collection('users').doc(accountId).get()).data();
  if (!context.mounted) return;
  if (account == null) {
    _toast(context, 'The student\'s login account could not be found.', error: true);
    return;
  }
  await showUserPasswordDialog(context, accountId, account);
}

/// "Set / Reset Password" for a university's admin (Master Admin).
Future<void> showUniversityAdminPasswordDialog(BuildContext context, String universityId) async {
  final admin = await MasterAdminService().universityAdminOf(universityId);
  if (!context.mounted) return;
  if (admin == null) {
    _toast(context, 'This university has no University Admin account.', error: true);
    return;
  }
  final data = admin.data() ?? const <String, dynamic>{};
  await showAccountPasswordDialog(
    context,
    name: (data['fullName'] as String?) ?? 'The University Admin',
    email: (data['email'] as String?) ?? '',
    hasLogin: data['authUid'] != null,
    onSetPassword: (password) => MasterAdminService().setUniversityAdminPassword(universityId, password),
  );
}
