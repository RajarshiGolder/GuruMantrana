// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';
import '../data/coordinator_demo_data.dart';
import '../widgets/assign_mentor_dialog.dart';

class CoordinatorDashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const CoordinatorDashboardPage({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final mentors = CoordinatorDemoData.mentors;
    final students = CoordinatorDemoData.students;
    final assignedStudents = students.where((s) => s.assignedMentorName != null).length;
    final unassignedStudents = students.where((s) => s.assignedMentorName == null).length;
    final attentionStudents = students.where((s) => s.performanceStatus == 'Requires Attention').length;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Welcome Section
          Text(
            'Welcome back, Coordinator.',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            "Computer Science Department • Mentoring Overview",
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 32),

          // 2. Summary Statistics (6 Cards Grid)
          LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = constraints.maxWidth >= 1024 ? 3 : (constraints.maxWidth >= 600 ? 2 : 1);
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 2.0,
                children: [
                  SummaryStatCard(title: 'Total Mentors', value: '${mentors.length}', icon: Icons.badge_outlined),
                  SummaryStatCard(title: 'Total Students', value: '${students.length}', icon: Icons.school_outlined),
                  SummaryStatCard(title: 'Assigned Students', value: '$assignedStudents', icon: Icons.assignment_ind_outlined),
                  SummaryStatCard(title: 'Unassigned Students', value: '$unassignedStudents', icon: Icons.person_off_outlined),
                  const SummaryStatCard(title: 'Pending Follow-ups', value: '2', icon: Icons.pending_actions_outlined),
                  SummaryStatCard(title: 'Requires Attention', value: '$attentionStudents', icon: Icons.warning_amber_rounded),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // 3. Main Dashboard Layout (Responsive Columns)
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 1024;

              if (isDesktop) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        children: [
                          _buildUnassignedAlertCard(context, unassignedStudents),
                          const SizedBox(height: 32),
                          _buildMentorOverviewCard(context, mentors),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          _buildQuickActionsCard(context),
                          const SizedBox(height: 32),
                          _buildStudentCategoryBreakdownCard(context, students),
                        ],
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  _buildQuickActionsCard(context),
                  const SizedBox(height: 32),
                  _buildUnassignedAlertCard(context, unassignedStudents),
                  const SizedBox(height: 32),
                  _buildMentorOverviewCard(context, mentors),
                  const SizedBox(height: 32),
                  _buildStudentCategoryBreakdownCard(context, students),
                ],
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  // --- Quick Actions Widget ---
  Widget _buildQuickActionsCard(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Department Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _ActionChip(
              icon: Icons.assignment_ind_outlined,
              label: 'Assign Mentor',
              onTap: () {
                showDialog(context: context, builder: (_) => const AssignMentorDialog());
              },
            ),
            _ActionChip(
              icon: Icons.people_outline,
              label: 'View Mentors',
              onTap: () => onNavigate(1),
            ),
            _ActionChip(
              icon: Icons.school_outlined,
              label: 'View Students',
              onTap: () => onNavigate(2),
            ),
            _ActionChip(
              icon: Icons.analytics_outlined,
              label: 'Department Reports',
              onTap: () => onNavigate(6),
            ),
          ],
        ),
      ],
    );
  }

  // --- Unassigned Alert Banner ---
  Widget _buildUnassignedAlertCard(BuildContext context, int unassignedCount) {
    if (unassignedCount == 0) return const SizedBox.shrink();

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$unassignedCount Student(s) Awaiting Mentor Assignment',
                  style: TextStyle(fontWeight: FontWeight.w700, color: Colors.amber.shade900, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  'Assign these students to an active department mentor to ensure ongoing academic guidance.',
                  style: TextStyle(color: Colors.amber.shade900, fontSize: 13),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => onNavigate(3), // Navigate to Mentor Assignments
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.textPrimary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Assign Now', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // --- Mentor Overview Card ---
  Widget _buildMentorOverviewCard(BuildContext context, List mentors) {
    return Container(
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
              const Text('Department Mentors Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              TextButton(
                onPressed: () => onNavigate(1),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: mentors.length,
            separatorBuilder: (context, index) => const Divider(height: 20),
            itemBuilder: (context, index) {
              final mentor = mentors[index];
              final isAtCapacity = mentor.assignedStudentCount >= mentor.maxCapacity;

              return Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.accent,
                    child: Text(mentor.fullName[0], style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(mentor.fullName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        Text(mentor.designation, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${mentor.assignedStudentCount}/${mentor.maxCapacity} Assigned',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isAtCapacity ? Colors.red : AppColors.textPrimary,
                        ),
                      ),
                      Text(mentor.availability, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // --- Student Category Breakdown Card ---
  Widget _buildStudentCategoryBreakdownCard(BuildContext context, List students) {
    final well = students.where((s) => s.performanceStatus == 'Performing Well').length;
    final monitoring = students.where((s) => s.performanceStatus == 'Needs Monitoring').length;
    final attention = students.where((s) => s.performanceStatus == 'Requires Attention').length;

    return Container(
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
              const Text('Student Academic Health', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              TextButton(
                onPressed: () => onNavigate(2),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildCategoryBar('Performing Well', well, students.length, Colors.green),
          const SizedBox(height: 14),
          _buildCategoryBar('Needs Monitoring', monitoring, students.length, Colors.orange),
          const SizedBox(height: 14),
          _buildCategoryBar('Requires Attention', attention, students.length, Colors.red),
        ],
      ),
    );
  }

  Widget _buildCategoryBar(String label, int count, int total, Color color) {
    final double percent = total == 0 ? 0 : count / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            Text('$count Students', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: percent,
          backgroundColor: AppColors.border,
          color: color,
          minHeight: 6,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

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
