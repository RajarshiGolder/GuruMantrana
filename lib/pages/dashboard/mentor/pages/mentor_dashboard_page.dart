// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/attention.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../shared/mentoring_widgets.dart';
import '../models/student_model.dart';
import '../widgets/schedule_meeting_dialog.dart';
import '../widgets/student_detail_dialog.dart';
import '../../shared/student_profile_dialog.dart';

class MentorDashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const MentorDashboardPage({
    super.key,
    required this.onNavigate,
  });

  /// The teacher's mentees as student models (empty for demo logins).
  Stream<List<StudentModel>> _mentees() {
    if (AppSession().userId == null) return Stream.value(const <StudentModel>[]);
    return UniversityAdminService().streamMyMentees().map((snap) => snap.docs
        .map((d) => StudentModel.fromFirestore(d.data() as Map<String, dynamic>, d.id))
        .toList());
  }

  @override
  Widget build(BuildContext context) {
    // The mentees are asked for at the same time as the meetings and requests.
    return StreamBuilder<List<StudentModel>>(
      stream: _mentees(),
      builder: (context, snapshot) => LivePair<MentoringMeeting, CounsellingRequest>(
        first: MentoringService().streamMeetings(asMentor: true),
        second: MentoringService().streamRequests(asMentor: true),
        builder: (context, meetings, requests) {
          if (snapshot.hasError) {
            return Text('Error loading mentees: ${snapshot.error}', style: const TextStyle(color: Colors.red));
          }
          if (!snapshot.hasData) return const SkeletonPage();
          return _buildDashboard(context, snapshot.data!, meetings, requests);
        },
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    List<StudentModel> mentees,
    List<MentoringMeeting> meetings,
    List<CounsellingRequest> requests,
  ) {
    final upcoming = meetings.where((m) => m.isUpcoming).toList()..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final pendingRequests = requests.where((r) => r.isPending).toList();
    // Worst risk first (automatic flags from marks, or set by staff).
    final attentionStudents = mentees.where((s) => s.attentionLevel != AttentionLevel.none).toList()
      ..sort((a, b) => AttentionLevel.rank(b.attentionLevel).compareTo(AttentionLevel.rank(a.attentionLevel)));

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 2. Summary Statistics
          LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
              return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: crossAxisCount, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                children: [
                  SummaryStatCard(title: 'My Mentees', value: '${mentees.length}', icon: Icons.school_outlined, onTap: DashboardNav.tap(const ['My Students'])),
                  SummaryStatCard(title: 'Upcoming Meetings', value: '${upcoming.length}', icon: Icons.calendar_today_outlined, onTap: DashboardNav.tap(const ['Schedule Meetings'])),
                  SummaryStatCard(title: 'Pending Counselling', value: '${pendingRequests.length}', icon: Icons.question_answer_outlined, onTap: DashboardNav.tap(const ['Counselling Sessions'], {PresetKey.status: CounsellingStatus.pending})),
                  SummaryStatCard(title: 'Attention Required', value: '${attentionStudents.length}', icon: Icons.warning_amber_rounded, tone: StatTone.warning, onTap: DashboardNav.tap(const ['My Students'], {PresetKey.risk: PresetKey.anyRisk})),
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
  Widget _buildUpcomingMeetingsCard(BuildContext context, List<MentoringMeeting> upcoming) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text('Upcoming Meetings', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis)),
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
                          if (mtg.location.isNotEmpty) Text(mtg.location, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Text(
                      formatDateTime(mtg.dateTime),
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
  Widget _buildPendingRequestsCard(BuildContext context, List<CounsellingRequest> requests) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text('Counselling Requests', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis)),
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
                        onNavigate(3);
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Student Insights (Attention Needed)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('Red: serious risk (counselling requested). Orange: high risk. Yellow: moderate risk. Zones are set by each department.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          if (students.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('None of your mentees need attention right now.', style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            Material(
              type: MaterialType.transparency,
              child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: students.length,
              separatorBuilder: (context, index) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final st = students[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AttentionLevel.color(st.attentionLevel),
                    child: Icon(
                      st.attentionLevel == AttentionLevel.serious ? Icons.priority_high_rounded : Icons.warning_amber_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    '${st.fullName} — ${AttentionLevel.label(st.attentionLevel)}',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AttentionLevel.color(st.attentionLevel)),
                  ),
                  subtitle: Text(st.attentionReason ?? 'Requires review.', style: const TextStyle(fontSize: 12)),
                  trailing: TextButton(
                    onPressed: () {
                      st.docId == null ? showDialog(context: context, builder: (_) => StudentDetailDialog(student: st)) : showStudentProfile(context, st.docId!);
                    },
                    child: const Text('View Profile'),
                  ),
                );
              },
            ),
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
