// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/filterable_list.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/models/student_counts.dart';
import '../../../../core/session/app_session.dart';
import '../../shared/empty_state.dart';
import '../../shared/no_department_notice.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';
import '../widgets/assign_students_dialog.dart';

/// Live overview of mentor assignments in the user's scope: counts, how many
/// students each mentor has, and the assignment history.
class MentorAssignmentsPage extends StatelessWidget {
  const MentorAssignmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = UniversityAdminService();
    final canAssign = RbacService().can('assignments', RbacAction.create);
    final dept = AppSession().departmentName;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 16,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mentor Assignments', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    dept == null ? 'Manage and monitor student–mentor assignments.' : 'Student–mentor assignments in $dept.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              if (canAssign && !service.isMissingDepartment)
                ElevatedButton.icon(
                  onPressed: () => showDialog(context: context, builder: (_) => const AssignStudentsDialog()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  ),
                  icon: const Icon(Icons.assignment_ind_outlined, size: 18),
                  label: const Text('Assign Mentor', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          if (service.isMissingDepartment) ...[
            const SizedBox(height: 16),
            const NoDepartmentNotice(),
          ],
          const SizedBox(height: 32),
          StreamBuilder<QuerySnapshot>(
            stream: service.streamMentors(),
            builder: (context, mentorSnap) {
              // Totals and each mentor's load are counted on the server.
              return FutureBuilder<List<Object?>>(
                future: mentorSnap.hasData
                    ? Future.wait<Object?>([service.studentCounts(), service.menteeCounts([for (final m in mentorSnap.data!.docs) m.id])])
                    : null,
                builder: (context, studentSnap) {
                  if (mentorSnap.hasError || studentSnap.hasError) {
                    return Text('Error loading assignments: ${mentorSnap.error ?? studentSnap.error}', style: const TextStyle(color: Colors.red));
                  }
                  if (!mentorSnap.hasData || !studentSnap.hasData) {
                    return const SkeletonPage();
                  }

                  final mentors = mentorSnap.data!.docs;
                  final counts = studentSnap.data![0] as StudentCounts?;
                  final loads = studentSnap.data![1] as Map<String, int>;
                  final assigned = counts?.assigned ?? 0;
                  final unassigned = counts?.unassigned ?? 0;
                  final maxLoad = loads.values.fold<int>(0, (a, b) => a > b ? a : b);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final count = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                          return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: count, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                            children: [
                              SummaryStatCard(title: 'Assigned Students', value: '$assigned', icon: Icons.assignment_ind_outlined, onTap: DashboardNav.students({PresetKey.mentor: PresetKey.assigned})),
                              SummaryStatCard(title: 'Unassigned Students', value: '$unassigned', icon: Icons.person_off_outlined, onTap: DashboardNav.students({PresetKey.mentor: PresetKey.unassigned})),
                              SummaryStatCard(title: 'Mentors', value: '${mentors.length}', icon: Icons.people_outline, onTap: DashboardNav.tap(const ['Teachers', 'Mentor Information'])),
                              SummaryStatCard(
                                title: 'Avg. Students per Mentor',
                                value: mentors.isEmpty ? '0' : (assigned / mentors.length).toStringAsFixed(1),
                                icon: Icons.pie_chart_outline, onTap: DashboardNav.tap(const ['Teachers', 'Mentor Information']),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 32),
                      const Text('Mentor Load', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.inputBackground,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.containerBorder),
                        ),
                        child: mentors.isEmpty
                            ? const EmptyState(icon: Icons.people_outline, message: 'No mentors yet. Add teachers on the Mentors page.')
                            : FilterableList<QueryDocumentSnapshot>(
                                items: mentors,
                                searchHint: 'Search mentor',
                                searchText: (m) => '${(m.data() as Map)['fullName'] ?? ''} ${(m.data() as Map)['employeeId'] ?? ''}',
                                filters: [
                                  ListFilter('Load', (m) => (loads[m.id] ?? 0) == 0 ? 'No mentees' : 'Has mentees'),
                                  ListFilter('Designation', (m) => '${(m.data() as Map)['designation'] ?? ''}'),
                                ],
                                sorts: [
                                  ListSort('Most mentees', (m) => loads[m.id] ?? 0, descending: true),
                                  ListSort('Name', (m) => (m.data() as Map)['fullName'] as String?),
                                ],
                                builder: (context, shown) => Column(
                                  children: [
                                    for (final m in shown) ...[
                                      _MentorLoadRow(
                                        name: ((m.data() as Map<String, dynamic>)['fullName'] as String?) ?? 'Unknown',
                                        count: loads[m.id] ?? 0,
                                        max: maxLoad,
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                  ],
                                ),
                              ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 32),
          const Text('Assignment History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: service.streamAssignmentHistory(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Error loading history: ${snapshot.error}', style: const TextStyle(color: Colors.red));
              }
              if (!snapshot.hasData) {
                return const SkeletonList();
              }
              final records = snapshot.data!.docs.map((d) => d.data() as Map<String, dynamic>).toList()
                ..sort((a, b) {
                  final ta = a['createdAt'] as Timestamp?;
                  final tb = b['createdAt'] as Timestamp?;
                  if (ta == null || tb == null) return ta == null ? -1 : 1;
                  return tb.compareTo(ta);
                });
              if (records.isEmpty) {
                return const EmptyState(icon: Icons.history, message: 'No assignments made yet.');
              }
              return FilterableList<Map<String, dynamic>>(
                items: records,
                searchHint: 'Search student, mentor or remarks',
                searchText: (r) => '${r['studentName']} ${r['studentId']} ${r['mentorName']} ${r['previousMentorName'] ?? ''} ${r['remarks'] ?? ''}',
                filters: [
                  ListFilter('Mentor', (r) => '${r['mentorName'] ?? ''}'),
                  ListFilter('Assigned by', (r) => '${r['assignedBy'] ?? ''}'),
                ],
                sorts: [
                  ListSort('Newest first', (r) => (r['createdAt'] as Timestamp?)?.toDate(), descending: true),
                  ListSort('Student', (r) => r['studentName'] as String?),
                  ListSort('Mentor', (r) => r['mentorName'] as String?),
                ],
                builder: (context, shown) => Column(
                  children: [
                    for (final r in shown.take(100)) ...[
                      _HistoryTile(record: r),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _MentorLoadRow extends StatelessWidget {
  final String name;
  final int count;
  final int max;

  const _MentorLoadRow({required this.name, required this.count, required this.max});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis)),
            Text('$count student${count == 1 ? '' : 's'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: max == 0 ? 0 : count / max,
          backgroundColor: AppColors.border,
          color: AppColors.accent,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final Map<String, dynamic> record;

  const _HistoryTile({required this.record});

  @override
  Widget build(BuildContext context) {
    final date = (record['createdAt'] as Timestamp?)?.toDate();
    final previous = record['previousMentorName'] as String?;
    final remarks = (record['remarks'] as String?) ?? '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.history, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${record['studentName'] ?? 'Student'} (${record['studentId'] ?? '-'})', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  previous == null ? 'Assigned to ${record['mentorName']}' : 'From: $previous ➔ To: ${record['mentorName']}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                ),
                if (remarks.isNotEmpty) Text('Reason: $remarks', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                if (record['assignedBy'] != null)
                  Text('By: ${record['assignedBy']}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (date != null)
            Text('${date.day}/${date.month}/${date.year}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
