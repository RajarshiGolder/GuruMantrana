// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/university_admin_service.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/auth/rbac_models.dart';
import '../shared/summary_stat_card.dart';
import '../shared/list_preset.dart';
import '../shared/empty_state.dart';
import '../shared/scope_dialog.dart';
import '../../../core/session/app_session.dart';

class AdminPanelDashboardPage extends StatelessWidget {
  /// Opens a sidebar page by its label.
  final ValueChanged<String> onOpen;

  /// Labels of the pages this admin can open; shortcuts to others are hidden.
  final Set<String> availablePages;

  const AdminPanelDashboardPage({
    super.key,
    required this.onOpen,
    required this.availablePages,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Delegated Scope Overview Stats
          // Counted on the server instead of downloading every record.
          FutureBuilder<int>(
            future: UniversityAdminService().countManagedRecords(),
            builder: (context, countSnapshot) {
              return Builder(
                builder: (context) {
                  final managedRecords = countSnapshot.data;

                  return StreamBuilder<QuerySnapshot>(
                    stream: UniversityAdminService().streamPendingUserActivations(),
                    builder: (context, pendingSnapshot) {
                      int pendingOps = pendingSnapshot.hasData ? pendingSnapshot.data!.docs.length : 0;

                      return StreamBuilder<QuerySnapshot>(
                        stream: UniversityAdminService().streamDepartments(),
                        builder: (context, deptSnapshot) {
                          int deptCount = deptSnapshot.hasData ? deptSnapshot.data!.docs.length : 0;

                          return LayoutBuilder(
                            builder: (context, constraints) {
                              int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                              return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: crossAxisCount, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                                children: [
                                  SummaryStatCard(title: 'Active Departments', value: SummaryStatCard.of(deptSnapshot, '$deptCount Depts'), icon: Icons.folder_special_outlined, onTap: DashboardNav.tap(const ['Academic Management']) ?? () => showScopeDialog(context)),
                                  SummaryStatCard(title: 'Pending Activations', value: SummaryStatCard.of(pendingSnapshot, '$pendingOps Pending'), icon: Icons.pending_actions_outlined, onTap: DashboardNav.tap(const ['User Management']) ?? () => showScopeDialog(context)),
                                  SummaryStatCard(title: 'Managed Records', value: SummaryStatCard.of(countSnapshot, '$managedRecords Records'), icon: Icons.table_chart_outlined, onTap: DashboardNav.students() ?? () => showScopeDialog(context)),
                                  SummaryStatCard(title: 'Access Scope', value: AppSession().universityName ?? 'University', icon: Icons.domain_outlined, onTap: () => showScopeDialog(context)),
                                ],
                              );
                            },
                          );
                        }
                      );
                    }
                  );
                }
              );
            }
          ),
          const SizedBox(height: 32),

          // 2. Responsive Dashboard Layout
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 1024;

              if (isDesktop) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        children: [
                          _buildPendingOperationsQueue(context),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          _buildQuickShortcutsCard(context),
                          const SizedBox(height: 32),
                          _buildDelegatedActivityLog(context),
                        ],
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  _buildQuickShortcutsCard(context),
                  const SizedBox(height: 32),
                  _buildPendingOperationsQueue(context),
                  const SizedBox(height: 32),
                  _buildDelegatedActivityLog(context),
                ],
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  // --- Quick Shortcuts ---
  Widget _buildQuickShortcutsCard(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Admin Panel Shortcuts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (icon, label, page) in const [
              (Icons.people_outline, 'Users & Students', 'User Management'),
              (Icons.admin_panel_settings_outlined, 'Positions & Roles', 'Positions & Roles'),
              (Icons.account_balance_outlined, 'Departments & Programs', 'Academic Management'),
              (Icons.menu_book_outlined, 'Course Sections', 'Course Sections'),
              (Icons.history_outlined, 'Audit Logs', 'Audit Logs'),
            ])
              if (availablePages.contains(page)) _ActionChip(icon: icon, label: label, onTap: () => onOpen(page)),
          ],
        ),
      ],
    );
  }

  // --- Pending Operations Queue ---
  Widget _buildPendingOperationsQueue(BuildContext context) {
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
          const Text('Pending Operations Queue', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: UniversityAdminService().streamPendingUserActivations(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SkeletonList();
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return const EmptyState(
                  icon: Icons.task_alt_outlined,
                  message: 'No pending operations in queue.',
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                separatorBuilder: (context, index) => const Divider(height: 20),
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final name = data['fullName'] ?? 'New Account';
                  final role = data['rbacRole'] ?? data['role'] ?? 'User';

                  return Row(
                    children: [
                      const Icon(Icons.task_alt, color: AppColors.textPrimary, size: 20),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Account Activation: $name', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            const SizedBox(height: 2),
                            Text('Role: $role • Method: ${data['activationMethod'] ?? 'Invitation'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Pending',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // --- Delegated Activity Log ---
  Widget _buildDelegatedActivityLog(BuildContext context) {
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
          const Text('Recent Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          // The latest audit-log entries this admin is allowed to see.
          StreamBuilder<List<AuditLogEntry>>(
            stream: AuditService().streamVisible(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SkeletonLines();
              final entries = snapshot.data!.take(5).toList();
              if (entries.isEmpty) {
                return const Text('No recent activity in your areas.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary));
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final e in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '• ${e.action}: ${e.target} — ${e.actor}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.textPrimary),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
