// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/filterable_list.dart';
import '../../shared/password_dialogs.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/empty_state.dart';
import '../user_management/widgets/add_user_dialog.dart';
import '../../shared/mentoring_widgets.dart';

class ManageAdminsPage extends StatelessWidget {
  const ManageAdminsPage({super.key});

  void _showAddAdminDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => const AddUserDialog(role: 'Admin Panel Member'));
  }

  static Future<void> _run(BuildContext context, Future<void> Function() action, String done) async {
    try {
      await action();
      if (context.mounted) showResult(context, done);
    } catch (e) {
      if (context.mounted) showResult(context, errorText(e), error: true);
    }
  }

  static Future<void> _confirmSuspend(BuildContext context, String docId, Map<String, dynamic> data, {required bool suspend}) async {
    final name = '${data['fullName'] ?? 'this member'}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(suspend ? 'Suspend $name?' : 'Reactivate $name?'),
        content: Text(
          suspend
              ? 'They are signed out of every request at once and cannot sign in until you reactivate the account.'
              : 'They will be able to sign in again with their current password.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(suspend ? 'Suspend' : 'Reactivate')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, () => UniversityAdminService().setAdminSuspended(docId, suspend), suspend ? '$name suspended.' : '$name reactivated.');
  }

  static Future<void> _confirmRevoke(BuildContext context, String docId, Map<String, dynamic> data) async {
    final name = '${data['fullName'] ?? 'this member'}';
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Revoke access for $name?'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Their admin position is removed and they can no longer sign in. '
                'The account record and its audit history are kept, and you can reinstate them later.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(controller: reason, decoration: mentoringInput('Reason (optional)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
    final text = reason.text;
    reason.dispose();
    if (ok != true || !context.mounted) return;
    await _run(context, () => UniversityAdminService().revokeAdmin(docId, reason: text), 'Access revoked for $name.');
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 650) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AdminPageHeader(
                      title: 'Manage Admins',
                      description: 'Appoint Admin Panel Members and define their administrative roles.',
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _showAddAdminDialog(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.textPrimary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            ),
                            icon: const Icon(Icons.person_add_alt_1, size: 18),
                            label: const Text('Add Admin Panel Member', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: AdminPageHeader(
                      title: 'Manage Admins',
                      description: 'Appoint Admin Panel Members and define their administrative roles.',
                    ),
                  ),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _showAddAdminDialog(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.textPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        ),
                        icon: const Icon(Icons.person_add_alt_1, size: 18),
                        label: const Text('Add Admin Panel Member', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 32),
          _buildAdminsTable(),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildAdminsTable() {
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
          const Text('Appointed Admin Panel Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: UniversityAdminService().streamAdminPanelMembers(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SkeletonTable();
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error loading admins: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
              }
              
              final docs = snapshot.data?.docs ?? [];
              
              if (docs.isEmpty) {
                return const EmptyState(
                  icon: Icons.shield_outlined,
                  message: 'No Admin Panel Members appointed yet.',
                );
              }

              return FilterableList<QueryDocumentSnapshot>(
                items: docs,
                searchHint: 'Search name, email, ID',
                searchText: (d) {
                  final m = d.data() as Map<String, dynamic>;
                  return '${m['fullName']} ${m['email']} ${m['employeeId']} ${m['role']}';
                },
                filters: [
                  ListFilter('Position', (d) => '${(d.data() as Map)['role'] ?? ''}'),
                  ListFilter('Account status', (d) => '${(d.data() as Map)['accountStatus'] ?? 'Unknown'}'),
                ],
                sorts: [
                  ListSort('Name', (d) => (d.data() as Map)['fullName'] as String?),
                  ListSort('Position', (d) => (d.data() as Map)['role'] as String?),
                  ListSort('Newest added', (d) => ((d.data() as Map)['createdAt'] as Timestamp?)?.toDate(), descending: true),
                ],
                builder: (context, docs) => 
LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: constraints.maxWidth),
                      child: DataTable(
                        dataRowMaxHeight: 72.0,
                        dataRowMinHeight: 72.0,
                        horizontalMargin: 16.0,
                        columnSpacing: 24.0,
                        headingRowColor: WidgetStateProperty.all(AppColors.background),
                        columns: const [
                          DataColumn(label: Expanded(child: Text('Admin Details', style: TextStyle(fontWeight: FontWeight.w600)))),
                          DataColumn(label: Text('Contact Info', style: TextStyle(fontWeight: FontWeight.w600))),
                          DataColumn(label: Text('Role Context', style: TextStyle(fontWeight: FontWeight.w600))),
                          DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w600))),
                          DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.w600))),
                        ],
                        rows: docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final isActive = data['accountStatus'] == 'Active';
                          final isSuspended = data['accountStatus'] == 'Suspended';
                          final isRevoked = data['roleTier'] == UniversityAdminService.revokedTier;
                          
                          return DataRow(
                            cells: [
                              DataCell(
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppColors.accent,
                                      child: Text(
                                        data['fullName'] != null && data['fullName'].isNotEmpty ? data['fullName'][0].toUpperCase() : 'A',
                                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(data['fullName'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: 2),
                                          Text('ID: ${data['employeeId'] ?? 'N/A'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(data['email'] ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Text(data['phone'] ?? 'N/A', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              DataCell(
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(data['role'] ?? 'Unassigned Role', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Text('Dept: ${data['department'] ?? 'Global'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isActive ? Colors.green.shade50 : Colors.orange.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    data['accountStatus'] ?? 'Pending',
                                    style: TextStyle(
                                      fontSize: 12, 
                                      fontWeight: FontWeight.w600, 
                                      color: isActive ? Colors.green.shade900 : Colors.orange.shade900,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                PopupMenuButton<String>(
                                  onSelected: (val) {
                                    if (val == 'edit') {
                                      showDialog(context: context, builder: (_) => AddUserDialog(existingAdmin: data, docId: doc.id, role: 'Admin Panel Member'));
                                    } else if (val == 'password') {
                                      showUserPasswordDialog(context, doc.id, data);
                                    } else if (val == 'suspend' || val == 'activate') {
                                      _confirmSuspend(context, doc.id, data, suspend: val == 'suspend');
                                    } else if (val == 'revoke') {
                                      _confirmRevoke(context, doc.id, data);
                                    } else if (val == 'reinstate') {
                                      _run(context, () => UniversityAdminService().reinstateAdmin(doc.id), '${data['fullName'] ?? 'Member'} reinstated.');
                                    }
                                  },
                                  itemBuilder: (context) => isRevoked
                                      ? const [
                                          PopupMenuItem(value: 'reinstate', child: Text('Reinstate Access', style: TextStyle(fontSize: 13))),
                                        ]
                                      : [
                                          const PopupMenuItem(value: 'edit', child: Text('Edit Member Profile', style: TextStyle(fontSize: 13))),
                                          const PopupMenuItem(value: 'password', child: Text('Set / Reset Password', style: TextStyle(fontSize: 13))),
                                          isSuspended
                                              ? const PopupMenuItem(value: 'activate', child: Text('Reactivate Account', style: TextStyle(fontSize: 13)))
                                              : const PopupMenuItem(value: 'suspend', child: Text('Suspend Account', style: TextStyle(fontSize: 13))),
                                          const PopupMenuDivider(),
                                          const PopupMenuItem(value: 'revoke', child: Text('Revoke Access', style: TextStyle(fontSize: 13, color: Colors.redAccent))),
                                        ],
                                  icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
              );
            },
          ),
        ],
      ),
    );
  }
}
