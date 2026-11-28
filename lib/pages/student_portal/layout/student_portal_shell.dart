// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/geometric_background.dart';
import '../../dashboard/widgets/notification_bell.dart';
import '../data/student_portal_data.dart';
import '../../../core/session/app_session.dart';
import '../../../core/auth/rbac_service.dart';
import '../../../core/auth/auth_service.dart';

class StudentPortalShell extends StatelessWidget {
  final Widget child;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final ValueChanged<String>? onRoleChanged;
  final VoidCallback? onProfileTap;
  final String? title;
  final String? subtitle;

  const StudentPortalShell({
    super.key,
    required this.child,
    required this.selectedIndex,
    required this.onItemSelected,
    this.onRoleChanged,
    this.onProfileTap,
    this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final profile = StudentPortalScope.of(context).profile;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth >= 1024;
        final bool isMobile = constraints.maxWidth < 600;

        return Scaffold(
          extendBodyBehindAppBar: true,
          drawer: isMobile
              ? _StudentSidebar(
                  isExpanded: true,
                  selectedIndex: selectedIndex,
                  onItemSelected: (index) {
                    onItemSelected(index);
                    if (Scaffold.of(context).isDrawerOpen) {
                      Navigator.of(context).pop();
                    }
                  },
                )
              : null,
          body: GeometricBackground(
            child: SafeArea(
              child: Row(
                children: [
                  // Sidebar for Desktop & Tablet
                  if (!isMobile)
                    _StudentSidebar(
                      isExpanded: isDesktop,
                      selectedIndex: selectedIndex,
                      onItemSelected: onItemSelected,
                    ),

                  // Main Content Area
                  Expanded(
                    child: Column(
                      children: [
                        // Student Header
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          child: Row(
                            children: [
                              if (isMobile) ...[
                                IconButton(
                                  icon: const Icon(Icons.menu, size: 28),
                                  onPressed: () => Scaffold.of(context).openDrawer(),
                                ),
                                const SizedBox(width: 16),
                              ],
                              if (title != null)
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title!,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (subtitle != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          subtitle!,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textSecondary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                )
                              else
                                const Spacer(),
                              const NotificationBell(),
                              const SizedBox(width: 16),
                              _buildStudentHeaderBadge(context, profile),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 16.0 : 32.0,
                              vertical: 16.0,
                            ),
                            child: child,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStudentHeaderBadge(BuildContext context, profile) {
    return InkWell(
      onTap: onProfileTap,
      borderRadius: BorderRadius.circular(32),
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
              child: Text(
                profile.fullName[0],
                style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  profile.fullName,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                Text(
                  'Student • ${profile.studentId}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentSidebar extends StatelessWidget {
  final bool isExpanded;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  const _StudentSidebar({
    required this.isExpanded,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: isExpanded ? 260 : 80,
      decoration: const BoxDecoration(
        color: AppColors.inputBackground,
        border: Border(right: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 24),
          // Logo Area
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: isExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(child: Icon(Icons.school, color: AppColors.textPrimary)),
                ),
                if (isExpanded) ...[
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Mantrana',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 1.0, color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 48),

          // Menu Items
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _SidebarItem(
                    icon: Icons.dashboard_outlined,
                    label: 'Dashboard',
                    isExpanded: isExpanded,
                    isActive: selectedIndex == 0,
                    onTap: () => onItemSelected(0),
                  ),
                  _SidebarItem(
                    icon: Icons.trending_up_outlined,
                    label: 'Academic Progress',
                    isExpanded: isExpanded,
                    isActive: selectedIndex == 1,
                    onTap: () => onItemSelected(1),
                  ),
                  _SidebarItem(
                    icon: Icons.school_outlined,
                    label: 'My Mentor',
                    isExpanded: isExpanded,
                    isActive: selectedIndex == 2,
                    onTap: () => onItemSelected(2),
                  ),
                  _SidebarItem(
                    icon: Icons.event_outlined,
                    label: 'My Meetings',
                    isExpanded: isExpanded,
                    isActive: selectedIndex == 3,
                    onTap: () => onItemSelected(3),
                  ),
                  _SidebarItem(
                    icon: Icons.question_answer_outlined,
                    label: 'Counselling',
                    isExpanded: isExpanded,
                    isActive: selectedIndex == 4,
                    onTap: () => onItemSelected(4),
                  ),
                ],
              ),
            ),
          ),

          _SidebarItem(
            icon: Icons.help_outline,
            label: 'Help & Support',
            isExpanded: isExpanded,
            isActive: false,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Contact department office for portal assistance.')),
              );
            },
          ),
          _SidebarItem(
            icon: Icons.logout,
            label: 'Exit Portal',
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
          mainAxisAlignment: isExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
          children: [
            Icon(icon, color: isActive ? AppColors.textPrimary : AppColors.textSecondary, size: 24),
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
