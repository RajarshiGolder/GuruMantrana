// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/geometric_background.dart';
import '../models/user_profile.dart';
import '../widgets/dashboard_sidebar.dart';
import '../widgets/dashboard_header.dart';

class DashboardShell extends StatelessWidget {
  final Widget child;
  final UserProfile user;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final ValueChanged<String>? onRoleChanged;

  const DashboardShell({
    super.key,
    required this.child,
    required this.user,
    required this.selectedIndex,
    required this.onItemSelected,
    this.onRoleChanged,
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
                    if (Scaffold.of(context).isDrawerOpen) {
                      Navigator.of(context).pop();
                    }
                  },
                  userRole: user.role,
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
                      userRole: user.role,
                    ),
                    
                  // Main Content Area
                  Expanded(
                    child: Column(
                      children: [
                        DashboardHeader(
                          user: user,
                          showHamburger: isMobile,
                          onRoleChanged: onRoleChanged,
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
