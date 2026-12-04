// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/models/attention.dart';
import '../../shared/password_dialogs.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';
import '../../shared/empty_state.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import 'widgets/add_user_dialog.dart';
import 'widgets/add_student_dialog.dart';
import 'widgets/student_archive_actions.dart';
import '../../shared/bulk_import_dialog.dart';
import '../../shared/student_data_table.dart';
import '../../shared/student_pager.dart';
import '../../../../core/models/student_counts.dart';
import '../../../../core/models/student_figures.dart';
import '../../../../core/models/mentoring_score.dart';

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  /// Set by a tapped card here, or on the dashboard (which opens the
  /// student table).
  ListPreset? _studentPreset = DashboardNav.take('User Management');
  ListPreset? _employeePreset;
  late int _tab = _studentPreset == null ? 0 : 2;

  /// A new number remakes the tabs, so a tapped card can switch tabs.
  int _tabVersion = 0;

  void _showEmployees(Map<String, String> filters) => setState(() {
        _employeePreset = ListPreset(filters);
        _tab = 0;
        _tabVersion++;
      });

  void _showStudents(Map<String, String> filters) => setState(() {
        _studentPreset = ListPreset(filters);
        _tab = 2;
        _tabVersion++;
      });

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
                    if (canAddStudent || canAddUser) ...[
                      const SizedBox(height: 8),
                      const SizedBox(width: double.infinity, child: ImportCsvButton()),
                    ],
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
                      if (canAddStudent || canAddUser) ...[const ImportCsvButton(), const SizedBox(width: 12)],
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
              
              // Counted on the server, not by loading every student.
              return FutureBuilder<StudentCounts?>(
                future: UniversityAdminService().studentCounts(),
                builder: (context, stdSnapshot) {
                  final stdCount = stdSnapshot.data?.total;

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                      return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: crossAxisCount, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                        children: [
                          SummaryStatCard(title: 'Total Employees', value: SummaryStatCard.of(empSnapshot, '$empCount'), icon: Icons.person_outline, onTap: () => _showEmployees({})),
                          SummaryStatCard(title: 'Total Mentors', value: SummaryStatCard.of(empSnapshot, '$mentorCount'), icon: Icons.people_outline, onTap: () => _showEmployees({'Role': 'Teacher'})),
                          SummaryStatCard(title: 'Total Dept Coordinators', value: SummaryStatCard.of(empSnapshot, '$coordCount'), icon: Icons.admin_panel_settings_outlined, onTap: () => _showEmployees({'Role': 'Department Coordinator'})),
                          SummaryStatCard(title: 'Total Students', value: stdCount != null ? '$stdCount' : stdSnapshot.connectionState == ConnectionState.done ? '—' : SummaryStatCard.loading, icon: Icons.school_outlined, onTap: () => _showStudents({})),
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
            key: ValueKey(_tabVersion),
            initialIndex: _tab,
            length: 4,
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
                      Tab(text: 'Student Data Table'),
                      Tab(text: 'Archived Students'),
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
                      // Every student detail at once, sortable and filterable
                      // by column; loaded 100 at a time.
                      SingleChildScrollView(
                        child: StudentPager(
                          preset: _studentPreset,
                          onClearPreset: () => _showStudents({}),
                          builder: (context, docs, complete) => StudentDataTable(
                            preset: _studentPreset,
                            height: 440,
                            students: [for (final d in docs) MapEntry(d.id, d.data() as Map<String, dynamic>)],
                          ),
                        ),
                      ),
                      _buildStudentTable(context, archived: true),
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
          return const SkeletonTable();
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
          preset: _employeePreset,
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
            ListFilter('Designation', (d) => '${(d.data() as Map)['designation'] ?? ''}'),
          ],
          sorts: [
            ListSort('Name', (d) => (d.data() as Map)['fullName'] as String?),
            ListSort('Employee ID', (d) => (d.data() as Map)['employeeId'] as String?),
            ListSort('Department', (d) => (d.data() as Map)['department'] as String?),
            ListSort('Role', (d) => (d.data() as Map)['role'] as String?),
            ListSort('Designation', (d) => (d.data() as Map)['designation'] as String?),
            ListSort('Employment status', (d) => (d.data() as Map)['employmentStatus'] as String?),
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

  Widget _buildStudentTable(BuildContext context, {bool archived = false}) {
    final rbac = RbacService();
    final canEdit = rbac.can('students', RbacAction.edit);
    final canArchive = rbac.can('students', RbacAction.delete);

    // Enrolled students: loaded 100 at a time (search finds anyone).
    if (!archived) {
      return SingleChildScrollView(
        child: StudentPager(builder: (context, docs, complete) => _studentList(context, docs, archived: false, canEdit: canEdit, canArchive: canArchive)),
      );
    }
    // Archived students are few: all of them.
    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamStudents(archived: true),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SkeletonTable();
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        }
        return SingleChildScrollView(
          child: _studentList(context, snapshot.data?.docs ?? [], archived: true, canEdit: canEdit, canArchive: canArchive),
        );
      },
    );
  }

  Widget _studentList(BuildContext context, List<QueryDocumentSnapshot> docs,
      {required bool archived, required bool canEdit, required bool canArchive}) {
        if (docs.isEmpty) {
          return EmptyState(
            icon: archived ? Icons.inventory_2_outlined : Icons.school_outlined,
            message: archived ? 'No archived students. Archived records appear here and can be restored.' : 'No student records found.',
          );
        }

        return FilterableList<QueryDocumentSnapshot>(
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
            ListFilter(PresetKey.risk, (d) => AttentionLevel.label(effectiveAttentionLevel(d.data() as Map<String, dynamic>)), groups: FilterGroups.risk),
            ListFilter('Semester', (d) => '${(d.data() as Map)['currentSemester'] ?? ''}'),
            ListFilter('Batch', (d) => '${(d.data() as Map)['batch'] ?? ''}'),
            ListFilter('Mentor assignment', (d) => (d.data() as Map)['assignedMentorId'] == null ? 'Unassigned' : 'Assigned'),
          ],
          sorts: [
            ListSort('Name', (d) => (d.data() as Map)['fullName'] as String?),
            ListSort('Student ID', (d) => (d.data() as Map)['studentId'] as String?),
            ListSort('Department', (d) => (d.data() as Map)['department'] as String?),
            ListSort('CGPA (lowest first)', (d) => StudentFigures.cgpa(d.data() as Map<String, dynamic>)),
            ListSort('Mentoring score (lowest first)', (d) => MentoringScore.of(d.data() as Map<String, dynamic>)),
            ListSort('Attention (worst first)', (d) => AttentionLevel.rank(effectiveAttentionLevel(d.data() as Map<String, dynamic>)), descending: true),
            ListSort('Fee due (highest first)', (d) => StudentFigures.feeDue(d.data() as Map<String, dynamic>), descending: true),
            ListSort('Semester', (d) => (d.data() as Map)['currentSemester'] as String?),
            ListSort('Batch', (d) => (d.data() as Map)['batch'] as String?),
            ListSort('Program', (d) => (d.data() as Map)['program'] as String?),
            ListSort('Mentor', (d) => (d.data() as Map)['assignedMentorName'] as String?),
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
                              if (val == 'edit') {
                                showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (_) => AddStudentDialog(docId: doc.id, existing: data),
                                );
                              } else if (val == 'archive') {
                                confirmArchiveStudent(context, doc.id, data);
                              } else if (val == 'restore') {
                                restoreStudent(context, doc.id, data);
                              } else if (val == 'password') {
                                showStudentPasswordDialog(context, data);
                              }
                            },
                            itemBuilder: (context) => archived
                                ? [
                                    if (canEdit)
                                      const PopupMenuItem(value: 'restore', child: Text('Restore Student', style: TextStyle(fontSize: 13))),
                                  ]
                                : [
                                    if (canEdit)
                                      const PopupMenuItem(value: 'edit', child: Text('Edit Record', style: TextStyle(fontSize: 13))),
                                    const PopupMenuItem(value: 'password', child: Text('Set / Reset Password', style: TextStyle(fontSize: 13))),
                                    if (canArchive) ...[
                                      const PopupMenuDivider(),
                                      const PopupMenuItem(value: 'archive', child: Text('Archive Student', style: TextStyle(fontSize: 13, color: Colors.redAccent))),
                                    ],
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
  }
}
