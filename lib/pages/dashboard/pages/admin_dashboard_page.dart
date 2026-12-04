// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/constants/app_colors.dart';
import '../sections/overview_statistics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/session/app_session.dart';

class AdminDashboardPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const AdminDashboardPage({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OverviewStatistics(),
          const SizedBox(height: 32),
          
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 1024;
              
              if (isDesktop) {
                // Desktop: Side by side
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 1,
                      child: _buildSystemStatusOverview(context),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 1,
                      child: _buildAdminPanelOverview(context),
                    ),
                  ],
                );
              }
              
              // Mobile & Tablet: Stack everything vertically
              return Column(
                children: [
                  _buildSystemStatusOverview(context),
                  const SizedBox(height: 32),
                  _buildAdminPanelOverview(context),
                ],
              );
            },
          ),
          
          const SizedBox(height: 48), // Bottom padding
        ],
      ),
    );
  }

  Widget _buildSystemStatusOverview(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('University Status', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Text('Your Guru Mantrana subscription and connection, read live.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 24),

          // Status read from this university's record in `universities`.
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('universities')
                .doc(AppSession().requireUniversityId)
                .snapshots(includeMetadataChanges: true),
            builder: (context, snapshot) {
              if (!snapshot.hasData && !snapshot.hasError) return const SkeletonLines(lines: 2);
              final data = snapshot.data?.data();
              final status = snapshot.hasData ? ((data?['status'] as String?) ?? 'Not registered') : '…';
              final expiry = (data?['expiryDate'] as Timestamp?)?.toDate();
              final connected = snapshot.hasData && !snapshot.hasError && !(snapshot.data!.metadata.isFromCache);
              return Row(
                children: [
                  Expanded(child: _buildStatusMetric('Subscription', status, status == 'Active' ? Colors.green : Colors.red)),
                  Expanded(
                    child: _buildStatusMetric(
                      'Expires',
                      expiry == null ? '—' : '${expiry.day}/${expiry.month}/${expiry.year}',
                      expiry != null && expiry.isBefore(DateTime.now().add(const Duration(days: 30))) ? Colors.orange : AppColors.textPrimary,
                    ),
                  ),
                  Expanded(
                    child: _buildStatusMetric(
                      'Database',
                      snapshot.hasError ? 'Error' : (connected ? 'Connected' : 'Offline'),
                      connected ? Colors.green : Colors.orange,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          const Text('Recent System Alerts', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text('No alerts right now.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusMetric(String label, String status, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 10, color: color),
            const SizedBox(width: 6),
            Text(status, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ],
    );
  }

  Widget _buildAdminPanelOverview(BuildContext context) {
    return Container(
      width: double.infinity,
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
              Flexible(child: Text('Admin Panel Management', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis)),
              TextButton(
                onPressed: () => onNavigate(1), // Navigates to User Management
                child: const Text('Manage Admins'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Overview of delegated administrative roles active in the university.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 24),
          
          Container(
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              children: [
                Icon(Icons.shield_outlined, color: AppColors.textSecondary, size: 32),
                SizedBox(height: 12),
                Text('No Admin Panel Members appointed yet.', style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
