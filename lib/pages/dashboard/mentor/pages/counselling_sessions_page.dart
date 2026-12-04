// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/mentoring_lists.dart';
import '../../shared/list_preset.dart';
import '../widgets/mentor_actions.dart';

/// Counselling requests sent to the signed-in mentor.
class CounsellingSessionsPage extends StatefulWidget {
  const CounsellingSessionsPage({super.key});

  @override
  State<CounsellingSessionsPage> createState() => _CounsellingSessionsPageState();
}

class _CounsellingSessionsPageState extends State<CounsellingSessionsPage> {
  final _preset = DashboardNav.take('Counselling Sessions');
  final _stream = MentoringService().streamRequests(asMentor: true);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MentoringHeader(
            title: 'Counselling Requests',
            description: 'Requests from your mentees, their coordinators and teachers. Schedule a meeting or reply.',
          ),
          LiveList<CounsellingRequest>(
            stream: _stream,
            builder: (context, requests) => filterableRequests(
              requests,
              preset: _preset,
              builder: (context, shown) {
                final pending = shown.where((r) => r.isPending).toList();
                final answered = shown.where((r) => !r.isPending).toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MentoringSection(
                      title: 'Waiting for You (${pending.length})',
                      emptyMessage: 'No pending requests.',
                      children: [for (final r in pending) CounsellingRequestCard(request: r, actions: requestActions(context, r))],
                    ),
                    MentoringSection(
                      title: 'Answered (${answered.length})',
                      emptyMessage: 'Requests you have answered will appear here.',
                      children: [for (final r in answered) CounsellingRequestCard(request: r)],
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
