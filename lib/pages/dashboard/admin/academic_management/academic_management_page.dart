// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/notice.dart';
import '../../../../core/forms/input_checks.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/filterable_list.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/empty_state.dart';
import '../../shared/mentoring_widgets.dart';

class AcademicManagementPage extends StatefulWidget {
  const AcademicManagementPage({super.key});

  @override
  State<AcademicManagementPage> createState() => _AcademicManagementPageState();
}

class _AcademicManagementPageState extends State<AcademicManagementPage> {
  void _showAddDepartmentDialog() {
    final nameController = TextEditingController();
    final idController = TextEditingController();
    bool isSubmitting = false;
    
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add New Department'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: idController,
                    decoration: const InputDecoration(hintText: 'Department ID (e.g. DPT-01)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(hintText: 'Department Name (e.g. Fisheries)'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting ? null : () async {
                    if (warnFirst(context, [Check.code(idController.text, label: 'Department ID'), Check.text(nameController.text, 'Department name', max: 120)])) return;
                    {
                      setState(() => isSubmitting = true);
                      try {
                        await UniversityAdminService().createDepartment(
                          idController.text.trim(), 
                          nameController.text.trim()
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Department "${nameController.text.trim()}" created successfully!')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          showProblem(context, e.toString().replaceFirst('Exception: ', ''));
                        }
                      } finally {
                        if (context.mounted) setState(() => isSubmitting = false);
                      }
                    }
                  },
                  child: isSubmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Create Department'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _showAddProgramDialog() {
    final nameController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add Academic Program'),
              content: TextField(
                controller: nameController,
                decoration: const InputDecoration(hintText: 'e.g. M.Sc. in Data Science'),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting ? null : () async {
                    if (warnFirst(context, [Check.text(nameController.text, 'Program name', max: 120)])) return;
                    {
                      setState(() => isSubmitting = true);
                      try {
                        await UniversityAdminService().createAcademicProgram(nameController.text.trim());
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Program "${nameController.text.trim()}" created successfully!')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          showProblem(context, e.toString().replaceFirst('Exception: ', ''));
                        }
                      } finally {
                        if (context.mounted) setState(() => isSubmitting = false);
                      }
                    }
                  },
                  child: isSubmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Create Program'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _showAddSessionDialog() {
    final nameController = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add Academic Session'),
              content: TextField(
                controller: nameController,
                decoration: const InputDecoration(hintText: 'Session Name (e.g. Fall 2025)'),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting ? null : () async {
                    if (warnFirst(context, [Check.text(nameController.text, 'Session name', max: 60)])) return;
                    {
                      setState(() => isSubmitting = true);
                      try {
                        await UniversityAdminService().createAcademicSession(nameController.text.trim());
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Session "${nameController.text.trim()}" created successfully!')),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          showProblem(context, e.toString().replaceFirst('Exception: ', ''));
                        }
                      } finally {
                        if (context.mounted) setState(() => isSubmitting = false);
                      }
                    }
                  },
                  child: isSubmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Create Session'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _showEditDeleteDialog(String title, String currentName, String docId, String type, {String? currentId}) {
    final nameController = TextEditingController(text: currentName);
    final idController = TextEditingController(text: currentId ?? '');
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Edit $title'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (currentId != null) ...[
                    TextField(
                      controller: idController,
                      decoration: InputDecoration(hintText: 'Enter new $title ID'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(hintText: 'Enter new $title name'),
                  ),
                ],
              ),
              actions: [
                if (RbacService().can('academic', RbacAction.delete)) TextButton(
                  onPressed: isSubmitting ? null : () async {
                    final confirmed = await showDialog<bool>(
                      context: dialogContext,
                      builder: (confirmContext) => AlertDialog(
                        title: Text('Delete $title?', style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.redAccent)),
                        content: Text('"$currentName" will be permanently deleted. This cannot be undone.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(confirmContext, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(confirmContext, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
                        ],
                      ),
                    );
                    if (confirmed != true) return;
                    setState(() => isSubmitting = true);
                    try {
                      if (type == 'dept') await UniversityAdminService().deleteDepartment(docId);
                      if (type == 'prog') await UniversityAdminService().deleteAcademicProgram(docId);
                      if (type == 'sess') await UniversityAdminService().deleteAcademicSession(docId);
                      
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title deleted successfully!')));
                      }
                    } catch (e) {
                      if (dialogContext.mounted) {
                        showProblem(context, 'Failed to delete: ${e.toString().replaceFirst('Exception: ', '')}');
                        setState(() => isSubmitting = false);
                      }
                    }
                  },
                  style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                  child: isSubmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Delete'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                if (RbacService().can('academic', RbacAction.edit)) ElevatedButton(
                  onPressed: isSubmitting ? null : () async {
                    if (warnFirst(context, [
                      if (currentId != null) Check.code(idController.text, label: '$title ID'),
                      Check.text(nameController.text, '$title name', max: 120),
                    ])) {
                      return;
                    }
                    {
                      setState(() => isSubmitting = true);
                      try {
                        if (type == 'dept') {
                          await UniversityAdminService().updateDepartment(docId, idController.text.trim(), nameController.text.trim());
                        } else if (type == 'prog') {
                          await UniversityAdminService().updateAcademicProgram(docId, nameController.text.trim());
                        } else if (type == 'sess') {
                          await UniversityAdminService().updateAcademicSession(docId, nameController.text.trim());
                        }
                        
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title updated successfully!')));
                        }
                      } catch (e) {
                        if (dialogContext.mounted) {
                          showProblem(context, 'Failed to update: ${e.toString().replaceFirst('Exception: ', '')}');
                          setState(() => isSubmitting = false);
                        }
                      }
                    }
                  },
                  child: isSubmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save Changes'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: AdminPageHeader(
                  title: 'Academic Management',
                  description: 'Configure university departments, degree programs, and academic sessions and semesters. Courses are decided by each department.',
                ),
              ),
              if (RbacService().can('academic', RbacAction.create)) PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'department') {
                    _showAddDepartmentDialog();
                  } else if (value == 'program') {
                    _showAddProgramDialog();
                  } else if (value == 'session') {
                    _showAddSessionDialog();
                  }
                },
                position: PopupMenuPosition.under,
                offset: const Offset(0, 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                color: AppColors.inputBackground,
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'department',
                    child: Row(
                      children: [
                        Icon(Icons.business_outlined, size: 18),
                        SizedBox(width: 12),
                        Text('Add Department'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'program',
                    child: Row(
                      children: [
                        Icon(Icons.school_outlined, size: 18),
                        SizedBox(width: 12),
                        Text('Add Academic Program'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'session',
                    child: Row(
                      children: [
                        Icon(Icons.calendar_month_outlined, size: 18),
                        SizedBox(width: 12),
                        Text('Add Academic Session'),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 18, color: AppColors.textPrimary),
                      SizedBox(width: 8),
                      Text('Add Record', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
                      SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.textPrimary),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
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
                Tab(text: 'Departments'),
                Tab(text: 'Academic Programs'),
                Tab(text: 'Sessions'),
                Tab(text: 'Semesters'),
                Tab(text: 'Batches'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          Expanded(
            child: TabBarView(
              children: [
                _buildDepartmentList(),
                _buildProgramList(),
                _buildSessionList(),
                const AcademicListTab(collection: 'semesters'),
                const AcademicListTab(collection: 'batches'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentList() {
    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamDepartments(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const SkeletonList();
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return _buildEmptyTab('Departments', Icons.business_outlined, 'No registered departments found.');

        return FilterableList<QueryDocumentSnapshot>(
          fillHeight: true,
          items: docs,
          searchHint: 'Search department name or code',
          searchText: (d) => '${(d.data() as Map)['name'] ?? ''} ${(d.data() as Map)['id'] ?? ''}',
          sorts: [
            ListSort('Name', (d) => (d.data() as Map)['name'] as String?),
            ListSort('Code', (d) => (d.data() as Map)['id'] as String?),
            ListSort('Newest added', (d) => ((d.data() as Map)['createdAt'] as Timestamp?)?.toDate(), descending: true),
          ],
          builder: (context, docs) => 
SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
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
                        const Flexible(child: Text('Registered Departments', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
                        Text('${docs.length} Total Departments', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) => const Divider(height: 16),
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final deptId = data['id'] ?? docs[index].id;
                        final deptName = data['name'] ?? 'Unknown';
                        
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.business, size: 20, color: AppColors.textPrimary),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(deptName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                    Text('ID: $deptId', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text('Active Department', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.green.shade900)),
                                ),
                                const SizedBox(width: 8),
                                PopupMenuButton<String>(
                                  enabled: RbacService().hasPermission('academic.manage'),
                                  onSelected: (val) {
                                    if (val == 'edit') {
                                      _showEditDeleteDialog('Department', deptName, docs[index].id, 'dept', currentId: deptId);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(value: 'edit', child: Text('Edit / Delete', style: TextStyle(fontSize: 13))),
                                  ],
                                  icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
        );
      }
    );
  }

  Widget _buildProgramList() {
    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamAcademicPrograms(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const SkeletonList();
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return _buildEmptyTab('Academic Programs', Icons.school_outlined, 'No academic programs added yet.');

        return FilterableList<QueryDocumentSnapshot>(
          fillHeight: true,
          items: docs,
          searchHint: 'Search programs',
          searchText: (d) => '${(d.data() as Map)['name'] ?? ''} ${(d.data() as Map)['id'] ?? ''}',
          sorts: [
            ListSort('Name', (d) => (d.data() as Map)['name'] as String?),
            ListSort('Newest added', (d) => ((d.data() as Map)['createdAt'] as Timestamp?)?.toDate(), descending: true),
          ],
          builder: (context, docs) => 
SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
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
                    const Text('Academic Programs & Degrees', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 16),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) => const Divider(height: 16),
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final name = data['name'] ?? 'Unknown';
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.school, size: 20, color: AppColors.textPrimary),
                                const SizedBox(width: 12),
                                Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              ],
                            ),
                            PopupMenuButton<String>(
                              enabled: RbacService().hasPermission('academic.manage'),
                              onSelected: (val) {
                                if (val == 'edit') {
                                  _showEditDeleteDialog('Academic Program', name, docs[index].id, 'prog');
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(value: 'edit', child: Text('Edit / Delete', style: TextStyle(fontSize: 13))),
                              ],
                              icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
        );
      }
    );
  }

  Widget _buildSessionList() {
    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamAcademicSessions(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const SkeletonList();
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return _buildEmptyTab('Sessions & Semesters', Icons.calendar_month_outlined, 'No academic sessions configured.');

        return FilterableList<QueryDocumentSnapshot>(
          fillHeight: true,
          items: docs,
          searchHint: 'Search sessions',
          searchText: (d) => '${(d.data() as Map)['name'] ?? ''}',
          sorts: [
            ListSort('Name', (d) => (d.data() as Map)['name'] as String?),
            ListSort('Newest added', (d) => ((d.data() as Map)['createdAt'] as Timestamp?)?.toDate(), descending: true),
          ],
          builder: (context, docs) => 
SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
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
                    const Text('Academic Sessions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    const SizedBox(height: 16),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) => const Divider(height: 16),
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final name = data['name'] ?? 'Unknown';
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 20, color: AppColors.textPrimary),
                                const SizedBox(width: 12),
                                Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              ],
                            ),
                            PopupMenuButton<String>(
                              enabled: RbacService().hasPermission('academic.manage'),
                              onSelected: (val) {
                                if (val == 'edit') {
                                  _showEditDeleteDialog('Academic Session', name, docs[index].id, 'sess');
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(value: 'edit', child: Text('Edit / Delete', style: TextStyle(fontSize: 13))),
                              ],
                              icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
        );
      }
    );
  }

  Widget _buildEmptyTab(String title, IconData icon, String emptyMessage) => buildEmptyAcademicTab(title, icon, emptyMessage);
}

Widget buildEmptyAcademicTab(String title, IconData icon, String emptyMessage) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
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
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 24),
                EmptyState(icon: icon, message: emptyMessage),
              ],
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
}

/// The Semesters or Batches tab: each university sets its own, and the
/// student form offers exactly these. Semesters keep their order.
class AcademicListTab extends StatelessWidget {
  final String collection; // 'semesters' or 'batches'
  const AcademicListTab({super.key, required this.collection});

  bool get _semesters => collection == 'semesters';
  String get _noun => _semesters ? 'semester' : 'batch';

  Future<void> _add(BuildContext context) => showTextPrompt(
        context,
        title: 'Add ${_semesters ? 'semesters' : 'batches'}',
        hint: _semesters
            ? 'One or more, separated by commas (e.g. Semester 1, Semester 2)'
            : 'One or more, separated by commas (e.g. 2025-2029, Spring 2026)',
        submitLabel: 'Add',
        successMessage: 'Added.',
        onSubmit: (text) => UniversityAdminService().addAcademicListItems(collection, text.split(',')),
      );

  Future<void> _preset(BuildContext context, String name) async {
    try {
      final n = await UniversityAdminService().addAcademicListItems(collection, UniversityAdminService.semesterPresets[name]!);
      if (context.mounted) showResult(context, 'Added $n semester${n == 1 ? '' : 's'}.');
    } catch (e) {
      if (context.mounted) showResult(context, errorText(e), error: true);
    }
  }

  Future<void> _rename(BuildContext context, String id, String name) => showTextPrompt(
        context,
        title: 'Rename "$name"',
        hint: 'New name (students with "$name" are updated too)',
        submitLabel: 'Rename',
        successMessage: 'Renamed. Students with "$name" were updated.',
        onSubmit: (text) => UniversityAdminService().renameAcademicListItem(collection, id, text),
      );

  Future<void> _delete(BuildContext context, String id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete "$name"?'),
        content: Text('This is refused while any student still has this $_noun.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await UniversityAdminService().deleteAcademicListItem(collection, id);
      if (context.mounted) showResult(context, '"$name" deleted.');
    } catch (e) {
      if (context.mounted) showResult(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rbac = RbacService();
    final canAdd = rbac.can('academic', RbacAction.create);
    final canEdit = rbac.can('academic', RbacAction.edit);
    final canDelete = rbac.can('academic', RbacAction.delete);
    return StreamBuilder<List<(String, String)>>(
      stream: UniversityAdminService().streamAcademicList(collection),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}', style: const TextStyle(color: Colors.red)));
        if (!snap.hasData) return const SkeletonList();
        final items = snap.data!;
        return SingleChildScrollView(
          child: Container(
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
                Text(_semesters ? 'Semesters' : 'Batches', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  _semesters
                      ? 'The terms students move through, in order. The student form, filters and CSV import use these names.'
                      : 'Intake batches. The student form, filters and CSV import use these names.',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                if (canAdd)
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    cardAction('Add ${_semesters ? 'semesters' : 'batches'}', () => _add(context), primary: true),
                    if (_semesters)
                      for (final p in UniversityAdminService.semesterPresets.keys) cardAction('Add $p', () => _preset(context, p)),
                  ]),
                const SizedBox(height: 16),
                if (items.isEmpty)
                  EmptyState(
                    icon: _semesters ? Icons.format_list_numbered : Icons.groups_outlined,
                    message: _semesters
                        ? 'No semesters yet. Add your own, or one of the ready-made lists above.'
                        : 'No batches yet. Add the intake batches your university uses.',
                  )
                else
                  for (var i = 0; i < items.length; i++) ...[
                    Row(
                      children: [
                        Icon(_semesters ? Icons.format_list_numbered : Icons.groups_outlined, size: 20),
                        const SizedBox(width: 12),
                        Expanded(child: Text(items[i].$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
                        if (_semesters && canEdit) ...[
                          IconButton(
                            tooltip: 'Move up',
                            icon: const Icon(Icons.arrow_upward, size: 18),
                            onPressed: i == 0 ? null : () => UniversityAdminService().moveSemester(items[i].$1, -1),
                          ),
                          IconButton(
                            tooltip: 'Move down',
                            icon: const Icon(Icons.arrow_downward, size: 18),
                            onPressed: i == items.length - 1 ? null : () => UniversityAdminService().moveSemester(items[i].$1, 1),
                          ),
                        ],
                        if (canEdit) IconButton(tooltip: 'Rename', icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _rename(context, items[i].$1, items[i].$2)),
                        if (canDelete)
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                            onPressed: () => _delete(context, items[i].$1, items[i].$2),
                          ),
                      ],
                    ),
                    if (i < items.length - 1) const Divider(height: 12),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }
}
