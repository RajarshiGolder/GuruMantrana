// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class DashboardSidebar extends StatelessWidget {
  final bool isExpanded;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final String userRole; // 'University Admin', 'Department Coordinator', 'Mentor'

  const DashboardSidebar({
    super.key,
    required this.isExpanded,
    required this.selectedIndex,
    required this.onItemSelected,
    this.userRole = 'Mentor',
  });

  List<_SidebarItem> _buildRoleItems() {
    if (userRole == 'Department Coordinator') {
      return [
        _SidebarItem(
          icon: Icons.dashboard_outlined,
          label: 'Dashboard',
          isExpanded: isExpanded,
          isActive: selectedIndex == 0,
          onTap: () => onItemSelected(0),
        ),
        _SidebarItem(
          icon: Icons.badge_outlined,
          label: 'Mentor Management',
          isExpanded: isExpanded,
          isActive: selectedIndex == 1,
          onTap: () => onItemSelected(1),
        ),
        _SidebarItem(
          icon: Icons.school_outlined,
          label: 'Student Management',
          isExpanded: isExpanded,
          isActive: selectedIndex == 2,
          onTap: () => onItemSelected(2),
        ),
        _SidebarItem(
          icon: Icons.assignment_ind_outlined,
          label: 'Mentor Assignments',
          isExpanded: isExpanded,
          isActive: selectedIndex == 3,
          onTap: () => onItemSelected(3),
        ),
        _SidebarItem(
          icon: Icons.event_note_outlined,
          label: 'Mentoring Activities',
          isExpanded: isExpanded,
          isActive: selectedIndex == 4,
          onTap: () => onItemSelected(4),
        ),
        _SidebarItem(
          icon: Icons.question_answer_outlined,
          label: 'Counselling Overview',
          isExpanded: isExpanded,
          isActive: selectedIndex == 5,
          onTap: () => onItemSelected(5),
        ),
        _SidebarItem(
          icon: Icons.analytics_outlined,
          label: 'Reports',
          isExpanded: isExpanded,
          isActive: selectedIndex == 6,
          onTap: () => onItemSelected(6),
        ),
        _SidebarItem(
          icon: Icons.notifications_none_outlined,
          label: 'Notifications',
          isExpanded: isExpanded,
          isActive: selectedIndex == 7,
          onTap: () => onItemSelected(7),
        ),
        _SidebarItem(
          icon: Icons.person_outline,
          label: 'My Profile',
          isExpanded: isExpanded,
          isActive: selectedIndex == 8,
          onTap: () => onItemSelected(8),
        ),
      ];
    }

    if (userRole == 'Mentor') {
      return [
        _SidebarItem(
          icon: Icons.dashboard_outlined,
          label: 'Dashboard',
          isExpanded: isExpanded,
          isActive: selectedIndex == 0,
          onTap: () => onItemSelected(0),
        ),
        _SidebarItem(
          icon: Icons.school_outlined,
          label: 'My Students',
          isExpanded: isExpanded,
          isActive: selectedIndex == 1,
          onTap: () => onItemSelected(1),
        ),
        _SidebarItem(
          icon: Icons.event_outlined,
          label: 'Schedule Meetings',
          isExpanded: isExpanded,
          isActive: selectedIndex == 2,
          onTap: () => onItemSelected(2),
        ),
        _SidebarItem(
          icon: Icons.question_answer_outlined,
          label: 'Counselling Sessions',
          isExpanded: isExpanded,
          isActive: selectedIndex == 3,
          onTap: () => onItemSelected(3),
        ),
        _SidebarItem(
          icon: Icons.history,
          label: 'Meeting History',
          isExpanded: isExpanded,
          isActive: selectedIndex == 4,
          onTap: () => onItemSelected(4),
        ),
        _SidebarItem(
          icon: Icons.notifications_none_outlined,
          label: 'Notifications',
          isExpanded: isExpanded,
          isActive: selectedIndex == 5,
          onTap: () => onItemSelected(5),
        ),
        _SidebarItem(
          icon: Icons.person_outline,
          label: 'My Profile',
          isExpanded: isExpanded,
          isActive: selectedIndex == 6,
          onTap: () => onItemSelected(6),
        ),
      ];
    }

    // Default: University Admin
    return [
      _SidebarItem(
        icon: Icons.dashboard_outlined,
        label: 'Dashboard',
        isExpanded: isExpanded,
        isActive: selectedIndex == 0,
        onTap: () => onItemSelected(0),
      ),
      _SidebarItem(
        icon: Icons.people_outline,
        label: 'User Management',
        isExpanded: isExpanded,
        isActive: selectedIndex == 1,
        onTap: () => onItemSelected(1),
      ),
      _SidebarItem(
        icon: Icons.menu_book_outlined,
        label: 'Mentor Information',
        isExpanded: isExpanded,
        isActive: selectedIndex == 2,
        onTap: () => onItemSelected(2),
      ),
      _SidebarItem(
        icon: Icons.analytics_outlined,
        label: 'Reports',
        isExpanded: isExpanded,
        isActive: selectedIndex == 3,
        onTap: () => onItemSelected(3),
      ),
      _SidebarItem(
        icon: Icons.build_circle_outlined,
        label: 'Maintenance Requests',
        isExpanded: isExpanded,
        isActive: selectedIndex == 4,
        onTap: () => onItemSelected(4),
      ),
      _SidebarItem(
        icon: Icons.settings_outlined,
        label: 'Settings',
        isExpanded: isExpanded,
        isActive: selectedIndex == 5,
        onTap: () => onItemSelected(5),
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
        padding: const EdgeInsets.symmetric(horizontal: 20),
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
                  overflow: TextOverflow.clip,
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
