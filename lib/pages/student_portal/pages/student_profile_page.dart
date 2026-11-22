// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../data/student_portal_demo_data.dart';

class StudentProfilePage extends StatelessWidget {
  const StudentProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    const profile = StudentPortalDemoData.profile;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Profile', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('View your registered student record and academic information.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),

          // Header Card
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.accent,
                  child: Text(
                    profile.fullName[0],
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('${profile.studentId} • ${profile.program}', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Academic Status: ${profile.academicStatus}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Personal Details
          _buildSectionCard(
            title: 'Personal & Contact Details',
            children: [
              _buildRow('Full Name', profile.fullName),
              _buildRow('Student ID', profile.studentId),
              _buildRow('Email Address', profile.email),
              _buildRow('Phone Number', profile.phone),
            ],
          ),
          const SizedBox(height: 24),

          // Academic Details
          _buildSectionCard(
            title: 'Academic Profile',
            children: [
              _buildRow('Department', profile.department),
              _buildRow('Program', profile.program),
              _buildRow('Batch', profile.batch),
              _buildRow('Academic Session', profile.academicSession),
              _buildRow('Current Semester', profile.semester),
              _buildRow('Section', profile.section),
            ],
          ),
          const SizedBox(height: 24),

          // Mentoring Details
          _buildSectionCard(
            title: 'Assigned Mentoring',
            children: [
              _buildRow('Assigned Mentor', profile.assignedMentorName),
              _buildRow('Mentor Designation', profile.assignedMentorDesignation),
              _buildRow('Mentor Email', profile.assignedMentorEmail),
              _buildRow('Office Location', profile.assignedMentorOffice),
            ],
          ),
          const SizedBox(height: 24),

          // Read-only info note
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline, size: 18, color: AppColors.textSecondary),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Student profile information is managed by university administrators. To request updates to your record, please contact your department office.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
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
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
