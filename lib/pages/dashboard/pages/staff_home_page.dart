// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/auth/rbac_service.dart';
import '../navigation/dashboard_nav_item.dart';

/// Home page for custom positions created by Admin Panel Members. Shows the
/// position and shortcuts to the modules it can open.
class StaffHomePage extends StatelessWidget {
  final List<DashboardNavItem> modules;
  final ValueChanged<int> onNavigate;

  const StaffHomePage({super.key, required this.modules, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final role = RbacService().currentRole;
    // Index 0 is this page itself.
    final shortcuts = modules.length > 1 ? modules.sublist(1) : const <DashboardNavItem>[];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(role.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                if (role.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(role.description, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 12),
                Text('Data scope: ${role.defaultDataScope}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Your modules', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          if (shortcuts.isEmpty)
            const Text(
              'This position has no modules assigned yet. Contact your administrator.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < shortcuts.length; i++)
                  OutlinedButton.icon(
                    onPressed: () => onNavigate(i + 1),
                    icon: Icon(shortcuts[i].icon, size: 18, color: AppColors.textPrimary),
                    label: Text(shortcuts[i].label, style: const TextStyle(color: AppColors.textPrimary)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      backgroundColor: AppColors.inputBackground,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
