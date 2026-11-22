// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../models/user_profile.dart';

class CoordinatorProfilePage extends StatelessWidget {
  final UserProfile user;

  const CoordinatorProfilePage({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('My Profile', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('View and manage your coordinator profile and department information.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),

          // Profile Header Card
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.accent,
                  backgroundImage: user.profileImageUrl != null ? NetworkImage(user.profileImageUrl!) : null,
                  child: user.profileImageUrl == null
                      ? Text(
                          user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'C',
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        )
                      : null,
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('Department Coordinator • Computer Science', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Account Status: Active',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Sections
          _buildSectionCard(
            title: 'Personal & Contact Details',
            children: [
              _buildRow('Full Name', user.fullName),
              _buildRow('Email Address', 'coordinator.cs@university.edu'),
              _buildRow('Phone Number', '+1 555-0100'),
            ],
          ),
          const SizedBox(height: 24),

          _buildSectionCard(
            title: 'Professional Details',
            children: [
              _buildRow('Coordinator ID', 'COORD-CS-001'),
              _buildRow('Employee ID', 'EMP-2022-045'),
              _buildRow('Designation', 'Department Coordinator'),
              _buildRow('Assigned Department', 'Computer Science'),
              _buildRow('Coordinator Start Date', '10/01/2023'),
            ],
          ),
          const SizedBox(height: 24),

          _buildSectionCard(
            title: 'Account & Security',
            children: [
              _buildRow('Login Email', 'coordinator.cs@university.edu'),
              _buildRow('System Role', 'Department Coordinator'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Password change request sent to email.')),
                  );
                },
                icon: const Icon(Icons.lock_outline, size: 16),
                label: const Text('Change Password'),
              ),
            ],
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
