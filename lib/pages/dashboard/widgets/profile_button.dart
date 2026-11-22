// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/user_profile.dart';

class ProfileButton extends StatelessWidget {
  final UserProfile user;
  final ValueChanged<String>? onRoleChanged;

  const ProfileButton({
    super.key,
    required this.user,
    this.onRoleChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Switch Workspace Role',
      onSelected: (role) {
        if (onRoleChanged != null) {
          onRoleChanged!(role);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'Student Portal',
          child: Row(
            children: [
              Icon(Icons.face_outlined, size: 18),
              SizedBox(width: 12),
              Text('Student Portal Preview'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'Department Coordinator',
          child: Row(
            children: [
              Icon(Icons.business_outlined, size: 18),
              SizedBox(width: 12),
              Text('Switch to Coordinator Workspace'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'Mentor',
          child: Row(
            children: [
              Icon(Icons.school_outlined, size: 18),
              SizedBox(width: 12),
              Text('Switch to Mentor Workspace'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'University Admin',
          child: Row(
            children: [
              Icon(Icons.admin_panel_settings_outlined, size: 18),
              SizedBox(width: 12),
              Text('Switch to Admin Workspace'),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.accent,
              backgroundImage: user.profileImageUrl != null
                  ? NetworkImage(user.profileImageUrl!)
                  : null,
              child: user.profileImageUrl == null
                  ? Text(
                      user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  user.fullName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  user.role,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.keyboard_arrow_down,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
