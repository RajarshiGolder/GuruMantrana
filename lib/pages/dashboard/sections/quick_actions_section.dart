// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class QuickActionsSection extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const QuickActionsSection({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12.0,
          runSpacing: 12.0,
          children: [
            _QuickActionButton(
              icon: Icons.people_outline,
              label: 'User Management',
              onTap: () => onNavigate(1),
            ),
            _QuickActionButton(
              icon: Icons.menu_book_outlined,
              label: 'Mentor Information',
              onTap: () => onNavigate(2),
            ),
            _QuickActionButton(
              icon: Icons.analytics_outlined,
              label: 'Reports',
              onTap: () => onNavigate(3),
            ),
            _QuickActionButton(
              icon: Icons.build_circle_outlined,
              label: 'Maintenance',
              onTap: () => onNavigate(4),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: AppColors.containerBorder, width: 1.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: AppColors.textPrimary),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
