// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';
import '../../mentor/widgets/student_detail_dialog.dart';
import '../../mentor/models/student_model.dart';
import '../data/coordinator_demo_data.dart';
import '../widgets/assign_mentor_dialog.dart';

class StudentManagementPage extends StatefulWidget {
  const StudentManagementPage({super.key});

  @override
  State<StudentManagementPage> createState() => _StudentManagementPageState();
}

class _StudentManagementPageState extends State<StudentManagementPage> {
  String _searchQuery = '';
  String? _selectedFilter; // 'Assigned', 'Unassigned'

  @override
  Widget build(BuildContext context) {
    final students = CoordinatorDemoData.students;
    final assigned = students.where((s) => s.assignedMentorName != null).length;
    final unassigned = students.where((s) => s.assignedMentorName == null).length;
    final attention = students.where((s) => s.performanceStatus == 'Requires Attention').length;

    final filtered = students.where((s) {
      final matchesSearch = _searchQuery.isEmpty ||
          s.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.studentId.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesAssignment = _selectedFilter == null ||
          (_selectedFilter == 'Assigned' && s.assignedMentorName != null) ||
          (_selectedFilter == 'Unassigned' && s.assignedMentorName == null);
      return matchesSearch && matchesAssignment;
    }).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('Student Management', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Department student directory and mentoring allocation monitoring.', style: Theme.of(context).textTheme.bodyMedium),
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
                  SummaryStatCard(title: 'Total Dept Students', value: '${students.length}', icon: Icons.school_outlined),
                  SummaryStatCard(title: 'Assigned Students', value: '$assigned', icon: Icons.assignment_ind_outlined),
                  SummaryStatCard(title: 'Unassigned Students', value: '$unassigned', icon: Icons.person_off_outlined),
                  SummaryStatCard(title: 'Requires Attention', value: '$attention', icon: Icons.warning_amber_rounded),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // Search & Filters
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search by student name or ID...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _selectedFilter,
                  decoration: InputDecoration(
                    hintText: 'Assignment Status',
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  items: ['All', 'Assigned', 'Unassigned'].map((f) {
                    return DropdownMenuItem(value: f == 'All' ? null : f, child: Text(f, style: const TextStyle(fontSize: 14)));
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedFilter = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Student Directory Table/Cards
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final student = filtered[index];
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.containerBorder),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.accent,
                      child: Text(student.fullName[0], style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(student.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              const SizedBox(width: 8),
                              Text('(${student.studentId})', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${student.program} • ${student.semester} • Batch: ${student.batch}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          student.assignedMentorName != null ? 'Mentor: ${student.assignedMentorName}' : 'Unassigned',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: student.assignedMentorName != null ? AppColors.textPrimary : Colors.amber.shade900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: () {
                                final stModel = StudentModel(
                                  studentId: student.studentId,
                                  fullName: student.fullName,
                                  department: 'Computer Science',
                                  program: student.program,
                                  batch: student.batch,
                                  semester: student.semester,
                                  academicStatus: student.academicStatus,
                                  performanceCategory: student.performanceStatus,
                                  email: student.email,
                                  phone: student.phone,
                                );
                                showDialog(context: context, builder: (_) => StudentDetailDialog(student: stModel));
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Profile', style: TextStyle(fontSize: 12)),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                showDialog(context: context, builder: (_) => AssignMentorDialog(preselectedStudent: student));
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: AppColors.textPrimary,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text(student.assignedMentorName != null ? 'Reassign' : 'Assign', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ],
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
