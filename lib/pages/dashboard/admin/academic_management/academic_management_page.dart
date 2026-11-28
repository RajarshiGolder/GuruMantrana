// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/models/assessment_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/empty_state.dart';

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
                    if (nameController.text.trim().isNotEmpty && idController.text.trim().isNotEmpty) {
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
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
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
                    if (nameController.text.trim().isNotEmpty) {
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
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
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
                    if (nameController.text.trim().isNotEmpty) {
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
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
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
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to delete: ${e.toString().replaceFirst('Exception: ', '')}')));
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
                    if (nameController.text.trim().isNotEmpty) {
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
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update: ${e.toString().replaceFirst('Exception: ', '')}')));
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
      length: 4,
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
                  description: 'Configure university departments, degree programs and academic sessions. Courses are managed by department coordinators.',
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
                Tab(text: 'Courses'),
                Tab(text: 'Sessions & Semesters'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          Expanded(
            child: TabBarView(
              children: [
                _buildDepartmentList(),
                _buildProgramList(),
                _buildCourseList(),
                _buildSessionList(),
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
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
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
                padding: const EdgeInsets.all(24),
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
                        const Text('Registered Departments', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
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
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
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
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(20),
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

  /// Read-only: courses and their mark distributions are created and edited
  /// by department coordinators (Courses & Assessments).
  Widget _buildCourseList() {
    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamCourses(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));

        final docs = [...?snapshot.data?.docs]
          ..sort((a, b) => '${(a.data() as Map)['id']}'.compareTo('${(b.data() as Map)['id']}'));
        if (docs.isEmpty) {
          return _buildEmptyTab('Courses', Icons.subject_outlined, 'No courses yet. Department coordinators add courses from Courses & Assessments.');
        }

        return FilterableList<QueryDocumentSnapshot>(
          fillHeight: true,
          items: docs,
          searchHint: 'Search course ID or name',
          searchText: (d) => '${(d.data() as Map)['id'] ?? ''} ${(d.data() as Map)['name'] ?? ''}',
          filters: [
            ListFilter('Department', (d) => '${(d.data() as Map)['departmentName'] ?? 'No department'}'),
            ListFilter('Type', (d) => (d.data() as Map)['courseType'] == null ? 'Not set' : CourseType.label('${(d.data() as Map)['courseType']}')),
          ],
          sorts: [
            ListSort('Course ID', (d) => (d.data() as Map)['id'] as String?),
            ListSort('Name', (d) => (d.data() as Map)['name'] as String?),
            ListSort('Department', (d) => (d.data() as Map)['departmentName'] as String?),
          ],
          builder: (context, docs) => 
SingleChildScrollView(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Course Catalog', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                const Text(
                  'View only. Each department coordinator creates and edits their department\'s courses and mark distributions.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                for (final doc in docs) ...[
                  _courseRow(doc.data() as Map<String, dynamic>, doc.id),
                  const Divider(height: 20),
                ],
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _courseRow(Map<String, dynamic> data, String docId) {
    final type = data['courseType'] as String?;
    final dist = MarkDistribution.fromList(data['distribution']);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(type == CourseType.lab ? Icons.science_outlined : Icons.subject, size: 20, color: AppColors.textPrimary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${data['id'] ?? docId} — ${data['name'] ?? 'Course'}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 2),
              Text(
                [
                  (data['departmentName'] as String?) ?? 'No department',
                  type == null ? 'Type not set' : CourseType.label(type),
                  dist.isEmpty
                      ? 'No mark distribution'
                      : dist.components.map((c) => '${c.name} ${formatMarks(c.marks)}').join(', '),
                ].join(' • '),
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSessionList() {
    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamAcademicSessions(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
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
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(20),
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

  Widget _buildEmptyTab(String title, IconData icon, String emptyMessage) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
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
}
