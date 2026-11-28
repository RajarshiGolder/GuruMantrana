// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/models/mentoring_models.dart';
import '../../../core/services/mentoring_service.dart';
import '../../dashboard/shared/mentoring_widgets.dart';
import '../../dashboard/shared/mentoring_lists.dart';

/// The student's meetings with their mentor: upcoming and past, with notes.
class MyMeetingsPage extends StatefulWidget {
  const MyMeetingsPage({super.key});

  @override
  State<MyMeetingsPage> createState() => _MyMeetingsPageState();
}

class _MyMeetingsPageState extends State<MyMeetingsPage> {
  final _stream = MentoringService().streamMeetings();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MentoringHeader(
            title: 'My Meetings',
            description: 'Meetings your mentor has scheduled with you, and what was agreed.',
          ),
          LiveList<MentoringMeeting>(
            stream: _stream,
            builder: (context, meetings) => filterableMeetings(
              meetings,
              showStudent: false,
              showMentor: true,
              builder: (context, meetings) {
              final upcoming = meetings.where((m) => m.isUpcoming).toList();
              final past = meetings.where((m) => !m.isUpcoming).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MentoringSection(
                    title: 'Upcoming',
                    emptyMessage: 'No meetings scheduled. Your mentor schedules meetings, often after a counselling request.',
                    children: [for (final m in upcoming) MeetingCard(meeting: m, showStudent: false, showMentor: true)],
                  ),
                  MentoringSection(
                    title: 'Past Meetings',
                    emptyMessage: 'Your completed meetings and their notes will appear here.',
                    children: [for (final m in past) MeetingCard(meeting: m, showStudent: false, showMentor: true)],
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
