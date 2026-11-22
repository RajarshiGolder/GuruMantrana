// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/geometric_background.dart';
import '../dashboard/shared/summary_stat_card.dart';
import 'models/guardian_models.dart';

class GuardianGuestProfilePage extends StatefulWidget {
  final GuardianStudentProfile profile;

  const GuardianGuestProfilePage({
    super.key,
    required this.profile,
  });

  @override
  State<GuardianGuestProfilePage> createState() => _GuardianGuestProfilePageState();
}

class _GuardianGuestProfilePageState extends State<GuardianGuestProfilePage> {
  int _activeTab = 0; // 0: Overview, 1: Academic, 2: Mentor, 3: History

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GeometricBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top Header Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: const BoxDecoration(
                  color: AppColors.inputBackground,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.school, color: AppColors.textPrimary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Student Performance Portal',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                          icon: const Icon(Icons.search, size: 16),
                          label: const Text('New Search', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 12),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                          },
                          icon: const Icon(Icons.logout, size: 16),
                          label: const Text('Return to Login', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Main Body Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Student Profile Banner
                      _buildProfileHeader(widget.profile),
                      const SizedBox(height: 24),

                      // Navigation Tab Selector
                      Row(
                        children: [
                          _buildTabButton(0, 'Overview', Icons.dashboard_outlined),
                          const SizedBox(width: 8),
                          _buildTabButton(1, 'Academic Performance', Icons.trending_up_outlined),
                          const SizedBox(width: 8),
                          _buildTabButton(2, 'Assigned Mentor', Icons.school_outlined),
                          const SizedBox(width: 8),
                          _buildTabButton(3, 'Mentoring History', Icons.history),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Active Tab View
                      _buildActiveTabView(widget.profile),
                      const SizedBox(height: 48),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon) {
    final isSelected = _activeTab == index;
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: isSelected ? AppColors.textPrimary : AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (_) => setState(() => _activeTab = index),
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.inputBackground,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        fontSize: 13,
      ),
    );
  }

  Widget _buildProfileHeader(GuardianStudentProfile profile) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.accent,
            child: Text(
              profile.fullName[0],
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text('${profile.studentId} • ${profile.program} • ${profile.semester}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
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
    );
  }

  Widget _buildActiveTabView(GuardianStudentProfile profile) {
    switch (_activeTab) {
      case 0:
        return _buildOverviewTab(profile);
      case 1:
        return _buildAcademicTab(profile);
      case 2:
        return _buildMentorTab(profile);
      case 3:
        return _buildHistoryTab(profile);
      default:
        return const SizedBox.shrink();
    }
  }

  // --- Tab 1: Overview ---
  Widget _buildOverviewTab(GuardianStudentProfile profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                SummaryStatCard(title: 'Cumulative GPA (CGPA)', value: profile.cgpa, icon: Icons.school_outlined),
                SummaryStatCard(title: 'Previous GPA', value: profile.previousGpa, icon: Icons.trending_up_outlined),
                SummaryStatCard(title: 'Assigned Mentor', value: profile.mentorName, icon: Icons.person_outline),
                const SummaryStatCard(title: 'Mentoring Meetings', value: '2 Recorded', icon: Icons.event_available_outlined),
              ],
            );
          },
        ),
        const SizedBox(height: 32),

        const Text('Recent Progress Updates', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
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
            itemCount: profile.recentUpdates.length,
            separatorBuilder: (context, index) => const Divider(height: 20),
            itemBuilder: (context, index) {
              return Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(profile.recentUpdates[index], style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  // --- Tab 2: Academic Performance ---
  Widget _buildAcademicTab(GuardianStudentProfile profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Semester GPA History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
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
            itemCount: profile.semesterHistory.length,
            separatorBuilder: (context, index) => const Divider(height: 20),
            itemBuilder: (context, index) {
              final sem = profile.semesterHistory[index];
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(sem.semester, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  Text('GPA: ${sem.gpa} (${sem.creditsCompleted} Credits)', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 32),

        const Text('Current Semester Course Grades', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: profile.currentCourses.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final course = profile.currentCourses[index];
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.inputBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.containerBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${course.courseCode} — ${course.courseName}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        Text('${course.credits} Credits', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Grade: ${course.grade}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary)),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // --- Tab 3: Mentor Information ---
  Widget _buildMentorTab(GuardianStudentProfile profile) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.accent,
                child: Text(profile.mentorName[0], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.mentorName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 4),
                    Text('${profile.mentorDesignation} • ${profile.mentorDepartment}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 20),
          _buildInfoRow('Official Contact Email', profile.mentorEmail),
          _buildInfoRow('Mentoring Status', 'Active & Available'),
        ],
      ),
    );
  }

  // --- Tab 4: Mentoring History ---
  Widget _buildHistoryTab(GuardianStudentProfile profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Guardian-Visible Mentoring Records', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: profile.mentoringHistory.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final record = profile.mentoringHistory[index];
            return Container(
              padding: const EdgeInsets.all(20),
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
                      Text(record.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text(record.meetingDate, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Summary: ${record.summary}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.3)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('Agreed Actions: ${record.agreedActions}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(width: 180, child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}
