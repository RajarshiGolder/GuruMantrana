// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/app_logo.dart';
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
          SizedBox(height: MediaQuery.sizeOf(context).height < 560 ? 8 : 24),
          // Logo and name: open the dashboard
          Semantics(
            button: true,
            label: 'Guru Mantrana: go to the dashboard',
            child: InkWell(onTap: () => onItemSelected(0), child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: isExpanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                const AppLogo(size: 44),
                if (isExpanded) ...[
                  // The gap sits inside Expanded, so a narrow (animating) menu never overflows.
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: 16),
                      child: Text(
                      'Guru Mantrana',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    ),
                  ),
                ],
              ],
            ),
          )),
          ),
          SizedBox(height: MediaQuery.sizeOf(context).height < 560 ? 12 : 48),
          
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
          SizedBox(height: MediaQuery.sizeOf(context).height < 560 ? 8 : 24),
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
    // While the menu animates between narrow and wide, the label shows only
    // once there is room for it (no overflow mid-animation).
    return LayoutBuilder(builder: (context, box) {
    final wide = isExpanded && box.maxWidth >= 150;
    final item = InkWell(
      onTap: onTap ?? () {},
      child: Container(
        height: 56,
        padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 0),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? AppColors.accent.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: wide
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
              size: 24,
            ),
            if (wide) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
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
    // Icon-only (narrow) menu: the label shows on hover and is read out.
    return wide ? item : Tooltip(message: label, child: Semantics(label: label, child: item));
    });
  }
}
