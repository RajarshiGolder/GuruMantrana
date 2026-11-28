// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/auth/rbac_service.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/session/app_session.dart';
import '../navigation/dashboard_nav_item.dart';

class DashboardSidebar extends StatelessWidget {
  final bool isExpanded;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final List<DashboardNavItem> items;

  const DashboardSidebar({
    super.key,
    required this.isExpanded,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.items,
  });

  List<_SidebarItem> _buildRoleItems() {
    return [
      for (var i = 0; i < items.length; i++)
        _SidebarItem(
          icon: items[i].icon,
          label: items[i].label,
          isExpanded: isExpanded,
          isActive: selectedIndex == i,
          onTap: () => onItemSelected(i),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: isExpanded ? 260 : 80,
      decoration: const BoxDecoration(
        color: AppColors.inputBackground,
        border: Border(
          right: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 24),
          // Logo Area
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: isExpanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(Icons.school, color: AppColors.textPrimary),
                  ),
                ),
                if (isExpanded) ...[
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Mantrana',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 48),
          
          // Navigation Items
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: _buildRoleItems(),
              ),
            ),
          ),
          
          _SidebarItem(
            icon: Icons.logout,
            label: 'Logout',
            isExpanded: isExpanded,
            isActive: false,
            onTap: () {
              AppSession().clear();
              RbacService().clear();
              AuthService().signOut();
              Navigator.of(context).pushReplacementNamed('/');
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isExpanded;
  final bool isActive;
  final VoidCallback? onTap;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.isExpanded,
    this.isActive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () {},
      child: Container(
        height: 56,
        padding: EdgeInsets.symmetric(horizontal: isExpanded ? 20 : 0),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? AppColors.accent.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: isExpanded
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
              size: 24,
            ),
            if (isExpanded) ...[
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
