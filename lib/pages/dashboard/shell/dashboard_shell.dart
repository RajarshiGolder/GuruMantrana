// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/geometric_background.dart';
import '../models/user_profile.dart';
import '../widgets/dashboard_sidebar.dart';
import '../widgets/dashboard_header.dart';
import '../navigation/dashboard_nav_item.dart';

class DashboardShell extends StatelessWidget {
  final Widget child;
  final UserProfile user;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final List<DashboardNavItem> navItems;
  final VoidCallback? onProfileTap;
  final String? title;
  final String? subtitle;

  const DashboardShell({
    super.key,
    required this.child,
    required this.user,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.navItems,
    this.onProfileTap,
    this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth >= 1024;
        final bool isMobile = constraints.maxWidth < 600;

        return Scaffold(
          extendBodyBehindAppBar: true,
          drawer: isMobile
              ? DashboardSidebar(
                  isExpanded: true,
                  selectedIndex: selectedIndex,
                  onItemSelected: (index) {
                    onItemSelected(index);
                    // Only reached from the open drawer: closing it is a pop.
                    // (Scaffold.of(context) here would look above the Scaffold.)
                    Navigator.of(context).pop();
                  },
                  items: navItems,
                )
              : null,
          body: GeometricBackground(
            child: SafeArea(
              child: Row(
                children: [
                  // Sidebar for Desktop & Tablet
                  if (!isMobile)
                    DashboardSidebar(
                      isExpanded: isDesktop,
                      selectedIndex: selectedIndex,
                      onItemSelected: onItemSelected,
                      items: navItems,
                    ),
                    
                  // Main Content Area
                  Expanded(
                    child: Column(
                      children: [
                        DashboardHeader(
                          user: user,
                          showHamburger: isMobile,
                          onProfileTap: onProfileTap,
                          title: title,
                          subtitle: subtitle,
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 16.0 : 32.0,
                              vertical: 16.0,
                            ),
                            child: child, // Dynamic Dashboard Content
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
}
