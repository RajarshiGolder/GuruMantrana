// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/geometric_background.dart';
import '../dashboard/shared/summary_stat_card.dart';
import '../dashboard/shared/filterable_list.dart';
import 'models/guardian_models.dart';

/// Read-only view of a student for their guardian.
class GuardianGuestProfilePage extends StatefulWidget {
  final GuardianStudentProfile profile;

  const GuardianGuestProfilePage({super.key, required this.profile});

  @override
  State<GuardianGuestProfilePage> createState() => _GuardianGuestProfilePageState();
}

class _GuardianGuestProfilePageState extends State<GuardianGuestProfilePage> {
  int _activeTab = 0; // 0: Overview, 1: Grades, 2: Mentor, 3: Meetings

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  BoxDecoration get _card => BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.containerBorder),
      );

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    return Scaffold(
      body: GeometricBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppColors.inputBackground,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    const AppLogo(size: 40),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Guardian Portal',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      icon: const Icon(Icons.search, size: 16),
                      label: const Text('New Search', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Return to Login',
                      onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false),
                      icon: const Icon(Icons.logout, size: 18),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProfileHeader(profile),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildTabButton(0, 'Overview', Icons.dashboard_outlined),
                          _buildTabButton(1, 'Course Grades', Icons.grade_outlined),
                          _buildTabButton(2, 'Mentor', Icons.school_outlined),
                          _buildTabButton(3, 'Mentoring Meetings', Icons.history),
                        ],
                      ),
                      const SizedBox(height: 20),
                      switch (_activeTab) {
                        0 => _buildOverviewTab(profile),
                        1 => _buildGradesTab(profile),
                        2 => _buildMentorTab(profile),
                        _ => _buildMeetingsTab(profile),
                      },
                      const SizedBox(height: 24),
                      const Text(
                        'This is a read-only view. For questions, contact the mentor or the department.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 24),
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
      showCheckmark: false,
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
    final active = profile.academicStatus == 'Active';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _card,
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.accent,
            child: Text(
              profile.fullName.isEmpty ? '?' : profile.fullName[0].toUpperCase(),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text(
                  '${profile.studentId} • ${profile.universityName}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: active ? Colors.green.shade50 : Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Status: ${profile.academicStatus}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.green.shade900 : Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(String message) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: _card,
        child: Text(message, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
      );

  // --- Overview ---
  Widget _buildOverviewTab(GuardianStudentProfile profile) {
    final avg = profile.averagePoint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
            return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
              children: [
                SummaryStatCard(
                  title: 'Average Grade Point',
                  value: avg == null ? 'No grades yet' : avg.toStringAsFixed(2),
                  icon: Icons.school_outlined,
                  onTap: () => setState(() => _activeTab = 1),
                ),
                SummaryStatCard(title: 'Graded Courses', value: '${profile.grades.length}', icon: Icons.grade_outlined, onTap: () => setState(() => _activeTab = 1)),
                SummaryStatCard(title: 'Mentor', value: profile.mentor?.name ?? 'Not assigned', icon: Icons.person_outline, onTap: () => setState(() => _activeTab = 2)),
                SummaryStatCard(title: 'Mentoring Meetings', value: '${profile.meetings.length} completed', icon: Icons.event_available_outlined, onTap: () => setState(() => _activeTab = 3)),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const Text('Academic Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: _card,
          child: Column(
            children: [
              _buildInfoRow('Department', profile.department),
              _buildInfoRow('Program', profile.program),
              _buildInfoRow('Current Semester', profile.semester),
              _buildInfoRow('Batch', profile.batch),
              _buildInfoRow('Session', profile.session),
            ],
          ),
        ),
        // Messages the mentor sent to the guardians.
        if (profile.notices.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text('Messages from the Mentor', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          for (final n in profile.notices)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(20),
              decoration: _card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.subject.isEmpty ? 'Message' : n.subject, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  Text('${n.mentorName} • ${n.sentAt.day}/${n.sentAt.month}/${n.sentAt.year}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Text(n.body, style: const TextStyle(fontSize: 13, height: 1.4)),
                ],
              ),
            ),
        ],
      ],
    );
  }

  // --- Course grades ---
  Widget _buildGradesTab(GuardianStudentProfile profile) {
    if (profile.grades.isEmpty) return _emptyCard('No course grades have been published yet.');
    return FilterableList<GuardianCourseGrade>(
      items: profile.grades,
      searchHint: 'Search course',
      searchText: (g) => '${g.courseCode} ${g.courseName}',
      filters: [
        ListFilter('Session', (g) => g.session),
        ListFilter('Grade', (g) => g.letter),
      ],
      sorts: [
        ListSort('Course', (g) => '${g.courseCode} ${g.courseName}'),
        ListSort('Grade point (highest first)', (g) => g.point, descending: true),
        ListSort('Grade point (lowest first)', (g) => g.point),
        ListSort('Session', (g) => g.session),
      ],
      builder: (context, grades) => ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: grades.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final g = grades[index];
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: _card.copyWith(borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${g.courseCode.isEmpty ? '' : '${g.courseCode} — '}${g.courseName}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Section ${g.sectionName}${g.session.isEmpty ? '' : ' • ${g.session}'}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${g.letter} (${g.point.toStringAsFixed(2)})',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
        );
      },
      ),
    );
  }

  // --- Mentor ---
  Widget _buildMentorTab(GuardianStudentProfile profile) {
    final mentor = profile.mentor;
    if (mentor == null) return _emptyCard('A mentor has not been assigned to this student yet.');
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.accent,
                child: Text(
                  mentor.name.isEmpty ? '?' : mentor.name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(mentor.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 4),
                    Text('${mentor.designation} • ${mentor.department}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _buildInfoRow('Contact Email', mentor.email),
        ],
      ),
    );
  }

  // --- Mentoring meetings ---
  Widget _buildMeetingsTab(GuardianStudentProfile profile) {
    if (profile.meetings.isEmpty) return _emptyCard('No mentoring meetings have been completed yet.');
    return FilterableList<GuardianMeeting>(
      items: profile.meetings,
      searchHint: 'Search meetings',
      searchText: (m) => '${m.title} ${m.agreedActions}',
      filters: [ListFilter('Mode', (m) => m.mode)],
      sorts: [
        ListSort('Latest first', (m) => m.dateTime, descending: true),
        ListSort('Oldest first', (m) => m.dateTime),
        ListSort('Title', (m) => m.title),
      ],
      builder: (context, meetings) => ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: meetings.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final m = meetings[index];
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: _card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 4),
              Text('${_date(m.dateTime)} • ${m.mode}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              if (m.agreedActions.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
                  child: Text('Agreed actions: ${m.agreedActions}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                ),
              ],
            ],
          ),
        );
      },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}
