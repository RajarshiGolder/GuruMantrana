// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../sections/welcome_section.dart';
import '../sections/overview_statistics.dart';
import '../sections/mentoring_activity_section.dart';
import '../sections/quick_actions_section.dart';
import '../sections/recent_notifications_section.dart';
import '../sections/recent_activities_section.dart';

class AdminDashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const AdminDashboardPage({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WelcomeSection(universityName: 'Mantrana University'),
          const SizedBox(height: 32),
          
          const OverviewStatistics(),
          const SizedBox(height: 32),
          
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 1024;
              
              if (isDesktop) {
                // Desktop: Two columns layout for main content
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      flex: 7,
                      child: Column(
                        children: [
                          MentoringActivitySection(),
                          SizedBox(height: 32),
                          RecentActivitiesSection(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          QuickActionsSection(onNavigate: onNavigate),
                          const SizedBox(height: 32),
                          const RecentNotificationsSection(),
                        ],
                      ),
                    ),
                  ],
                );
              }
              
              // Mobile & Tablet: Stack everything vertically
              return Column(
                children: [
                  const MentoringActivitySection(),
                  const SizedBox(height: 32),
                  QuickActionsSection(onNavigate: onNavigate),
                  const SizedBox(height: 32),
                  const RecentActivitiesSection(),
                  const SizedBox(height: 32),
                  const RecentNotificationsSection(),
                ],
              );
            },
          ),
          
          const SizedBox(height: 48), // Bottom padding
        ],
      ),
    );
  }
}
