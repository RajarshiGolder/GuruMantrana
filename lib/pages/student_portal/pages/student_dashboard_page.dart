// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../dashboard/shared/summary_stat_card.dart';
import '../data/student_portal_demo_data.dart';
import '../models/student_portal_models.dart';
import '../widgets/request_counselling_dialog.dart';

class StudentDashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const StudentDashboardPage({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    const profile = StudentPortalDemoData.profile;
    final upcomingMeetings = StudentPortalDemoData.meetings.where((m) => m.status == 'Scheduled').toList();
    final pendingRequests = StudentPortalDemoData.counsellingRequests.where((r) => r.status == 'Pending').toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Welcome Header
          Text('Good day, ${profile.fullName}.', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('${profile.studentId} • ${profile.program} • ${profile.semester}', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),

          // 2. Summary Statistics (4 Cards)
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
                  SummaryStatCard(title: 'Assigned Mentor', value: profile.assignedMentorName, icon: Icons.school_outlined),
                  SummaryStatCard(title: 'Upcoming Meetings', value: '${upcomingMeetings.length}', icon: Icons.event_outlined),
                  SummaryStatCard(title: 'Counselling Requests', value: '${StudentPortalDemoData.counsellingRequests.length}', icon: Icons.question_answer_outlined),
                  const SummaryStatCard(title: 'Pending Follow-ups', value: '1', icon: Icons.pending_actions_outlined),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // 3. Layout Grid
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
                          _buildAcademicSummaryCard(context, profile),
                          const SizedBox(height: 32),
                          _buildUpcomingMeetingsCard(context, upcomingMeetings),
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
                          _buildMentorCard(context, profile),
                          const SizedBox(height: 32),
                          _buildPendingCounsellingCard(context, pendingRequests),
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
                  _buildAcademicSummaryCard(context, profile),
                  const SizedBox(height: 32),
                  _buildUpcomingMeetingsCard(context, upcomingMeetings),
                  const SizedBox(height: 32),
                  _buildMentorCard(context, profile),
                  const SizedBox(height: 32),
                  _buildPendingCounsellingCard(context, pendingRequests),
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
              icon: Icons.question_answer_outlined,
              label: 'Request Counselling',
              onTap: () {
                showDialog(context: context, builder: (_) => const RequestCounsellingDialog());
              },
            ),
            _ActionChip(
              icon: Icons.school_outlined,
              label: 'View My Mentor',
              onTap: () => onNavigate(3),
            ),
            _ActionChip(
              icon: Icons.trending_up_outlined,
              label: 'Academic Progress',
              onTap: () => onNavigate(2),
            ),
            _ActionChip(
              icon: Icons.event_note_outlined,
              label: 'My Meetings',
              onTap: () => onNavigate(4),
            ),
          ],
        ),
      ],
    );
  }

  // --- Academic Summary Card ---
  Widget _buildAcademicSummaryCard(BuildContext context, StudentPortalProfile profile) {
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
              const Text('Academic Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              TextButton(
                onPressed: () => onNavigate(2),
                child: const Text('View Full Report'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Cumulative GPA (CGPA)', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text(profile.cgpa, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -1)),
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: AppColors.border),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Credits Completed', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      const Text('48 / 136', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Upcoming Meetings Card ---
  Widget _buildUpcomingMeetingsCard(BuildContext context, List<StudentPortalMeeting> upcoming) {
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
                onPressed: () => onNavigate(4),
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
                        color: AppColors.accent.withValues(alpha: 0.2),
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
                          Text('${mtg.mentorName} • ${mtg.mode}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          Text(mtg.locationOrLink, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Text(
                      '${mtg.dateTime.day}/${mtg.dateTime.month}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  // --- Mentor Card ---
  Widget _buildMentorCard(BuildContext context, StudentPortalProfile profile) {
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
              const Text('Assigned Mentor', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              TextButton(
                onPressed: () => onNavigate(3),
                child: const Text('Details'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.accent,
                child: Text(profile.assignedMentorName[0], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.textPrimary)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.assignedMentorName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text(profile.assignedMentorDesignation, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    Text(profile.assignedMentorEmail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Pending Counselling Card ---
  Widget _buildPendingCounsellingCard(BuildContext context, List<StudentCounsellingRequest> requests) {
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
                onPressed: () => onNavigate(5),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (requests.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('No pending requests.', style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: requests.length,
              separatorBuilder: (context, index) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final req = requests[index];
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(req.subject, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(req.category, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('Pending', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.amber.shade900)),
                    ),
                  ],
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
