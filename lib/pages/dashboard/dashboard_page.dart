// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'models/user_profile.dart';
import 'shell/dashboard_shell.dart';

// Admin Pages
import 'pages/admin_dashboard_page.dart';
import 'admin/user_management/user_management_page.dart';
import 'admin/mentor_information/mentor_information_page.dart';
import 'admin/reports/reports_page.dart';
import 'admin/maintenance/maintenance_page.dart';
import 'admin/settings/settings_page.dart';

// Mentor Pages
import 'mentor/pages/mentor_dashboard_page.dart';
import 'mentor/pages/my_students_page.dart';
import 'mentor/pages/schedule_meetings_page.dart';
import 'mentor/pages/counselling_sessions_page.dart';
import 'mentor/pages/meeting_history_page.dart';
import 'mentor/pages/mentor_notifications_page.dart';
import 'mentor/pages/mentor_profile_page.dart';

// Coordinator Pages
import 'coordinator/pages/coordinator_dashboard_page.dart';
import 'coordinator/pages/mentor_management_page.dart';
import 'coordinator/pages/student_management_page.dart';
import 'coordinator/pages/mentor_assignments_page.dart';
import 'coordinator/pages/mentoring_activities_page.dart';
import 'coordinator/pages/counselling_overview_page.dart';
import 'coordinator/pages/coordinator_reports_page.dart';
import 'coordinator/pages/coordinator_notifications_page.dart';
import 'coordinator/pages/coordinator_profile_page.dart';

// Student Portal Pages
import '../student_portal/layout/student_portal_shell.dart';
import '../student_portal/pages/student_dashboard_page.dart';
import '../student_portal/pages/student_profile_page.dart';
import '../student_portal/pages/academic_progress_page.dart';
import '../student_portal/pages/my_mentor_page.dart';
import '../student_portal/pages/my_meetings_page.dart';
import '../student_portal/pages/counselling_page.dart';
import '../student_portal/pages/student_notifications_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;
  String _activeRole = 'Department Coordinator'; // Default view: Department Coordinator workspace

  void _onNavigate(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onRoleChanged(String role) {
    setState(() {
      _activeRole = role;
      _selectedIndex = 0; // Reset active tab when switching workspace roles
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_activeRole == 'Student Portal') {
      final List<Widget> studentPages = [
        StudentDashboardPage(onNavigate: _onNavigate),
        const StudentProfilePage(),
        const AcademicProgressPage(),
        const MyMentorPage(),
        const MyMeetingsPage(),
        const CounsellingPage(),
        const StudentNotificationsPage(),
      ];

      return StudentPortalShell(
        selectedIndex: _selectedIndex,
        onItemSelected: _onNavigate,
        onRoleChanged: _onRoleChanged,
        child: studentPages[_selectedIndex < studentPages.length ? _selectedIndex : 0],
      );
    }

    late final UserProfile user;
    late final List<Widget> pages;

    if (_activeRole == 'Department Coordinator') {
      user = const UserProfile(
        userId: 'C-001',
        fullName: 'Prof. Rajarshi Golder',
        designation: 'Department Coordinator',
        role: 'Department Coordinator',
      );

      pages = [
        CoordinatorDashboardPage(onNavigate: _onNavigate),
        const MentorManagementPage(),
        const StudentManagementPage(),
        const MentorAssignmentsPage(),
        const MentoringActivitiesPage(),
        const CounsellingOverviewPage(),
        const CoordinatorReportsPage(),
        const CoordinatorNotificationsPage(),
        CoordinatorProfilePage(user: user),
      ];
    } else if (_activeRole == 'Mentor') {
      user = const UserProfile(
        userId: 'M-101',
        fullName: 'Prof. Rajarshi Golder',
        designation: 'Faculty Advisor',
        role: 'Mentor',
      );

      pages = [
        MentorDashboardPage(onNavigate: _onNavigate),
        const MyStudentsPage(),
        const ScheduleMeetingsPage(),
        const CounsellingSessionsPage(),
        const MeetingHistoryPage(),
        const MentorNotificationsPage(),
        MentorProfilePage(user: user),
      ];
    } else {
      user = const UserProfile(
        userId: 'A-001',
        fullName: 'Rajarshi Golder',
        designation: 'University Admin',
        role: 'University Admin',
      );

      pages = [
        AdminDashboardPage(onNavigate: _onNavigate),
        const UserManagementPage(),
        const MentorInformationPage(),
        const ReportsPage(),
        const MaintenancePage(),
        const SettingsPage(),
      ];
    }

    return DashboardShell(
      user: user,
      selectedIndex: _selectedIndex,
      onItemSelected: _onNavigate,
      onRoleChanged: _onRoleChanged,
      child: pages[_selectedIndex < pages.length ? _selectedIndex : 0],
    );
  }
}
