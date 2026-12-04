// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/mentoring_lists.dart';
import '../../shared/list_preset.dart';

/// Read-only list of counselling requests in the viewer's scope, for roles
/// with counselling.view (e.g. custom positions).
class CounsellingOverviewPage extends StatefulWidget {
  const CounsellingOverviewPage({super.key});

  @override
  State<CounsellingOverviewPage> createState() => _CounsellingOverviewPageState();
}

class _CounsellingOverviewPageState extends State<CounsellingOverviewPage> {
  final _preset = DashboardNav.take('Counselling Overview');
  final _stream = MentoringService().streamRequests();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MentoringHeader(title: 'Counselling Overview', description: 'Counselling requests and how mentors responded.'),
          LiveList<CounsellingRequest>(
            stream: _stream,
            builder: (context, requests) => filterableRequests(
              requests,
              preset: _preset,
              showMentor: true,
              builder: (context, shown) => MentoringSection(
                title: 'Requests (${shown.length})',
                emptyMessage: 'No counselling requests yet.',
                children: [for (final r in shown) CounsellingRequestCard(request: r, showMentor: true)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
