// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/models/attention.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/empty_state.dart';
import '../../shared/no_department_notice.dart';
import '../../../../core/session/app_session.dart';
import '../../mentor/widgets/student_detail_dialog.dart';
import '../../mentor/models/student_model.dart';
import '../widgets/assign_students_dialog.dart';
import '../../../student_portal/widgets/request_counselling_dialog.dart';
import '../../admin/user_management/widgets/add_student_dialog.dart';

class StudentManagementPage extends StatefulWidget {
  const StudentManagementPage({super.key});

  @override
  State<StudentManagementPage> createState() => _StudentManagementPageState();
}

class _StudentManagementPageState extends State<StudentManagementPage> {

  String _scopeDescription() {
    if (UniversityAdminService().scopeDepartmentId == null) {
      return 'University student directory and mentoring allocation monitoring.';
    }
    final dept = AppSession().departmentName;
    return dept == null
        ? 'Department student directory and mentoring allocation monitoring.'
        : 'Students of $dept and their mentor assignments.';
  }

  @override
  Widget build(BuildContext context) {
    final canAssign = RbacService().can('assignments', RbacAction.create);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('Student Management', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(_scopeDescription(), style: Theme.of(context).textTheme.bodyMedium),
          if (UniversityAdminService().isMissingDepartment) ...[
            const SizedBox(height: 16),
            const NoDepartmentNotice(),
          ],
          const SizedBox(height: 32),

          // Realtime Stream Metrics & Directory Table
          StreamBuilder<QuerySnapshot>(
            stream: UniversityAdminService().streamStudents(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(),
                ));
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error loading students: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
              }

              final docs = snapshot.data?.docs ?? [];
              final totalStudents = docs.length;
              final assignedStudents = docs.where((d) => (d.data() as Map<String, dynamic>)['assignedMentorName'] != null).length;
              final unassignedStudents = docs.where((d) => (d.data() as Map<String, dynamic>)['assignedMentorName'] == null).length;
              final seriousStudents = docs.where((d) => effectiveAttentionLevel(d.data() as Map<String, dynamic>) == AttentionLevel.serious).length;
              final warningStudents = docs.where((d) => effectiveAttentionLevel(d.data() as Map<String, dynamic>) == AttentionLevel.warning).length;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary Stats
                  LayoutBuilder(
                    builder: (context, constraints) {
                      int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                      return GridView.count(
                        crossAxisCount: crossAxisCount,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 16.0,
                        mainAxisSpacing: 16.0,
                        childAspectRatio: 1.8,
                        children: [
                          SummaryStatCard(title: 'Total Dept Students', value: '$totalStudents', icon: Icons.school_outlined),
                          SummaryStatCard(title: 'Assigned Students', value: '$assignedStudents', icon: Icons.assignment_ind_outlined),
                          SummaryStatCard(title: 'Unassigned Students', value: '$unassignedStudents', icon: Icons.person_off_outlined),
                          SummaryStatCard(title: 'Serious / Warning', value: '$seriousStudents / $warningStudents', icon: Icons.warning_amber_rounded),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 32),

                  // Actions (search, filters and sorting are in the directory below)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (RbacService().can('students', RbacAction.create)) ElevatedButton.icon(
                        onPressed: () {
                          showDialog(context: context, builder: (_) => const AddStudentDialog());
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.textPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.person_add_alt_1, size: 18),
                        label: const Text('Add Student', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Student Directory Table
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
                        const Text('Enrolled Student Directory', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        const SizedBox(height: 16),
                        if (docs.isEmpty)
                          const EmptyState(
                            icon: Icons.school_outlined,
                            message: 'No students in this department yet.',
                          )
                        else
                          FilterableList<QueryDocumentSnapshot>(
                            items: docs,
                            searchHint: 'Search by student name or ID',
                            searchText: (d) {
                              final m = d.data() as Map<String, dynamic>;
                              return '${m['fullName']} ${m['studentId']} ${m['email']} ${m['assignedMentorName'] ?? ''}';
                            },
                            filters: [
                              ListFilter('Mentor assignment', (d) => (d.data() as Map)['assignedMentorName'] == null ? 'Unassigned' : 'Assigned'),
                              ListFilter('Mentor', (d) => '${(d.data() as Map)['assignedMentorName'] ?? ''}'),
                              ListFilter('Program', (d) => '${(d.data() as Map)['program'] ?? ''}'),
                              ListFilter('Attention', (d) => AttentionLevel.label(effectiveAttentionLevel(d.data() as Map<String, dynamic>))),
                            ],
                            sorts: [
                              ListSort('Name', (d) => (d.data() as Map)['fullName'] as String?),
                              ListSort('Student ID', (d) => (d.data() as Map)['studentId'] as String?),
                              ListSort('Attention (worst first)', (d) => AttentionLevel.rank(effectiveAttentionLevel(d.data() as Map<String, dynamic>)), descending: true),
                              ListSort('Mentor', (d) => (d.data() as Map)['assignedMentorName'] as String?),
                            ],
                            builder: (context, filtered) => LayoutBuilder(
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
                                      DataColumn(label: Expanded(child: Text('Student Details', style: TextStyle(fontWeight: FontWeight.w600)))),
                                      DataColumn(label: Text('Program & Dept', style: TextStyle(fontWeight: FontWeight.w600))),
                                      DataColumn(label: Text('Batch & Semester', style: TextStyle(fontWeight: FontWeight.w600))),
                                      DataColumn(label: Text('Assigned Mentor', style: TextStyle(fontWeight: FontWeight.w600))),
                                      DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w600))),
                                      DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.w600))),
                                    ],
                                    rows: filtered.map((doc) {
                                      final data = doc.data() as Map<String, dynamic>;
                                      final name = data['fullName'] ?? 'Unknown';
                                      final studentId = data['studentId'] ?? doc.id;
                                      final program = data['program'] ?? '—';
                                      final department = data['department'] ?? '—';
                                      final batch = data['batch'] ?? '—';
                                      final semester = data['currentSemester'] ?? '—';
                                      final mentorName = data['assignedMentorName'];
                                      final status = data['studentStatus'] ?? 'Active';
                                      final isActive = status == 'Active';
                                      final level = effectiveAttentionLevel(data);

                                      return DataRow(
                                        cells: [
                                          DataCell(
                                            Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 20,
                                                  backgroundColor: AppColors.accent,
                                                  child: Text(
                                                    name.isNotEmpty ? name[0].toUpperCase() : 'S',
                                                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                                                      Text('ID: $studentId', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
                                                Text(program, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                                const SizedBox(height: 2),
                                                Text('Dept: $department', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                              ],
                                            ),
                                          ),
                                          DataCell(
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Text(semester, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                                const SizedBox(height: 2),
                                                Text('Batch: $batch', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                              ],
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              mentorName ?? 'Unassigned',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: mentorName != null ? AppColors.textPrimary : Colors.amber.shade900,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            level != AttentionLevel.none
                                                ? Tooltip(
                                                    message: StudentAttention.fromMap(data['attention']).summary,
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: AttentionLevel.background(level),
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: Text(
                                                        AttentionLevel.label(level),
                                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AttentionLevel.color(level)),
                                                      ),
                                                    ),
                                                  )
                                                : Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: isActive ? Colors.green.shade50 : Colors.red.shade50,
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Text(
                                                      status,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w600,
                                                        color: isActive ? Colors.green.shade900 : Colors.red.shade900,
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                          DataCell(
                                            Row(
                                              children: [
                                                if (mentorName != null)
                                                  OutlinedButton.icon(
                                                    onPressed: () {
                                                      showDialog(context: context, builder: (_) => RequestCounsellingDialog(studentDocId: doc.id, studentName: '$name'));
                                                    },
                                                    style: OutlinedButton.styleFrom(
                                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                      foregroundColor: Colors.blue.shade700,
                                                      side: BorderSide(color: Colors.blue.shade200),
                                                    ),
                                                    icon: const Icon(Icons.support_agent_outlined, size: 14),
                                                    label: const Text('Request', style: TextStyle(fontSize: 11)),
                                                  ),
                                                if (mentorName != null) const SizedBox(width: 6),
                                                OutlinedButton(
                                                  onPressed: () {
                                                    final stModel = StudentModel(
                                                      studentId: studentId,
                                                      fullName: name,
                                                      department: department,
                                                      program: program,
                                                      batch: batch,
                                                      semester: semester,
                                                      academicStatus: status,
                                                      performanceCategory: status,
                                                      email: data['email'] ?? 'N/A',
                                                      phone: data['contactNumber'] ?? 'N/A',
                                                    );
                                                    showDialog(context: context, builder: (_) => StudentDetailDialog(student: stModel));
                                                  },
                                                  style: OutlinedButton.styleFrom(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                  ),
                                                  child: const Text('Profile', style: TextStyle(fontSize: 11)),
                                                ),
                                                const SizedBox(width: 6),
                                                if (canAssign) ElevatedButton(
                                                  onPressed: () {
                                                    showDialog(context: context, builder: (_) => AssignStudentsDialog(studentDocId: doc.id));
                                                  },
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppColors.accent,
                                                    foregroundColor: AppColors.textPrimary,
                                                    elevation: 0,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                  ),
                                                  child: Text(mentorName != null ? 'Reassign' : 'Assign', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                                ),
                                              ],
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
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
