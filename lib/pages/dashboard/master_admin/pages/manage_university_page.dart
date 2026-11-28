// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/filterable_list.dart';
import '../../shared/password_dialogs.dart';
import '../../../../core/constants/app_colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/services/master_admin_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/empty_state.dart';

class ManageUniversityPage extends StatefulWidget {
  const ManageUniversityPage({super.key});

  @override
  State<ManageUniversityPage> createState() => _ManageUniversityPageState();
}

class _ManageUniversityPageState extends State<ManageUniversityPage> {

  void _showReissueDialog(String id, String name) {
    String selectedDuration = '12 Months';
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Reissue Subscription', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.textPrimary)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Extend service duration for $name.', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    // ignore: deprecated_member_use
                    value: selectedDuration,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.inputBackground,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    ),
                    items: ['6 Months', '12 Months', '24 Months'].map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedDuration = val);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
                ElevatedButton(
                  onPressed: isSubmitting ? null : () async {
                    setState(() => isSubmitting = true);
                    final months = int.parse(selectedDuration.split(' ')[0]);
                    await MasterAdminService().reissueUniversitySubscription(id, months);
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Subscription extended successfully for $months months.')));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isSubmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary)) : const Text('Confirm Reissue'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  void _showDeleteDialog(String id, String name) {
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Delete University', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: Colors.redAccent)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Are you sure you want to permanently delete "$name"?', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  const Text('This action will erase all associated tenant data and admin accounts. This cannot be undone.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
                ElevatedButton(
                  onPressed: isSubmitting ? null : () async {
                    setState(() => isSubmitting = true);
                    await MasterAdminService().deleteUniversityTenant(id);
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('University tenant deleted successfully.')));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade50,
                    foregroundColor: Colors.redAccent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isSubmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.redAccent)) : const Text('Delete Permanently'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHeader(
            title: 'Manage Universities',
            description: 'View and manage all registered university tenants on the Mantrana platform.',
          ),
          const SizedBox(height: 16),
          
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Registered Universities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                StreamBuilder<QuerySnapshot>(
                  stream: MasterAdminService().streamUniversities(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(),
                      ));
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error loading universities: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
                    }
                    
                    final docs = snapshot.data?.docs ?? [];
                    
                    if (docs.isEmpty) {
                      return const EmptyState(
                        icon: Icons.account_balance_outlined,
                        message: 'No registered university tenants found.',
                      );
                    }

                    // Evaluate expiry immediately before rendering
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      MasterAdminService().evaluateUniversityExpiryStatus(snapshot.data!);
                    });

                    return FilterableList<QueryDocumentSnapshot>(
                      items: docs,
                      searchHint: 'Search university, contact, email',
                      searchText: (d) {
                        final m = d.data() as Map<String, dynamic>;
                        return '${m['name']} ${m['contactPerson']} ${m['email']} ${d.id}';
                      },
                      filters: [ListFilter('Status', (d) => '${(d.data() as Map)['status'] ?? 'Unknown'}')],
                      sorts: [
                        ListSort('Name', (d) => (d.data() as Map)['name'] as String?),
                        ListSort('Newest registered', (d) => ((d.data() as Map)['createdAt'] as Timestamp?)?.toDate(), descending: true),
                        ListSort('Expiry date', (d) => ((d.data() as Map)['expiryDate'] as Timestamp?)?.toDate()),
                        ListSort('Status', (d) => (d.data() as Map)['status'] as String?),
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
                                DataColumn(label: Expanded(child: Text('University Details', style: TextStyle(fontWeight: FontWeight.w600)))),
                                DataColumn(label: Text('Admin Contact', style: TextStyle(fontWeight: FontWeight.w600))),
                                DataColumn(label: Text('Subscription', style: TextStyle(fontWeight: FontWeight.w600))),
                                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w600))),
                                DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.w600))),
                              ],
                              rows: docs.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final isActive = data['status'] == 'Active';
                                
                                final expiry = data['expiryDate'] as Timestamp?;
                                final expiryStr = expiry != null ? '${expiry.toDate().day}/${expiry.toDate().month}/${expiry.toDate().year}' : 'N/A';
                                
                                final issue = data['issueDate'] as Timestamp?;
                                final issueStr = issue != null ? '${issue.toDate().day}/${issue.toDate().month}/${issue.toDate().year}' : 'N/A';

                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.account_balance, color: AppColors.textPrimary, size: 16),
                                              const SizedBox(width: 8),
                                              Flexible(child: Text(data['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text('ID: ${doc.id}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(data['contactPerson'] ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                          const SizedBox(height: 4),
                                          Text('${data['email']} • ${data['phone']}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text('Expires: $expiryStr', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                          const SizedBox(height: 4),
                                          Text('Issued: $issueStr', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isActive ? Colors.green.shade50 : Colors.red.shade50,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          data['status'] ?? 'Unknown',
                                          style: TextStyle(
                                            fontSize: 12, 
                                            fontWeight: FontWeight.w600, 
                                            color: isActive ? Colors.green.shade900 : Colors.red.shade900,
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      PopupMenuButton<String>(
                                        onSelected: (val) {
                                          if (val == 'suspend') {
                                            MasterAdminService().updateUniversityStatus(doc.id, 'Suspended');
                                          } else if (val == 'activate') {
                                            MasterAdminService().updateUniversityStatus(doc.id, 'Active');
                                          } else if (val == 'reissue') {
                                            _showReissueDialog(doc.id, data['name'] ?? 'Unknown');
                                          } else if (val == 'password') {
                                            showUniversityAdminPasswordDialog(context, doc.id);
                                          } else if (val == 'delete') {
                                            _showDeleteDialog(doc.id, data['name'] ?? 'Unknown');
                                          }
                                        },
                                        itemBuilder: (context) => [
                                          PopupMenuItem(
                                            value: isActive ? 'suspend' : 'activate',
                                            child: Text(isActive ? 'Suspend Tenant' : 'Activate Tenant', style: const TextStyle(fontSize: 13)),
                                          ),
                                          const PopupMenuItem(
                                            value: 'reissue',
                                            child: Text('Reissue Subscription', style: TextStyle(fontSize: 13)),
                                          ),
                                          const PopupMenuItem(
                                            value: 'password',
                                            child: Text('University Admin Password', style: TextStyle(fontSize: 13)),
                                          ),
                                          const PopupMenuDivider(),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Delete Data', style: TextStyle(fontSize: 13, color: Colors.redAccent)),
                                          ),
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
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
