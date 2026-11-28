// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/models/mentoring_models.dart';
import '../../../core/services/mentoring_service.dart';
import '../../dashboard/shared/mentoring_widgets.dart';
import '../../dashboard/shared/mentoring_lists.dart';
import '../widgets/request_counselling_dialog.dart';

/// The student's counselling requests and their mentor's replies.
class CounsellingPage extends StatefulWidget {
  const CounsellingPage({super.key});

  @override
  State<CounsellingPage> createState() => _CounsellingPageState();
}

class _CounsellingPageState extends State<CounsellingPage> {
  final _stream = MentoringService().streamRequests();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Counselling',
            description: 'Ask your mentor for help and follow the replies.',
            action: headerButton('Request Counselling', Icons.add, () => showDialog(context: context, builder: (_) => const RequestCounsellingDialog())),
          ),
          LiveList<CounsellingRequest>(
            stream: _stream,
            builder: (context, requests) => filterableRequests(
              requests,
              showStudent: false,
              showMentor: true,
              builder: (context, requests) {
              final open = requests.where((r) => r.status == CounsellingStatus.pending || r.status == CounsellingStatus.accepted).toList();
              final closed = requests.where((r) => !open.contains(r)).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MentoringSection(
                    title: 'Open Requests',
                    emptyMessage: 'You have no open requests. Use "Request Counselling" to contact your mentor.',
                    children: [for (final r in open) CounsellingRequestCard(request: r, showStudent: false, showMentor: true)],
                  ),
                  MentoringSection(
                    title: 'Past Requests',
                    emptyMessage: 'Completed and declined requests will appear here.',
                    children: [for (final r in closed) CounsellingRequestCard(request: r, showStudent: false, showMentor: true)],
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
