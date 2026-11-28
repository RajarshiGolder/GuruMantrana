// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/models/attention.dart';
import '../../shared/password_dialogs.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/empty_state.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import 'widgets/add_user_dialog.dart';
import 'widgets/add_student_dialog.dart';

class UserManagementPage extends StatelessWidget {
  const UserManagementPage({super.key});

  void _showAddUserDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AddUserDialog();
      },
    );
  }

  void _showAddStudentDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AddStudentDialog();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final rbac = RbacService();
    final canAddStudent = rbac.can('students', RbacAction.create);
    final canAddUser = rbac.can('users', RbacAction.create);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 650;
              
              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AdminPageHeader(
                      title: 'User Management',
                      description: 'Manage university mentors, department coordinators, and student records.',
                    ),
                    Row(
                      children: [
                        if (canAddStudent) Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showAddStudentDialog(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.school_outlined, size: 18),
                            label: const Text('Add Student', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                        ),
                        if (canAddStudent && canAddUser) const SizedBox(width: 8),
                        if (canAddUser) Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _showAddUserDialog(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.textPrimary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.person_add_outlined, size: 18),
                            label: const Text('Add User', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: AdminPageHeader(
                      title: 'User Management',
                      description: 'Manage university mentors, department coordinators, and student records.',
                    ),
                  ),
                  Row(
                    children: [
                      if (canAddStudent) OutlinedButton.icon(
                        onPressed: () => _showAddStudentDialog(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          backgroundColor: AppColors.inputBackground,
                          side: const BorderSide(color: AppColors.containerBorder),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.school_outlined, size: 18),
                        label: const Text('Add Student Record', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      ),
                      if (canAddStudent && canAddUser) const SizedBox(width: 12),
                      if (canAddUser) ElevatedButton.icon(
                        onPressed: () => _showAddUserDialog(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.textPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.person_add_outlined, size: 18),
                        label: const Text('Add User', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          StreamBuilder<QuerySnapshot>(
            stream: UniversityAdminService().streamEmployees(),
            builder: (context, empSnapshot) {
              int empCount = empSnapshot.hasData ? empSnapshot.data!.docs.length : 0;
              int mentorCount = empSnapshot.hasData ? empSnapshot.data!.docs.where((d) => (d.data() as Map<String, dynamic>)['roleId'] == RbacService.mentorId).length : 0;
              int coordCount = empSnapshot.hasData ? empSnapshot.data!.docs.where((d) => (d.data() as Map<String, dynamic>)['role'] == 'Department Coordinator').length : 0;
              
              return StreamBuilder<QuerySnapshot>(
                stream: UniversityAdminService().streamStudents(),
                builder: (context, stdSnapshot) {
                  int stdCount = stdSnapshot.hasData ? stdSnapshot.data!.docs.length : 0;

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                      return GridView.count(
                        crossAxisCount: crossAxisCount,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 16.0,
                        mainAxisSpacing: 16.0,
                        childAspectRatio: 2.0,
                        children: [
                          SummaryStatCard(title: 'Total Employees', value: empCount.toString(), icon: Icons.person_outline),
                          SummaryStatCard(title: 'Total Mentors', value: mentorCount.toString(), icon: Icons.people_outline),
                          SummaryStatCard(title: 'Total Dept Coordinators', value: coordCount.toString(), icon: Icons.admin_panel_settings_outlined),
                          SummaryStatCard(title: 'Total Students', value: stdCount.toString(), icon: Icons.school_outlined),
                        ],
                      );
                    },
                  );
                }
              );
            }
          ),
          const SizedBox(height: 32),
          
          DefaultTabController(
            length: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.border, width: 2)),
                  ),
                  child: const TabBar(
                    isScrollable: true,
                    labelColor: AppColors.textPrimary,
                    unselectedLabelColor: AppColors.textSecondary,
                    indicatorColor: AppColors.accent,
                    indicatorWeight: 3,
                    labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    tabs: [
                      Tab(text: 'University Employees'),
                      Tab(text: 'Enrolled Students'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                SizedBox(
                  height: 600, // Fixed height or expanded based on parent
                  child: TabBarView(
                    children: [
                      _buildEmployeeTable(context),
                      _buildStudentTable(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildEmployeeTable(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamEmployees(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        }
        
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.person_search_outlined,
            message: 'No employee records found.',
          );
        }

        return FilterableList<QueryDocumentSnapshot>(
          fillHeight: true,
          items: docs,
          searchHint: 'Search name, email, employee ID',
          searchText: (d) {
            final m = d.data() as Map<String, dynamic>;
            return '${m['fullName']} ${m['email']} ${m['employeeId']} ${m['designation']} ${m['department']} ${m['role']}';
          },
          filters: [
            ListFilter('Department', (d) => '${(d.data() as Map)['department'] ?? ''}'),
            ListFilter('Role', (d) => '${(d.data() as Map)['role'] ?? ''}'),
            ListFilter('Employment status', (d) => '${(d.data() as Map)['employmentStatus'] ?? 'Unknown'}'),
          ],
          sorts: [
            ListSort('Name', (d) => (d.data() as Map)['fullName'] as String?),
            ListSort('Department', (d) => (d.data() as Map)['department'] as String?),
            ListSort('Designation', (d) => (d.data() as Map)['designation'] as String?),
            ListSort('Joining date', (d) => ((d.data() as Map)['joiningDate'] as Timestamp?)?.toDate()),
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
                    DataColumn(label: Expanded(child: Text('Employee', style: TextStyle(fontWeight: FontWeight.w600)))),
                    DataColumn(label: Text('Contact', style: TextStyle(fontWeight: FontWeight.w600))),
                    DataColumn(label: Text('Placement', style: TextStyle(fontWeight: FontWeight.w600))),
                    DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w600))),
                    DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.w600))),
                  ],
                  rows: docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final isActive = data['employmentStatus'] == 'Active';
                    
                    return DataRow(
                      cells: [
                        DataCell(
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.accent,
                                child: Text(
                                  data['fullName'] != null && data['fullName'].isNotEmpty ? data['fullName'][0].toUpperCase() : 'E',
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
                              Text('${data['designation']} • ${data['role']}', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                              const SizedBox(height: 4),
                              Text('Dept: ${data['department'] ?? 'None'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
                              data['employmentStatus'] ?? 'Unknown',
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
                              if (val == 'edit') {
                                showDialog(context: context, builder: (_) => AddUserDialog(existingAdmin: data, docId: doc.id, role: data['role'] ?? 'Employee'));
                              } else if (val == 'password') {
                                showUserPasswordDialog(context, doc.id, data);
                              }
                            },
                            enabled: RbacService().can('users', RbacAction.edit),
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit Employee', style: TextStyle(fontSize: 13))),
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
    );
  }

  Widget _buildStudentTable(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamStudents(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        }
        
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.school_outlined,
            message: 'No student records found.',
          );
        }

        return FilterableList<QueryDocumentSnapshot>(
          fillHeight: true,
          items: docs,
          searchHint: 'Search name, student ID, email',
          searchText: (d) {
            final m = d.data() as Map<String, dynamic>;
            return '${m['fullName']} ${m['studentId']} ${m['email']} ${m['department']} ${m['program']}';
          },
          filters: [
            ListFilter('Department', (d) => '${(d.data() as Map)['department'] ?? ''}'),
            ListFilter('Program', (d) => '${(d.data() as Map)['program'] ?? ''}'),
            ListFilter('Status', (d) => '${(d.data() as Map)['studentStatus'] ?? 'Active'}'),
            ListFilter('Attention', (d) => AttentionLevel.label(effectiveAttentionLevel(d.data() as Map<String, dynamic>))),
          ],
          sorts: [
            ListSort('Name', (d) => (d.data() as Map)['fullName'] as String?),
            ListSort('Student ID', (d) => (d.data() as Map)['studentId'] as String?),
            ListSort('Department', (d) => (d.data() as Map)['department'] as String?),
            ListSort('Attention (worst first)', (d) => AttentionLevel.rank(effectiveAttentionLevel(d.data() as Map<String, dynamic>)), descending: true),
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
                    DataColumn(label: Expanded(child: Text('Student', style: TextStyle(fontWeight: FontWeight.w600)))),
                    DataColumn(label: Text('Program & Dept', style: TextStyle(fontWeight: FontWeight.w600))),
                    DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w600))),
                    DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.w600))),
                  ],
                  rows: docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final isActive = data['studentStatus'] == 'Active';
                    
                    return DataRow(
                      cells: [
                        DataCell(
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.accent,
                                child: Text(
                                  data['fullName'] != null && data['fullName'].isNotEmpty ? data['fullName'][0].toUpperCase() : 'S',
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
                                    Text('ID: ${data['studentId'] ?? 'N/A'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
                              Text('${data['program']} • ${data['batch']}', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                              const SizedBox(height: 4),
                              Text('Dept: ${data['department'] ?? 'None'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
                              data['studentStatus'] ?? 'Unknown',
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
                              if (val == 'delete') {
                                // Add delete student logic
                              } else if (val == 'password') {
                                showStudentPasswordDialog(context, data);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit Record', style: TextStyle(fontSize: 13))),
                              PopupMenuItem(value: 'password', child: Text('Set / Reset Password', style: TextStyle(fontSize: 13))),
                              PopupMenuDivider(),
                              PopupMenuItem(value: 'delete', child: Text('Delete Record', style: TextStyle(fontSize: 13, color: Colors.redAccent))),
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
    );
  }
}
