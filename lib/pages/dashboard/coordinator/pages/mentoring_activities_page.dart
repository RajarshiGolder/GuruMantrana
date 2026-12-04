// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../../../core/session/app_session.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/mentoring_lists.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';

/// Department view of mentoring: counselling requests and meetings between
/// mentors and students, limited to the coordinator's department.
class MentoringActivitiesPage extends StatefulWidget {
  const MentoringActivitiesPage({super.key});

  @override
  State<MentoringActivitiesPage> createState() => _MentoringActivitiesPageState();
}

class _MentoringActivitiesPageState extends State<MentoringActivitiesPage> {
  ListPreset? _preset = DashboardNav.take('Mentoring Activities');
  final _requests = MentoringService().streamRequests();
  final _meetings = MentoringService().streamMeetings();
  bool _showMeetings = false;

  @override
  Widget build(BuildContext context) {
    void show(bool meetings, [Map<String, String> f = const {}]) => setState(() {
          _showMeetings = meetings;
          _preset = ListPreset(f);
        });
    final dept = AppSession().departmentName;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Mentoring Activities',
            description: dept == null ? 'Counselling requests and mentoring meetings.' : 'Counselling requests and mentoring meetings in $dept.',
          ),
          LiveList<CounsellingRequest>(
            stream: _requests,
            builder: (context, requests) => LiveList<MentoringMeeting>(
              stream: _meetings,
              builder: (context, meetings) {
                final pending = requests.where((r) => r.isPending).length;
                final upcoming = meetings.where((m) => m.isUpcoming).length;
                final completed = meetings.where((m) => m.status == MeetingStatus.completed).length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final count = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                        return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: count, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                          children: [
                            SummaryStatCard(title: 'Counselling Requests', value: '${requests.length}', icon: Icons.question_answer_outlined, onTap: () => show(false)),
                            SummaryStatCard(title: 'Awaiting Mentor', value: '$pending', icon: Icons.hourglass_empty, onTap: () => show(false, {PresetKey.status: CounsellingStatus.pending})),
                            SummaryStatCard(title: 'Upcoming Meetings', value: '$upcoming', icon: Icons.event_outlined, onTap: () => show(true, {PresetKey.status: MeetingStatus.scheduled})),
                            SummaryStatCard(title: 'Completed Meetings', value: '$completed', icon: Icons.task_alt_outlined, onTap: () => show(true, {PresetKey.status: MeetingStatus.completed})),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Counselling Requests'), icon: Icon(Icons.question_answer_outlined)),
                        ButtonSegment(value: true, label: Text('Meetings'), icon: Icon(Icons.event_outlined)),
                      ],
                      selected: {_showMeetings},
                      onSelectionChanged: (s) => show(s.first),
                    ),
                    const SizedBox(height: 24),
                    if (_showMeetings)
                      filterableMeetings(
                        meetings,
                        key: const ValueKey('meetings'),
                        preset: _preset,
                        showMentor: true,
                        builder: (context, shown) => MentoringSection(
                          title: 'Meetings',
                          emptyMessage: 'No mentoring meetings yet.',
                          children: [for (final m in shown) MeetingCard(meeting: m, showMentor: true)],
                        ),
                      )
                    else
                      filterableRequests(
                        requests,
                        key: const ValueKey('requests'),
                        preset: _preset,
                        showMentor: true,
                        builder: (context, shown) => MentoringSection(
                          title: 'Counselling Requests',
                          emptyMessage: 'No counselling requests yet. Use "Request" on Student Management to ask a mentor to counsel a student.',
                          children: [for (final r in shown) CounsellingRequestCard(request: r, showMentor: true)],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
