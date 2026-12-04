// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/constants/app_colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/master_admin_service.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';
import '../../shared/empty_state.dart';

class MasterDashboardPage extends StatelessWidget {
  /// Opens a sidebar page by its label.
  final ValueChanged<String> onOpen;

  const MasterDashboardPage({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Platform Overview Stats
          StreamBuilder<QuerySnapshot>(
            stream: MasterAdminService().streamUniversities(),
            builder: (context, uniSnapshot) {
              int totalUnis = 0;
              int activeUnis = 0;

              if (uniSnapshot.hasData) {
                final docs = uniSnapshot.data!.docs;
                totalUnis = docs.length;
                activeUnis = docs.where((d) => (d.data() as Map<String, dynamic>)['status'] == 'Active').length;
              }

              return StreamBuilder<QuerySnapshot>(
                stream: MasterAdminService().streamAllUsers(),
                builder: (context, userSnapshot) {
                  int totalUsers = userSnapshot.hasData ? userSnapshot.data!.docs.length : 0;

                  return StreamBuilder<QuerySnapshot>(
                    stream: MasterAdminService().streamAllStudents(),
                    builder: (context, studentSnapshot) {
                      int totalStudents = studentSnapshot.hasData ? studentSnapshot.data!.docs.length : 0;

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                          return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: crossAxisCount, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                            children: [
                              SummaryStatCard(title: 'Total Universities', value: SummaryStatCard.of(uniSnapshot, '$totalUnis'), icon: Icons.account_balance, onTap: DashboardNav.tap(const ['Manage University'])),
                              SummaryStatCard(title: 'Active Universities', value: SummaryStatCard.of(uniSnapshot, '$activeUnis'), icon: Icons.check_circle_outline, onTap: DashboardNav.tap(const ['Manage University'], {PresetKey.status: 'Active'})),
                              SummaryStatCard(title: 'Total Employee Accounts', value: SummaryStatCard.of(userSnapshot, '$totalUsers'), icon: Icons.people_alt_outlined, onTap: DashboardNav.tap(const ['Manage University'])),
                              SummaryStatCard(title: 'Total Student Accounts', value: SummaryStatCard.of(studentSnapshot, '$totalStudents'), icon: Icons.school_outlined, onTap: DashboardNav.tap(const ['Manage University'])),
                            ],
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
          const SizedBox(height: 32),

          // Main Layout
          _buildUniversityDirectory(),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildUniversityDirectory() {
    return Container(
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
              Flexible(child: Text('Recent University Registrations', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
              TextButton(onPressed: () => onOpen('Manage University'), child: const Text('View All')),
            ],
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: MasterAdminService().streamUniversities(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SkeletonTable();
              }
              
              final docs = snapshot.data?.docs ?? [];
              
              if (docs.isEmpty) {
                return const EmptyState(
                  icon: Icons.account_balance_outlined,
                  message: 'No registered university tenants found.',
                );
              }

              // Only show the 5 most recent universities on the dashboard to save space
              final recentDocs = docs.take(5).toList();

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: recentDocs.length,
                separatorBuilder: (context, index) => const Divider(height: 20),
                itemBuilder: (context, index) {
                  final data = recentDocs[index].data() as Map<String, dynamic>;
                  final isActive = data['status'] == 'Active';
                  return Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.border.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.account_balance, color: AppColors.textPrimary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text('Admin: ${data['contactPerson'] ?? 'N/A'} • Email: ${data['email'] ?? 'N/A'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isActive ? Colors.green.shade50 : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          data['status'] ?? 'Unknown',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isActive ? Colors.green.shade900 : Colors.red.shade900),
                        ),
                      ),
                    ],
                  );
                },
              );
            }
          ),
        ],
      ),
    );
  }
}
