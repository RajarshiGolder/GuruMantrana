// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_data_service.dart';
import '../models/student_model.dart';

class StudentDetailDialog extends StatelessWidget {
  final StudentModel student;

  const StudentDetailDialog({
    super.key,
    required this.student,
  });

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double dialogWidth = screenSize.width > 700 ? 620 : screenSize.width * 0.95;
    final complaints = UniversityDataService().getTeacherComplaints().where((c) => c.studentId == student.studentId).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        width: dialogWidth,
        constraints: const BoxConstraints(maxHeight: 680),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.accent,
                      child: Text(
                        student.fullName[0],
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        ),
                        Text(
                          '${student.studentId} • ${student.program}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  splashRadius: 24,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            
            // Content
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Warning Alert Banner if attention required
                    if (student.performanceCategory == 'Requires Attention' || student.attentionReason != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.amber.shade900),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Attention Required',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: Colors.amber.shade900, fontSize: 13),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    student.attentionReason ?? 'Academic status requires review.',
                                    style: TextStyle(color: Colors.amber.shade900, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    _buildSectionHeader('1. Personal & Contact Information'),
                    _buildInfoGrid([
                      _buildInfoTile('Email', student.email ?? 'N/A'),
                      _buildInfoTile('Phone', student.phone ?? 'N/A'),
                      _buildInfoTile('Status', student.academicStatus),
                    ]),
                    const SizedBox(height: 20),

                    _buildSectionHeader('2. Academic Information'),
                    _buildInfoGrid([
                      _buildInfoTile('Department', student.department),
                      _buildInfoTile('Program', student.program),
                      _buildInfoTile('Batch', student.batch),
                      _buildInfoTile('Semester', student.semester),
                      _buildInfoTile('Current GPA', student.gpa ?? '--'),
                      _buildInfoTile('Category', student.performanceCategory),
                    ]),
                    const SizedBox(height: 20),

                    _buildSectionHeader('3. Course Teacher Complaints & Flags'),
                    if (complaints.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
                        child: const Text('No complaints flagged by course teachers for this mentee.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: complaints.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final comp = complaints[index];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.shade100),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(child: Text('${comp.courseCode} — ${comp.issueCategory}', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.red.shade900))),
                                    Text('${comp.timestamp.day}/${comp.timestamp.month}/${comp.timestamp.year}', style: TextStyle(fontSize: 11, color: Colors.red.shade800)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text('Flagged by: ${comp.teacherName}', style: TextStyle(fontSize: 12, color: Colors.red.shade900)),
                                const SizedBox(height: 6),
                                Text(comp.description, style: TextStyle(fontSize: 12, color: Colors.red.shade900)),
                              ],
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 20),

                    _buildSectionHeader('4. Mentoring Notes'),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Recent Advisory Notes:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          SizedBox(height: 6),
                          Text(
                            'Regular attendance maintained. Recommended to participate in study group sessions before end-semester examinations.',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            
            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.textPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      ),
    );
  }

  Widget _buildInfoGrid(List<Widget> children) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      children: children,
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return SizedBox(
      width: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
