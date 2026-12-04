// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'shared/profile_edit.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/auth/rbac_models.dart';
import '../../core/auth/rbac_service.dart';
import '../../core/session/app_session.dart';
import '../../core/auth/session_service.dart';
import 'models/user_profile.dart';
import 'navigation/dashboard_nav_item.dart';
import 'shell/dashboard_shell.dart';
import 'shared/staff_profile_page.dart';
import 'shared/list_preset.dart';
import 'shared/inactive_students_page.dart';
import '../../core/auth/auth_service.dart';
import '../../core/services/inactivity_service.dart';

// Master Admin Pages
import 'master_admin/pages/master_dashboard_page.dart';
import 'master_admin/pages/new_university_page.dart';
import 'master_admin/pages/manage_university_page.dart';
import 'admin/maintenance/maintenance_page.dart';
import 'admin/reports/reports_page.dart';
import 'shared/risk_zones_page.dart';
import 'shared/score_rules_page.dart';
import 'shared/dropout_widgets.dart';
import '../../core/services/dropout_service.dart';

// Admin Pages
import 'pages/admin_dashboard_page.dart';
import 'shared/courses_assessments_page.dart';
import 'shared/notification_target.dart';
import 'pages/admin_panel_dashboard_page.dart';
import 'pages/staff_home_page.dart';
import 'admin/manage_admins/manage_admins_page.dart';
import 'admin/user_management/user_management_page.dart';
import 'admin/role_management/role_management_page.dart';
import 'admin/academic_management/academic_management_page.dart';
import 'admin/sections/course_sections_page.dart';
import 'admin/audit_logs/audit_logs_page.dart';
import 'admin/mentor_information/mentor_information_page.dart';
import 'admin/settings/settings_page.dart';

// Mentor Pages
import 'mentor/pages/mentor_dashboard_page.dart';
import 'mentor/pages/my_students_page.dart';
import 'mentor/pages/schedule_meetings_page.dart';
import 'mentor/pages/counselling_sessions_page.dart';
import 'mentor/pages/meeting_history_page.dart';

// Coordinator Pages
import 'coordinator/pages/coordinator_dashboard_page.dart';
import 'coordinator/pages/mentor_management_page.dart';
import 'coordinator/pages/student_management_page.dart';
import 'coordinator/pages/mentor_assignments_page.dart';
import 'coordinator/pages/mentoring_activities_page.dart';
import 'coordinator/pages/counselling_overview_page.dart';

// Student Portal Pages
import '../student_portal/layout/student_portal_shell.dart';
import '../student_portal/pages/student_dashboard_page.dart';
import '../student_portal/pages/academic_progress_page.dart';
import '../student_portal/pages/my_mentor_page.dart';
import '../student_portal/pages/my_meetings_page.dart';
import '../student_portal/pages/counselling_page.dart';
import '../student_portal/pages/student_profile_page.dart';
import '../student_portal/data/student_portal_data.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;
  bool _ready = false;
  bool _checkedSession = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedSession) return;
    _checkedSession = true;

    // The role is loaded at login. After a page reload it is rebuilt from
    // the remembered Firebase login; without one, go back to the login page.
    if (AppSession().isSignedIn && RbacService().hasRole) {
      _ready = true;
    } else {
      SessionService().restore().then((restored) {
        if (!mounted) return;
        if (restored) {
          setState(() => _ready = true);
        } else {
          Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
        }
      });
    }
  }

  /// Sidebar labels from the last build, so pages can link to each other
  /// by name instead of by position (which differs between roles).
  List<String> _navLabels = const [];

  int _visit = 0;

  void _openPage(String label) {
    final index = _navLabels.indexOf(label);
    if (index < 0) return;
    // A new visit, so a page that is already open applies the new filters.
    _visit++;
    _onNavigate(index);
  }

  void _onNavigate(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const SkeletonScreen();
    }

    final rbac = RbacService();
    final role = rbac.currentRole;

    if (role.home == RoleHome.student) {
      return _buildStudentPortal();
    }

    final user = UserProfile(
      userId: AppSession().userId ?? role.id,
      fullName: AppSession().fullName,
      designation: role.name,
      role: role.name,
    );

    // Sidebar entries and pages are built together so their indexes match.
    final navItems = <DashboardNavItem>[];
    final pages = <Widget>[];
    void add(IconData icon, String label, Widget page) {
      navItems.add(DashboardNavItem(icon, label));
      pages.add(page);
    }

    // Home page (index 0). Custom positions get a shortcut page built from
    // the other entries, so it is filled in after the list is complete.
    final homeIndex = pages.length;
    add(Icons.dashboard_outlined, 'Dashboard', const SizedBox.shrink());

    if (rbac.can('universities', RbacAction.create)) {
      add(Icons.add_business_outlined, 'New University', const NewUniversityPage());
    }
    if (rbac.hasPermission('universities.manage')) {
      add(Icons.domain_outlined, 'Manage University', const ManageUniversityPage());
    }
    if (rbac.hasPermission('admin_panel.manage')) {
      add(Icons.manage_accounts_outlined, 'Manage Admins', const ManageAdminsPage());
    }
    if (rbac.can('users', RbacAction.view)) {
      add(Icons.people_outline, 'User Management', const UserManagementPage());
    }
    if (rbac.can('roles', RbacAction.view)) {
      add(Icons.admin_panel_settings_outlined, 'Positions & Roles', const RoleManagementPage());
    }
    if (rbac.can('academic', RbacAction.view)) {
      add(Icons.account_balance_outlined, 'Academic Management', const AcademicManagementPage());
    }
    if (rbac.can('assessments', RbacAction.view)) {
      add(Icons.rule_outlined, 'Courses & Assessments', const CoursesAssessmentsPage());
    }
    if (rbac.can('sections', RbacAction.view)) {
      add(Icons.menu_book_outlined, 'Course Sections', const CourseSectionsPage());
    }
    if (rbac.can('audit', RbacAction.view) || rbac.hasPermission('platform_audit.view')) {
      add(Icons.history_outlined, 'Audit Logs', const AuditLogsPage());
    }
    if (rbac.hasPermission('mentors.manage')) {
      add(Icons.badge_outlined, 'Teachers', const MentorManagementPage());
    } else if (rbac.can('mentors', RbacAction.view)) {
      add(Icons.menu_book_outlined, 'Mentor Information', const MentorInformationPage());
    }
    // User Management already lists students, so a separate student page is
    // only added for roles without it (coordinators, student administrators).
    if (rbac.can('students', RbacAction.view) && !rbac.can('users', RbacAction.view)) {
      add(Icons.school_outlined, 'Student Management', const StudentManagementPage());
    } else if (rbac.hasPermission('students.view_assigned')) {
      add(Icons.school_outlined, 'My Students', const MyStudentsPage());
    }
    if (rbac.hasPermission('assignments.manage')) {
      add(Icons.assignment_ind_outlined, 'Assign Students', const MentorAssignmentsPage());
    }
    if (rbac.hasPermission('meetings.manage')) {
      add(Icons.event_outlined, 'Schedule Meetings', const ScheduleMeetingsPage());
    }
    if (rbac.hasPermission('counselling.manage')) {
      add(Icons.question_answer_outlined, 'Counselling Sessions', const CounsellingSessionsPage());
    } else if (rbac.can('counselling', RbacAction.view)) {
      add(Icons.question_answer_outlined, 'Counselling Overview', const CounsellingOverviewPage());
    }
    if (rbac.hasPermission('activities.view')) {
      if (role.home == RoleHome.mentor) {
        add(Icons.history, 'Meeting History', const MeetingHistoryPage());
      } else {
        add(Icons.event_note_outlined, 'Mentoring Activities', const MentoringActivitiesPage());
      }
    }
    if (rbac.can('reports', RbacAction.view)) {
      add(Icons.bar_chart_outlined, 'Reports', const ReportsPage());
    }
    // Proctor, Department Heads and Coordinators set the risk zones.
    if (rbac.hasPermission('riskzones.manage')) {
      add(Icons.tune_outlined, 'Risk Zones', const RiskZonesPage());
    }
    // Mentee drop requests: the Department Head decides; coordinators and
    // the Proctor follow them up.
    if (DropoutService().canViewPage) {
      add(Icons.person_remove_outlined, 'Drop Requests', const DropoutRequestsPage());
      add(Icons.person_off_outlined, 'Inactive Students', const InactiveStudentsPage());
    }
    // The Proctor sets the mentoring score point table.
    if (rbac.hasRole && rbac.currentRole.id == RbacService.proctorId) {
      add(Icons.stars_outlined, 'Score Rules', const ScoreRulesPage());
    }
    // Anyone who logs or manages maintenance requests.
    if (rbac.can('maintenance', RbacAction.create) || rbac.can('maintenance', RbacAction.edit)) {
      add(Icons.build_circle_outlined, 'Maintenance Requests', const MaintenancePage());
    }
    if (rbac.hasPermission('settings.manage')) {
      add(Icons.settings_outlined, 'Settings', const SettingsPage());
    }

    _navLabels = navItems.map((n) => n.label).toList();
    DashboardNav.register(_openPage, _navLabels);
    pages[homeIndex] = WithProfileCompletion(child: _homePage(role.home, navItems));

    // Profile page as the final element (opened from the top-right ProfileButton, not the sidebar)
    pages.add(StaffProfilePage(user: user));

    String? headerTitle;
    String? headerSubtitle;
    if (_selectedIndex == 0) {
      headerTitle = 'Welcome back, ${user.fullName.split(' ').first}.';
      headerSubtitle = _homeSubtitle(role);
    }

    return DashboardShell(
      user: user,
      navItems: navItems,
      selectedIndex: _selectedIndex,
      onItemSelected: _onNavigate,
      onProfileTap: () => _onNavigate(pages.length - 1),
      title: headerTitle,
      subtitle: headerSubtitle,
      child: KeyedSubtree(key: ValueKey('$_selectedIndex|$_visit'), child: pages[_selectedIndex < pages.length ? _selectedIndex : 0]),
    );
  }

  Widget _homePage(RoleHome home, List<DashboardNavItem> navItems) {
    switch (home) {
      case RoleHome.master:
        return MasterDashboardPage(onOpen: _openPage);
      case RoleHome.universityAdmin:
        return AdminDashboardPage(onNavigate: _onNavigate);
      case RoleHome.adminPanel:
        return AdminPanelDashboardPage(onOpen: _openPage, availablePages: navItems.map((n) => n.label).toSet());
      case RoleHome.coordinator:
      case RoleHome.oversight:
        return CoordinatorDashboardPage(onOpen: _openPage, availablePages: navItems.map((n) => n.label).toSet());
      case RoleHome.mentor:
        return MentorDashboardPage(onNavigate: _onNavigate);
      case RoleHome.staff:
      case RoleHome.student:
        return StaffHomePage(modules: navItems, onNavigate: _onNavigate);
    }
  }

  String _homeSubtitle(RbacRole role) {
    switch (role.home) {
      case RoleHome.master:
        return 'Platform administration and global oversight.';
      case RoleHome.universityAdmin:
        return "Here's your university's mentoring overview.";
      case RoleHome.adminPanel:
        return '${role.name} • Admin Panel Workspace';
      case RoleHome.coordinator:
        return '${AppSession().departmentName ?? 'No department assigned'} • Department Coordinator';
      case RoleHome.oversight:
        return role.defaultDataScope == 'University'
            ? 'University-wide overview • ${role.name}'
            : '${AppSession().departmentName ?? 'No department assigned'} • ${role.name}';
      case RoleHome.mentor:
        return "Here's an overview of your assigned students and mentoring activities.";
      case RoleHome.staff:
      case RoleHome.student:
        return role.name;
    }
  }

  Widget _buildStudentPortal() {
    final List<Widget> studentPages = [
      StudentDashboardPage(onNavigate: _onNavigate),
      const AcademicProgressPage(),
      const MyMentorPage(),
      const MyMeetingsPage(),
      const CounsellingPage(),
      const StudentProfilePage(),
    ];

    // Notifications open these pages by name.
    _navLabels = NotificationTarget.studentPages;
    DashboardNav.register(_openPage, _navLabels);

    return StreamBuilder<StudentPortalData>(
      stream: _studentStream ??= StudentPortalData.stream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('${snapshot.error}'.replaceFirst('Bad state: ', ''), textAlign: TextAlign.center),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const SkeletonScreen();
        }
        // Dropped for being inactive: only the application to return.
        if (snapshot.data!.paused) {
          return StudiesPausedPage(onSignOut: () {
            AppSession().clear();
            RbacService().clear();
            AuthService().signOut();
            Navigator.of(context).pushReplacementNamed('/');
          });
        }
        // Opening the portal counts as activity.
        InactivityService().markSelf();
        final profile = snapshot.data!.profile;
        final details = [profile.studentId, profile.program, profile.semester].where((s) => s != '—').join(' • ');
        return StudentPortalScope(
          data: snapshot.data!,
          child: StudentPortalShell(
            selectedIndex: _selectedIndex,
            onItemSelected: _onNavigate,
            onProfileTap: () => _onNavigate(studentPages.length - 1),
            title: _selectedIndex == 0 ? 'Good day, ${profile.fullName.split(' ').first}.' : null,
            subtitle: _selectedIndex == 0 && details.isNotEmpty ? details : null,
            child: Column(children: [
              if (_selectedIndex == 0) ProfileCompletionCard(record: snapshot.data!.record, student: true),
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey('$_selectedIndex|$_visit'),
                  child: studentPages[_selectedIndex < studentPages.length ? _selectedIndex : 0],
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  /// Live data for the signed-in student, created once per dashboard.
  Stream<StudentPortalData>? _studentStream;
}
