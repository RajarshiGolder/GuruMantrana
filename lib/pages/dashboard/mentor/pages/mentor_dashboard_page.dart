// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';
import '../data/mentor_demo_data.dart';
import '../models/student_model.dart';
import '../models/meeting_model.dart';
import '../models/counselling_model.dart';
import '../widgets/schedule_meeting_dialog.dart';
import '../widgets/student_detail_dialog.dart';
import '../widgets/counselling_detail_dialog.dart';

class MentorDashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const MentorDashboardPage({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final upcoming = MentorDemoData.meetings.where((m) => m.status == 'Upcoming').toList();
    final pendingRequests = MentorDemoData.counsellingRequests.where((r) => r.status == 'Pending').toList();
    final attentionStudents = MentorDemoData.students.where((s) => s.performanceCategory == 'Requires Attention').toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Welcome Section
          Text(
            'Welcome back, Mentor.',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            "Here's an overview of your assigned students and mentoring activities.",
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 32),

          // 2. Summary Statistics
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
                  SummaryStatCard(title: 'Assigned Students', value: '${MentorDemoData.students.length}', icon: Icons.school_outlined),
                  SummaryStatCard(title: 'Upcoming Meetings', value: '${upcoming.length}', icon: Icons.calendar_today_outlined),
                  SummaryStatCard(title: 'Pending Counselling', value: '${pendingRequests.length}', icon: Icons.question_answer_outlined),
                  SummaryStatCard(title: 'Attention Required', value: '${attentionStudents.length}', icon: Icons.warning_amber_rounded),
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
                          _buildUpcomingMeetingsCard(context, upcoming),
                          const SizedBox(height: 32),
                          _buildAttentionStudentsCard(context, attentionStudents),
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
                          _buildPendingRequestsCard(context, pendingRequests),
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
                  _buildUpcomingMeetingsCard(context, upcoming),
                  const SizedBox(height: 32),
                  _buildPendingRequestsCard(context, pendingRequests),
                  const SizedBox(height: 32),
                  _buildAttentionStudentsCard(context, attentionStudents),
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
        const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _ActionChip(
              icon: Icons.add_alarm_rounded,
              label: 'Schedule Meeting',
              onTap: () {
                showDialog(context: context, builder: (_) => const ScheduleMeetingDialog());
              },
            ),
            _ActionChip(
              icon: Icons.people_outline,
              label: 'View My Students',
              onTap: () => onNavigate(1),
            ),
            _ActionChip(
              icon: Icons.question_answer_outlined,
              label: 'Counselling Requests',
              onTap: () => onNavigate(3),
            ),
            _ActionChip(
              icon: Icons.history,
              label: 'Meeting History',
              onTap: () => onNavigate(4),
            ),
          ],
        ),
      ],
    );
  }

  // --- Upcoming Meetings Widget ---
  Widget _buildUpcomingMeetingsCard(BuildContext context, List<MeetingModel> upcoming) {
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
              const Text('Upcoming Meetings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              TextButton(
                onPressed: () => onNavigate(2),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (upcoming.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No upcoming meetings scheduled.', style: TextStyle(color: AppColors.textSecondary))),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: upcoming.length,
              separatorBuilder: (context, index) => const Divider(height: 24),
              itemBuilder: (context, index) {
                final mtg = upcoming[index];
                return Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.event, color: AppColors.textPrimary),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(mtg.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text('${mtg.studentName} • ${mtg.mode}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          Text(mtg.locationOrLink, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Text(
                      '${mtg.dateTime.hour}:${mtg.dateTime.minute == 0 ? '00' : mtg.dateTime.minute}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  // --- Pending Requests Widget ---
  Widget _buildPendingRequestsCard(BuildContext context, List<CounsellingRequestModel> requests) {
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
              const Text('Counselling Requests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              TextButton(
                onPressed: () => onNavigate(3),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (requests.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No pending counselling requests.', style: TextStyle(color: AppColors.textSecondary))),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: requests.length,
              separatorBuilder: (context, index) => const Divider(height: 20),
              itemBuilder: (context, index) {
                final req = requests[index];
                return Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(req.studentName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          Text(req.subject, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        showDialog(context: context, builder: (_) => CounsellingDetailDialog(request: req));
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Review', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  // --- Attention Required Students Widget ---
  Widget _buildAttentionStudentsCard(BuildContext context, List<StudentModel> students) {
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
          const Text('Student Insights (Attention Needed)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('Students flagged based on academic performance and follow-up records.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          if (students.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('All assigned students are performing well.', style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: students.length,
              separatorBuilder: (context, index) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final st = students[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Colors.amber,
                    child: Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
                  ),
                  title: Text(st.fullName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(st.attentionReason ?? 'Requires review.', style: const TextStyle(fontSize: 12)),
                  trailing: TextButton(
                    onPressed: () {
                      showDialog(context: context, builder: (_) => StudentDetailDialog(student: st));
                    },
                    child: const Text('View Profile'),
                  ),
                );
              },
            ),
        ],
      ),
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
