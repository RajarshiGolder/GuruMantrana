// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';
import '../data/mentor_demo_data.dart';
import '../models/counselling_model.dart';
import '../widgets/counselling_detail_dialog.dart';

class CounsellingSessionsPage extends StatefulWidget {
  const CounsellingSessionsPage({super.key});

  @override
  State<CounsellingSessionsPage> createState() => _CounsellingSessionsPageState();
}

class _CounsellingSessionsPageState extends State<CounsellingSessionsPage> {
  String _selectedStatus = 'All';

  @override
  Widget build(BuildContext context) {
    final requests = MentorDemoData.counsellingRequests;
    final pendingCount = requests.where((r) => r.status == 'Pending').length;
    final approvedCount = requests.where((r) => r.status == 'Approved').length;

    final filtered = requests.where((r) {
      if (_selectedStatus == 'All') return true;
      return r.status == _selectedStatus;
    }).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('Counselling Sessions', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Review student concerns and manage counselling sessions.', style: Theme.of(context).textTheme.bodyMedium),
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

          // Filters
          Row(
            children: ['All', 'Pending', 'Approved', 'Rejected'].map((status) {
              final isSelected = _selectedStatus == status;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: FilterChip(
                  label: Text(status),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedStatus = status),
                  selectedColor: AppColors.accent,
                  backgroundColor: AppColors.inputBackground,
                  checkmarkColor: AppColors.textPrimary,
                  labelStyle: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // List of Requests
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('No counselling requests found in this section.', style: TextStyle(color: AppColors.textSecondary))),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final req = filtered[index];
                return _CounsellingCard(
                  request: req,
                  onTap: () {
                    showDialog(context: context, builder: (_) => CounsellingDetailDialog(request: req)).then((_) => setState(() {}));
                  },
                );
              },
            ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _CounsellingCard extends StatelessWidget {
  final CounsellingRequestModel request;
  final VoidCallback onTap;

  const _CounsellingCard({
    required this.request,
    required this.onTap,
  });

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
                  color: request.priority == 'High' ? Colors.red.shade50 : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${request.priority} Priority',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: request.priority == 'High' ? Colors.red.shade900 : Colors.amber.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Student: ${request.studentName} (${request.studentId})', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          Text(
            request.message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Status: ${request.status}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.textPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: const Text('Review Request', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
