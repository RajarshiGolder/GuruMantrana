// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/services/insights_service.dart';
import '../../../../core/models/student_counts.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../shared/empty_state.dart';
import '../widgets/insights_panel.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/no_department_notice.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';

/// Department Coordinator home: live numbers for the coordinator's
/// department — teachers, students, mentor assignments and counselling.
class CoordinatorDashboardPage extends StatefulWidget {
  /// Opens a sidebar page by its label.
  final ValueChanged<String> onOpen;

  /// Labels of the pages this user has, so missing ones are not offered.
  final Set<String> availablePages;

  const CoordinatorDashboardPage({super.key, required this.onOpen, this.availablePages = const {}});

  @override
  State<CoordinatorDashboardPage> createState() => _CoordinatorDashboardPageState();
}

class _CoordinatorDashboardPageState extends State<CoordinatorDashboardPage> {
  // Sidebar pages this home links to (by label).
  String get _teachersPage => widget.availablePages.contains('Teachers') ? 'Teachers' : 'Mentor Information';
  static const _studentsPage = 'Student Management';
  static const _assignPage = 'Assign Students';
  static const _activitiesPage = 'Mentoring Activities';
  bool _has(String page) => widget.availablePages.contains(page);

  final _teachers = UniversityAdminService().streamMentors();
  final _requests = MentoringService().streamRequests();

  /// Student numbers are counted on the server instead of loading every
  /// student (about one read per 1,000 students per number).
  final _counts = UniversityAdminService().studentCounts();
  late final _departments = UniversityAdminService().streamDepartments();

  @override
  void initState() {
    super.initState();
    // The Head's charts start loading now, not after the page has drawn.
    if (!UniversityAdminService().isMissingDepartment && RbacService().hasRole && RbacService().currentRole.id == RbacService.deptHeadId) {
      InsightsService().load().ignore();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (UniversityAdminService().isMissingDepartment) return const NoDepartmentNotice();
    return StreamBuilder<QuerySnapshot>(
      stream: _teachers,
      builder: (context, teacherSnap) => FutureBuilder<StudentCounts?>(
        // The numbers come in when they are ready: their cards pulse until then.
        future: _counts,
        builder: (context, countSnap) => LiveList<CounsellingRequest>(
          skeleton: const SkeletonPage(cards: 6),
          stream: _requests,
          builder: (context, requests) {
            if (teacherSnap.hasError) {
              return Text('Could not load: ${teacherSnap.error}', style: const TextStyle(color: Colors.red));
            }
            if (!teacherSnap.hasData) {
              return const SkeletonPage(cards: 6);
            }
            final counts = countSnap.data;
            if (counts == null && countSnap.connectionState == ConnectionState.done) {
              return const Text('Could not count the students right now. Try again in a minute.', style: TextStyle(color: Colors.red));
            }
            final teachers = teacherSnap.data!.docs.map((d) => d.data() as Map<String, dynamic>).toList();
            final teacherIds = teacherSnap.data!.docs.map((d) => d.id).toList();
            return _build(context, teachers, teacherIds, counts, requests);
          },
        ),
      ),
    );
  }

  Widget _build(
    BuildContext context,
    List<Map<String, dynamic>> teachers,
    List<String> teacherIds,
    StudentCounts? counts,
    List<CounsellingRequest> requests,
  ) {
    final pending = requests.where((r) => r.isPending).length;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatCardGrid(
            maxColumns: 5,
            children: [
              SummaryStatCard(title: 'Teachers', value: '${teachers.length}', icon: Icons.badge_outlined, onTap: DashboardNav.tap([_teachersPage])),
              SummaryStatCard(title: 'Students', value: counts == null ? SummaryStatCard.loading : '${counts.total}', icon: Icons.school_outlined, onTap: DashboardNav.students()),
              SummaryStatCard(title: 'Assigned to a Mentor', value: counts == null ? SummaryStatCard.loading : '${counts.assigned}', icon: Icons.assignment_ind_outlined, onTap: DashboardNav.students({PresetKey.mentor: PresetKey.assigned})),
              SummaryStatCard(title: 'Without a Mentor', value: counts == null ? SummaryStatCard.loading : '${counts.unassigned}', icon: Icons.person_off_outlined, onTap: DashboardNav.students({PresetKey.mentor: PresetKey.unassigned})),
              SummaryStatCard(title: 'Counselling Awaiting Mentor', value: '$pending', icon: Icons.pending_actions_outlined, onTap: DashboardNav.tap(const ['Mentoring Activities', 'Counselling Overview'], {PresetKey.status: CounsellingStatus.pending})),
            ],
          ),
          const SizedBox(height: 20),
          // Warning cards on their own, for the Proctor (whole university),
          // Department Head and Coordinator (their department).
          if (counts == null)
            const SkeletonCards(count: 3)
          else
          RiskStatCards(
            serious: counts.serious,
            high: counts.high,
            moderate: counts.moderate,
            scope: UniversityAdminService().scopeDepartmentId == null
                ? 'Across the university'
                : (AppSession().departmentName?.isNotEmpty == true ? AppSession().departmentName! : 'Your department'),
            onLevel: DashboardNav.students() == null ? null : (level) => DashboardNav.students({PresetKey.risk: PresetKey.level(level)})!(),
          ),
          const SizedBox(height: 24),
          if (counts != null && counts.unassigned > 0) ...[_unassignedBanner(counts.unassigned), const SizedBox(height: 24)],
          _quickActions(),
          const SizedBox(height: 24),
          // Charts for the Department Head.
          if (RbacService().hasRole && RbacService().currentRole.id == RbacService.deptHeadId) ...[
            const InsightsPanel(),
            const SizedBox(height: 24),
          ],
          // University-wide roles (Proctor) also see every department side by side.
          if (UniversityAdminService().scopeDepartmentId == null) ...[
            _departmentCard(teachers, requests),
            const SizedBox(height: 24),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final teacherCard = FutureBuilder<Map<String, int>>(
                future: UniversityAdminService().menteeCounts(teacherIds),
                builder: (context, m) => !m.hasData && !m.hasError
                    ? _card(title: 'Teachers & Mentee Load', onViewAll: () => widget.onOpen(_teachersPage), child: const SkeletonList(cards: false))
                    : _teacherCard(teachers, teacherIds, m.data ?? const {}),
              );
              final statusCard = counts == null ? const SkeletonCharts(count: 1) : _statusCard(counts.byStatus, counts.total);
              if (constraints.maxWidth < 1024) {
                return Column(children: [teacherCard, const SizedBox(height: 24), statusCard]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: teacherCard),
                  const SizedBox(width: 24),
                  Expanded(flex: 4, child: statusCard),
                ],
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  /// One row per department: students, mentor coverage, attention and open
  /// counselling, for roles that see the whole university. Each row's
  /// student numbers are counted on the server.
  Widget _departmentCard(List<Map<String, dynamic>> teachers, List<CounsellingRequest> requests) {
    return _card(
      title: 'By Department',
      onViewAll: () => widget.onOpen(_has('Reports') ? 'Reports' : _studentsPage),
      child: StreamBuilder<QuerySnapshot>(
        stream: _departments,
        builder: (context, deptSnap) {
          if (!deptSnap.hasData) return const SkeletonLines();
          final depts = deptSnap.data!.docs.toList()
            ..sort((a, b) => '${(a.data() as Map)['name']}'.compareTo('${(b.data() as Map)['name']}'));
          if (depts.isEmpty) {
            return const EmptyState(icon: Icons.account_balance_outlined, message: 'No departments yet.');
          }
          return Table(
            columnWidths: const {0: FlexColumnWidth(3)},
            border: const TableBorder(horizontalInside: BorderSide(color: AppColors.border)),
            children: [
              TableRow(
                children: [
                  for (final h in ['Department', 'Students', 'Teachers', 'No mentor', 'Serious', 'High', 'Moderate', 'Open counselling'])
                    Padding(padding: const EdgeInsets.all(8), child: Text(h, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                ],
              ),
              for (final d in depts)
                () {
                  final name = '${(d.data() as Map)['name'] ?? d.id}';
                  final open = requests.where((r) => r.isPending && r.departmentId == d.id).length;
                  final teacherCount = teachers.where((t) => t['departmentId'] == d.id).length;
                  Widget cell(String t) => Padding(padding: const EdgeInsets.all(8), child: Text(t, style: const TextStyle(fontSize: 13)));
                  return TableRow(children: [
                    InkWell(
                      onTap: DashboardNav.students({PresetKey.department: name}),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(name, style: const TextStyle(fontSize: 13, decoration: TextDecoration.underline)),
                      ),
                    ),
                    for (var i = 0; i < 6; i++)
                      FutureBuilder<StudentCounts?>(
                        future: UniversityAdminService().studentCounts(departmentId: d.id),
                        builder: (context, c) {
                          final n = c.data;
                          if (n == null && c.connectionState != ConnectionState.done) {
                            return const Padding(padding: EdgeInsets.all(8), child: SkeletonLines(lines: 1));
                          }
                          if (n == null) return cell('—');
                          return cell([
                            '${n.total}',
                            '$teacherCount',
                            '${n.unassigned}',
                            '${n.serious}',
                            '${n.high}',
                            '${n.moderate}',
                          ][i]);
                        },
                      ),
                    cell('$open'),
                  ]);
                }(),
            ],
          );
        },
      ),
    );
  }

  Widget _unassignedBanner(int count) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.amber.shade900, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              '$count student(s) have no mentor yet. Assign them so they get ongoing guidance.',
              style: TextStyle(fontWeight: FontWeight.w600, color: Colors.amber.shade900, fontSize: 14),
            ),
          ),
          if (_has(_assignPage)) cardAction('Assign Now', () => widget.onOpen(_assignPage), primary: true),
        ],
      ),
    );
  }

  Widget _quickActions() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        if (_has(_teachersPage)) _ActionChip(icon: Icons.badge_outlined, label: 'Teachers', onTap: () => widget.onOpen(_teachersPage)),
        if (_has(_studentsPage)) _ActionChip(icon: Icons.school_outlined, label: 'Students', onTap: () => widget.onOpen(_studentsPage)),
        if (_has(_assignPage)) _ActionChip(icon: Icons.assignment_ind_outlined, label: 'Assign Mentors', onTap: () => widget.onOpen(_assignPage)),
        if (_has(_activitiesPage)) _ActionChip(icon: Icons.question_answer_outlined, label: 'Mentoring Activities', onTap: () => widget.onOpen(_activitiesPage)),
        if (_has('Reports')) _ActionChip(icon: Icons.bar_chart_outlined, label: 'Reports', onTap: () => widget.onOpen('Reports')),
      ],
    );
  }

  Widget _card({required String title, required VoidCallback onViewAll, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
              TextButton(onPressed: onViewAll, child: const Text('View All')),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _teacherCard(List<Map<String, dynamic>> teachers, List<String> ids, Map<String, int> menteeCounts) {
    return _card(
      title: 'Teachers & Mentee Load',
      onViewAll: () => widget.onOpen(_teachersPage),
      child: teachers.isEmpty
          ? const EmptyState(icon: Icons.people_outline, message: 'No teachers in your department yet.')
          : Column(
              children: [
                for (var i = 0; i < teachers.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.accent,
                          child: Text('${teachers[i]['fullName'] ?? '?'}'[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${teachers[i]['fullName']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              Text('${teachers[i]['designation'] ?? 'Teacher'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Text('${menteeCounts[ids[i]] ?? 0} mentee(s)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _statusCard(Map<String, int> counts, int total) {
    final entries = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    Color colorFor(String status) => switch (status) {
          'Active' => Colors.green,
          'Requires Attention' => Colors.red,
          _ => Colors.orange,
        };
    return _card(
      title: 'Students by Status',
      onViewAll: () => widget.onOpen(_studentsPage),
      child: total == 0
          ? const EmptyState(icon: Icons.school_outlined, message: 'No students in your department yet.')
          : Column(
              children: [
                for (final e in entries) ...[
                  InkWell(
                    onTap: DashboardNav.students({PresetKey.status: e.key}),
                    child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Text(e.key, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
                      Text('${e.value} student(s)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colorFor(e.key))),
                    ],
                  ),
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: e.value / total,
                    backgroundColor: AppColors.border,
                    color: colorFor(e.key),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionChip({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.textPrimary),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
