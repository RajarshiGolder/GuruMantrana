// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/services/profile_service.dart';
import 'profile_edit.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/auth/rbac_service.dart';
import '../../../core/session/app_session.dart';
import '../models/user_profile.dart';
import 'password_dialogs.dart';

/// The signed-in staff member's own profile, read from their record in
/// `users`. Demo logins have no record, so only their role is shown.
class StaffProfilePage extends StatelessWidget {
  final UserProfile user;

  const StaffProfilePage({super.key, required this.user});

  static String _text(Map<String, dynamic> d, String key) {
    final v = d[key];
    if (v == null) return '—';
    if (v is Timestamp) {
      final t = v.toDate();
      return '${t.day}/${t.month}/${t.year}';
    }
    if (v is List) return v.isEmpty ? '—' : v.join(', ');
    final s = '$v'.trim();
    return s.isEmpty ? '—' : s;
  }

  @override
  Widget build(BuildContext context) {
    final userId = AppSession().userId;
    final role = RbacService().currentRole;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Profile', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Your details. You can edit your contacts and addresses; the rest is managed by your university.', style: Theme.of(context).textTheme.bodyMedium),
          if (userId != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => showChangeMyPasswordDialog(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
              ),
              icon: const Icon(Icons.lock_reset, size: 18),
              label: const Text('Change Password'),
            ),
          ],
          const SizedBox(height: 32),
          if (userId == null)
            _section('Account', [
              _row('Name', user.fullName),
              _row('Role', role.name),
              _row('Note', 'This is a demo account, so it has no saved profile.'),
            ])
          else
            StreamBuilder<Map<String, dynamic>?>(
              stream: ProfileService().streamMine(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Text('Could not load your profile: ${snapshot.error}', style: const TextStyle(color: Colors.red));
                if (snapshot.connectionState == ConnectionState.waiting) return const SkeletonForm();
                final d = snapshot.data ?? const <String, dynamic>{};
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(d, role.name),
                    const SizedBox(height: 16),
                    ProfileCompletionCard(record: d, student: false),
                    OutlinedButton.icon(
                      onPressed: () => showEditProfileDialog(context, d, student: false),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit my details'),
                    ),
                    const SizedBox(height: 16),
                    _section('Personal & Contact', [
                      _row('Full Name', _text(d, 'fullName')),
                      _row('Email', _text(d, 'email')),
                      _row('Phone', _text(d, 'phone')),
                      _row('Emergency Contact', _text(d, 'emergencyContact')),
                      _row('Gender', _text(d, 'gender')),
                      _row('Date of Birth', _text(d, 'dateOfBirth')),
                      _row('Present Address', _text(d, 'presentAddress')),
                      _row('Permanent Address', _text(d, 'permanentAddress')),
                    ]),
                    const SizedBox(height: 24),
                    _section('Employment', [
                      _row('Employee ID', _text(d, 'employeeId')),
                      _row('Designation', _text(d, 'designation')),
                      _row('Employee Type', _text(d, 'employeeType')),
                      _row('Department', _text(d, 'department')),
                      _row('Programs', _text(d, 'assignedPrograms')),
                      _row('Employment Status', _text(d, 'employmentStatus')),
                      _row('Joining Date', _text(d, 'joiningDate')),
                    ]),
                    const SizedBox(height: 24),
                    _section('Account', [
                      _row('Role', role.name),
                      _row('Data Scope', role.defaultDataScope),
                      _row('Account Status', _text(d, 'accountStatus')),
                    ]),
                  ],
                );
              },
            ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _header(Map<String, dynamic> d, String roleName) {
    final name = _text(d, 'fullName') == '—' ? user.fullName : _text(d, 'fullName');
    final dept = _text(d, 'department');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.accent,
            child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(dept == '—' ? roleName : '$roleName • $dept', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> rows) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const Divider(height: 24),
          ...rows,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 180, child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
