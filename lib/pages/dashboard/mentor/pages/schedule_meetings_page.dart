// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/mentoring_lists.dart';
import '../widgets/mentor_actions.dart';
import '../widgets/schedule_meeting_dialog.dart';

/// The mentor's upcoming meetings with their mentees.
class ScheduleMeetingsPage extends StatefulWidget {
  const ScheduleMeetingsPage({super.key});

  @override
  State<ScheduleMeetingsPage> createState() => _ScheduleMeetingsPageState();
}

class _ScheduleMeetingsPageState extends State<ScheduleMeetingsPage> {
  final _stream = MentoringService().streamMeetings(asMentor: true);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Schedule Meetings',
            description: 'Plan meetings with your mentees and record what was agreed.',
            action: headerButton('Schedule Meeting', Icons.add, () => showDialog(context: context, builder: (_) => const ScheduleMeetingDialog())),
          ),
          LiveList<MentoringMeeting>(
            stream: _stream,
            builder: (context, meetings) => filterableMeetings(
              meetings.where((m) => m.isUpcoming).toList(),
              newestFirst: false,
              builder: (context, upcoming) => MentoringSection(
                title: 'Upcoming Meetings (${upcoming.length})',
                emptyMessage: 'No meetings scheduled. Use "Schedule Meeting" to plan one with a mentee.',
                children: [
                  for (final m in upcoming) MeetingCard(meeting: m, actions: meetingActions(context, m)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
