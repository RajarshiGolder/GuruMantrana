// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/app_logo.dart';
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
                    // Only reached from the open drawer: closing it is a pop.
                    Navigator.of(context).pop();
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
                          padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 24, vertical: isMobile ? 8 : 16),
                          child: Row(
                            children: [
                              if (isMobile) ...[
                                // Builder: a context below the Scaffold, so
                                // Scaffold.of finds it and the menu opens.
                                Builder(
                                  builder: (inner) => IconButton(
                                    icon: const Icon(Icons.menu, size: 26),
                                    tooltip: 'Menu',
                                    onPressed: () => Scaffold.of(inner).openDrawer(),
                                  ),
                                ),
                                // The menu (with the logo) is closed on phones.
                                const AppLogo(size: 34),
                                const SizedBox(width: 8),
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
                              SizedBox(width: isMobile ? 4 : 16),
                              _buildStudentHeaderBadge(context, profile, compact: isMobile),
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

  /// [compact]: just the avatar (phones), so the top bar never overflows.
  Widget _buildStudentHeaderBadge(BuildContext context, profile, {bool compact = false}) {
    final avatar = CircleAvatar(
      radius: 18,
      backgroundColor: AppColors.accent,
      child: Text(
        profile.fullName.isEmpty ? '?' : profile.fullName[0],
        style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      ),
    );
    if (compact) {
      return Tooltip(
        message: '${profile.fullName} • ${profile.studentId}',
        child: InkWell(onTap: onProfileTap, customBorder: const CircleBorder(), child: Padding(padding: const EdgeInsets.all(4), child: avatar)),
      );
    }
    return InkWell(
      onTap: onProfileTap,
      borderRadius: BorderRadius.circular(32),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            avatar,
            const SizedBox(width: 12),
            Flexible(
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  profile.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                Text(
                  'Student • ${profile.studentId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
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
          SizedBox(height: MediaQuery.sizeOf(context).height < 560 ? 8 : 24),
          // Logo and name: open the dashboard
          Semantics(
            button: true,
            label: 'Guru Mantrana: go to the dashboard',
            child: InkWell(onTap: () => onItemSelected(0), child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: isExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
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
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.3, color: AppColors.textPrimary),
                    ),
                    ),
                  ),
                ],
              ],
            ),
          )),
          ),
          SizedBox(height: MediaQuery.sizeOf(context).height < 560 ? 12 : 48),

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
        padding: EdgeInsets.symmetric(horizontal: wide ? 20 : 0),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? AppColors.accent.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: wide ? MainAxisAlignment.start : MainAxisAlignment.center,
          children: [
            Icon(icon, color: isActive ? AppColors.textPrimary : AppColors.textSecondary, size: 24),
            if (wide) ...[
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
    // Icon-only (narrow) menu: the label shows on hover and is read out.
    return wide ? item : Tooltip(message: label, child: Semantics(label: label, child: item));
    });
  }
}
