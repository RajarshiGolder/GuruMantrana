// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/mentoring_lists.dart';

/// The mentor's completed and cancelled meetings, with their notes.
class MeetingHistoryPage extends StatefulWidget {
  const MeetingHistoryPage({super.key});

  @override
  State<MeetingHistoryPage> createState() => _MeetingHistoryPageState();
}

class _MeetingHistoryPageState extends State<MeetingHistoryPage> {
  final _stream = MentoringService().streamMeetings(asMentor: true);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MentoringHeader(
            title: 'Meeting History',
            description: 'Past mentoring meetings and the notes you recorded.',
          ),
          LiveList<MentoringMeeting>(
            stream: _stream,
            builder: (context, meetings) => filterableMeetings(
              meetings.where((m) => !m.isUpcoming).toList(),
              builder: (context, past) => MentoringSection(
                title: 'Past Meetings (${past.length})',
                emptyMessage: 'Completed and cancelled meetings will appear here.',
                children: [for (final m in past) MeetingCard(meeting: m)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
