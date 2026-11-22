// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../dashboard/shared/summary_stat_card.dart';
import '../data/student_portal_demo_data.dart';
import '../models/student_portal_models.dart';
import '../widgets/request_counselling_dialog.dart';

class CounsellingPage extends StatefulWidget {
  const CounsellingPage({super.key});

  @override
  State<CounsellingPage> createState() => _CounsellingPageState();
}

class _CounsellingPageState extends State<CounsellingPage> {
  void _openRequestDialog() {
    showDialog(
      context: context,
      builder: (_) => const RequestCounsellingDialog(),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final requests = StudentPortalDemoData.counsellingRequests;
    final pendingCount = requests.where((r) => r.status == 'Pending').length;
    final approvedCount = requests.where((r) => r.status == 'Approved').length;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Counselling Requests', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Text('Request advisory sessions or submit academic and career queries to your mentor.', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: _openRequestDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.textPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
                icon: const Icon(Icons.add_comment_outlined, size: 18),
                label: const Text('Request Counselling', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Summary Stats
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
                  SummaryStatCard(title: 'Total Requests', value: '${requests.length}', icon: Icons.question_answer_outlined),
                  SummaryStatCard(title: 'Pending Requests', value: '$pendingCount', icon: Icons.pending_actions_outlined),
                  SummaryStatCard(title: 'Approved Requests', value: '$approvedCount', icon: Icons.thumb_up_alt_outlined),
                  const SummaryStatCard(title: 'Completed Sessions', value: '0', icon: Icons.task_alt_outlined),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // Requests List
          const Text('My Submitted Requests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          if (requests.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('You have not submitted any counselling requests yet.', style: TextStyle(color: AppColors.textSecondary))),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: requests.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final req = requests[index];
                return _CounsellingCard(request: req);
              },
            ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _CounsellingCard extends StatelessWidget {
  final StudentCounsellingRequest request;

  const _CounsellingCard({required this.request});

  Color _getStatusColor() {
    switch (request.status) {
      case 'Approved':
        return Colors.green;
      case 'Pending':
        return Colors.amber.shade900;
      case 'Rejected':
        return Colors.red;
      default:
        return AppColors.textPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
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
              Text(request.subject, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _getStatusColor().withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  request.status,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _getStatusColor()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Category: ${request.category} • Submitted: ${request.submissionDate.day}/${request.submissionDate.month}/${request.submissionDate.year}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          Text(request.message, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.4)),
          if (request.mentorResponse != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Mentor Response: ${request.mentorResponse}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            ),
          ],
        ],
      ),
    );
  }
}
