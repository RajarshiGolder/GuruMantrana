// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/models/attention.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/empty_state.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/no_department_notice.dart';
import '../../shared/summary_stat_card.dart';

/// Department Coordinator home: live numbers for the coordinator's
/// department — teachers, students, mentor assignments and counselling.
class CoordinatorDashboardPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;

  const CoordinatorDashboardPage({super.key, required this.onNavigate});

  @override
  State<CoordinatorDashboardPage> createState() => _CoordinatorDashboardPageState();
}

class _CoordinatorDashboardPageState extends State<CoordinatorDashboardPage> {
  // Sidebar positions for a coordinator (see DashboardPage): 1 Course
  // Sections, 2 Teachers, 3 Student Management, 4 Assign Students,
  // 5 Mentoring Activities.
  static const _navTeachers = 2;
  static const _navStudents = 3;
  static const _navAssign = 4;
  static const _navActivities = 5;

  final _teachers = UniversityAdminService().streamMentors();
  final _students = UniversityAdminService().streamStudents();
  final _requests = MentoringService().streamRequests();

  @override
  Widget build(BuildContext context) {
    if (UniversityAdminService().isMissingDepartment) return const NoDepartmentNotice();
    return StreamBuilder<QuerySnapshot>(
      stream: _teachers,
      builder: (context, teacherSnap) => StreamBuilder<QuerySnapshot>(
        stream: _students,
        builder: (context, studentSnap) => LiveList<CounsellingRequest>(
          stream: _requests,
          builder: (context, requests) {
            if (teacherSnap.hasError || studentSnap.hasError) {
              return Text('Could not load: ${teacherSnap.error ?? studentSnap.error}', style: const TextStyle(color: Colors.red));
            }
            if (!teacherSnap.hasData || !studentSnap.hasData) {
              return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
            }
            final teachers = teacherSnap.data!.docs.map((d) => d.data() as Map<String, dynamic>).toList();
            final teacherIds = teacherSnap.data!.docs.map((d) => d.id).toList();
            final students = studentSnap.data!.docs.map((d) => d.data() as Map<String, dynamic>).toList();
            return _build(context, teachers, teacherIds, students, requests);
          },
        ),
      ),
    );
  }

  Widget _build(
    BuildContext context,
    List<Map<String, dynamic>> teachers,
    List<String> teacherIds,
    List<Map<String, dynamic>> students,
    List<CounsellingRequest> requests,
  ) {
    final assigned = students.where((s) => s['assignedMentorId'] != null).length;
    final unassigned = students.length - assigned;
    final serious = students.where((s) => effectiveAttentionLevel(s) == AttentionLevel.serious).length;
    final warning = students.where((s) => effectiveAttentionLevel(s) == AttentionLevel.warning).length;
    final pending = requests.where((r) => r.isPending).length;

    final menteeCounts = <String, int>{};
    for (final s in students) {
      final id = s['assignedMentorId'] as String?;
      if (id != null) menteeCounts[id] = (menteeCounts[id] ?? 0) + 1;
    }
    final statusCounts = <String, int>{};
    for (final s in students) {
      final status = (s['studentStatus'] as String?) ?? 'Active';
      statusCounts[status] = (statusCounts[status] ?? 0) + 1;
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth >= 1024 ? 3 : (constraints.maxWidth >= 600 ? 2 : 1);
              return GridView.count(
                crossAxisCount: count,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 2.2,
                children: [
                  SummaryStatCard(title: 'Teachers', value: '${teachers.length}', icon: Icons.badge_outlined),
                  SummaryStatCard(title: 'Students', value: '${students.length}', icon: Icons.school_outlined),
                  SummaryStatCard(title: 'Assigned to a Mentor', value: '$assigned', icon: Icons.assignment_ind_outlined),
                  SummaryStatCard(title: 'Without a Mentor', value: '$unassigned', icon: Icons.person_off_outlined),
                  SummaryStatCard(title: 'Counselling Awaiting Mentor', value: '$pending', icon: Icons.pending_actions_outlined),
                  SummaryStatCard(title: 'Attention: Serious (<40%) / Warning (<60%)', value: '$serious / $warning', icon: Icons.warning_amber_rounded),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          if (unassigned > 0) ...[_unassignedBanner(unassigned), const SizedBox(height: 24)],
          _quickActions(),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final teacherCard = _teacherCard(teachers, teacherIds, menteeCounts);
              final statusCard = _statusCard(statusCounts, students.length);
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
          cardAction('Assign Now', () => widget.onNavigate(_navAssign), primary: true),
        ],
      ),
    );
  }

  Widget _quickActions() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _ActionChip(icon: Icons.badge_outlined, label: 'Teachers', onTap: () => widget.onNavigate(_navTeachers)),
        _ActionChip(icon: Icons.school_outlined, label: 'Students', onTap: () => widget.onNavigate(_navStudents)),
        _ActionChip(icon: Icons.assignment_ind_outlined, label: 'Assign Mentors', onTap: () => widget.onNavigate(_navAssign)),
        _ActionChip(icon: Icons.question_answer_outlined, label: 'Mentoring Activities', onTap: () => widget.onNavigate(_navActivities)),
      ],
    );
  }

  Widget _card({required String title, required VoidCallback onViewAll, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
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
      onViewAll: () => widget.onNavigate(_navTeachers),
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
      onViewAll: () => widget.onNavigate(_navStudents),
      child: total == 0
          ? const EmptyState(icon: Icons.school_outlined, message: 'No students in your department yet.')
          : Column(
              children: [
                for (final e in entries) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(e.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                      Text('${e.value} student(s)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colorFor(e.key))),
                    ],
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
