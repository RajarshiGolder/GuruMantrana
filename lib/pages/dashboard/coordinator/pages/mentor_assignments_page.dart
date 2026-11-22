// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';
import '../data/coordinator_demo_data.dart';
import '../widgets/assign_mentor_dialog.dart';

class MentorAssignmentsPage extends StatefulWidget {
  const MentorAssignmentsPage({super.key});

  @override
  State<MentorAssignmentsPage> createState() => _MentorAssignmentsPageState();
}

class _MentorAssignmentsPageState extends State<MentorAssignmentsPage> {
  void _openAssignDialog() {
    showDialog(
      context: context,
      builder: (_) => const AssignMentorDialog(),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final mentors = CoordinatorDemoData.mentors;
    final students = CoordinatorDemoData.students;
    final assignedCount = students.where((s) => s.assignedMentorName != null).length;
    final unassignedCount = students.where((s) => s.assignedMentorName == null).length;
    final history = CoordinatorDemoData.history;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Action Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mentor Assignments', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Text('Manage and monitor student–mentor assignments within Computer Science.', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: _openAssignDialog,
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
          const SizedBox(height: 32),

          // Summary Stats
          LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 1.8,
                children: [
                  SummaryStatCard(title: 'Total Assigned', value: '$assignedCount', icon: Icons.assignment_ind_outlined),
                  SummaryStatCard(title: 'Unassigned Students', value: '$unassignedCount', icon: Icons.person_off_outlined),
                  SummaryStatCard(title: 'Active Mentors', value: '${mentors.length}', icon: Icons.people_outline),
                  const SummaryStatCard(title: 'Capacity Utilized', value: '75%', icon: Icons.pie_chart_outline),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // Mentor Capacity Allocation Overview
          const Text('Mentor Capacity Allocation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: mentors.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final mentor = mentors[index];
                final double percent = mentor.maxCapacity == 0 ? 0 : mentor.assignedStudentCount / mentor.maxCapacity;
                final bool isFull = mentor.assignedStudentCount >= mentor.maxCapacity;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(mentor.fullName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        Text(
                          '${mentor.assignedStudentCount} / ${mentor.maxCapacity} Students (${(percent * 100).toInt()}%)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isFull ? Colors.red : AppColors.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: percent,
                      backgroundColor: AppColors.border,
                      color: isFull ? Colors.red : AppColors.accent,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 32),

          // Reassignment History
          const Text('Assignment History & Reallocations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: history.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final record = history[index];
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
                          Text('${record.studentName} (${record.studentId})', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text('From: ${record.previousMentor} ➔ To: ${record.newMentor}', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                          Text('Reason: ${record.reason}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Text(
                      '${record.assignmentDate.day}/${record.assignmentDate.month}/${record.assignmentDate.year}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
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
