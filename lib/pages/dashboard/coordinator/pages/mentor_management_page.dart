// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/filterable_list.dart';
import '../../shared/password_dialogs.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/bulk_import.dart';
import '../../shared/bulk_import_dialog.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/empty_state.dart';
import '../../shared/no_department_notice.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../../../core/session/app_session.dart';
import '../../admin/user_management/widgets/add_user_dialog.dart';

class MentorManagementPage extends StatefulWidget {
  const MentorManagementPage({super.key});

  @override
  State<MentorManagementPage> createState() => _MentorManagementPageState();
}

class _MentorManagementPageState extends State<MentorManagementPage> {

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 16,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Teachers', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    AppSession().departmentName == null
                        ? 'View and manage teachers.'
                        : 'Teachers of ${AppSession().departmentName}. Teachers also mentor the students assigned to them.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              if (RbacService().can('mentors', RbacAction.create) && !UniversityAdminService().isMissingDepartment)
                Wrap(spacing: 12, runSpacing: 12, children: [
                const ImportCsvButton(only: ImportKind.employees),
                ElevatedButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => const AddUserDialog(role: 'Mentor'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.person_add_outlined, size: 18),
                  label: const Text('Add Teacher', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                ]),
            ],
          ),
          if (UniversityAdminService().isMissingDepartment) ...[
            const SizedBox(height: 16),
            const NoDepartmentNotice(),
          ],
          const SizedBox(height: 32),

          // Realtime Mentor DataTable (search, filters and sorting inside)
          _buildMentorTable(),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  final _teachersStream = UniversityAdminService().streamMentors();

  /// How many students each teacher mentors, counted on the server (no
  /// student list is downloaded).
  Widget _buildMentorTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: _teachersStream,
      builder: (context, teacherSnap) {
        if (!teacherSnap.hasData && !teacherSnap.hasError) return const SkeletonTable();
        return FutureBuilder<Map<String, int>>(
          future: UniversityAdminService().menteeCounts([for (final d in teacherSnap.data?.docs ?? const <QueryDocumentSnapshot>[]) d.id]),
          builder: (context, counts) =>
              !counts.hasData && !counts.hasError ? const SkeletonTable() : _buildMentorTableWith(counts.data ?? const {}),
        );
      },
    );
  }

  Widget _buildMentorTableWith(Map<String, int> menteeCounts) {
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
          const Text('Department Teachers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: _teachersStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SkeletonTable();
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error loading mentors: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
              }

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return const EmptyState(icon: Icons.badge_outlined, message: 'No teachers in this department yet.');
              }

              return FilterableList<QueryDocumentSnapshot>(
                items: docs,
                searchHint: 'Search teacher name, ID or email',
                searchText: (d) {
                  final m = d.data() as Map<String, dynamic>;
                  return '${m['fullName']} ${m['employeeId']} ${m['email']} ${m['designation']}';
                },
                filters: [
                  ListFilter('Designation', (d) => '${(d.data() as Map)['designation'] ?? ''}'),
                  ListFilter('Employment status', (d) => '${(d.data() as Map)['employmentStatus'] ?? 'Active'}'),
                ],
                sorts: [
                  ListSort('Name', (d) => (d.data() as Map)['fullName'] as String?),
                  ListSort('Most mentees', (d) => menteeCounts[d.id] ?? 0, descending: true),
                  ListSort('Designation', (d) => (d.data() as Map)['designation'] as String?),
                ],
                builder: (context, filtered) => 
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
                          DataColumn(label: Expanded(child: Text('Teacher', style: TextStyle(fontWeight: FontWeight.w600)))),
                          DataColumn(label: Text('Contact', style: TextStyle(fontWeight: FontWeight.w600))),
                          DataColumn(label: Text('Placement', style: TextStyle(fontWeight: FontWeight.w600))),
                          DataColumn(label: Text('Mentees', style: TextStyle(fontWeight: FontWeight.w600))),
                          DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w600))),
                          DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.w600))),
                        ],
                        rows: filtered.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final status = (data['employmentStatus'] as String?) ?? 'Active';
                          final isActive = status == 'Active';
                          final assignedCount = menteeCounts[doc.id] ?? 0;

                          return DataRow(
                            cells: [
                              DataCell(
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppColors.accent,
                                      child: Text(
                                        data['fullName'] != null && data['fullName'].toString().isNotEmpty ? data['fullName'][0].toUpperCase() : 'M',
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
                                          Text('ID: ${data['employeeId'] ?? doc.id}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
                                    Text('${data['designation'] ?? 'Teacher'}', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Text('Dept: ${data['department'] ?? '—'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '$assignedCount mentee${assignedCount == 1 ? '' : 's'}',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                  ),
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
                                    status,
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
                                      showDialog(context: context, builder: (_) => AddUserDialog(existingAdmin: data, docId: doc.id, role: data['role'] ?? 'Mentor'));
                                    } else if (val == 'password') {
                                      showUserPasswordDialog(context, doc.id, data);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Edit Teacher', style: TextStyle(fontSize: 13))),
                                    PopupMenuItem(value: 'password', child: Text('Set / Reset Password', style: TextStyle(fontSize: 13))),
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
