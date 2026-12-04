// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/models/attention.dart';
import '../../../../core/models/inactivity.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/bulk_import.dart';
import '../../shared/bulk_import_dialog.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';
import '../../shared/empty_state.dart';
import '../../shared/no_department_notice.dart';
import '../../../../core/session/app_session.dart';
import '../../shared/student_profile_dialog.dart';
import '../../shared/student_data_table.dart';
import '../../shared/student_pager.dart';
import '../../../../core/models/student_counts.dart';
import '../../../../core/models/student_figures.dart';
import '../../../../core/models/mentoring_score.dart';
import '../widgets/assign_students_dialog.dart';
import '../../../student_portal/widgets/request_counselling_dialog.dart';
import '../../admin/user_management/widgets/add_student_dialog.dart';
import '../../admin/user_management/widgets/student_archive_actions.dart';

class StudentManagementPage extends StatefulWidget {
  const StudentManagementPage({super.key});

  @override
  State<StudentManagementPage> createState() => _StudentManagementPageState();
}

class _StudentManagementPageState extends State<StudentManagementPage> {
  /// Full data table (default) or the directory with edit/assign actions.
  bool _table = true;

  /// Set by a tapped card here, or on the dashboard.
  ListPreset? _preset = DashboardNav.take('Student Management');
  final _listKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (_preset != null) _scrollToList();
  }

  void _show(Map<String, String> filters) {
    setState(() => _preset = ListPreset(filters));
    _scrollToList();
  }

  void _scrollToList() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _listKey.currentContext;
        if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300));
      });

  /// Summary numbers, counted on the server (not by loading every student).
  final _counts = UniversityAdminService().studentCounts();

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
    final canEditStudents = RbacService().can('students', RbacAction.edit);
    final canArchiveStudents = RbacService().can('students', RbacAction.delete);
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

          // Summary counts (counted on the server) and the paged directory.
          Builder(
            builder: (context) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary Stats
                  FutureBuilder<StudentCounts?>(
                    future: _counts,
                    builder: (context, c) {
                      final n = c.data;
                      String v(int? x) => n == null ? (c.connectionState == ConnectionState.done ? '—' : '…') : '$x';
                      return StatCardGrid(
                        maxColumns: 6,
                        children: [
                          SummaryStatCard(title: 'Students', value: v(n?.total), icon: Icons.school_outlined, onTap: () => _show({})),
                          SummaryStatCard(title: 'Assigned', value: v(n?.assigned), icon: Icons.assignment_ind_outlined, onTap: () => _show({PresetKey.mentor: PresetKey.assigned})),
                          SummaryStatCard(title: 'Unassigned', value: v(n?.unassigned), icon: Icons.person_off_outlined, onTap: () => _show({PresetKey.mentor: PresetKey.unassigned})),
                          SummaryStatCard(title: 'Serious risk', value: v(n?.serious), icon: Icons.priority_high_rounded, tone: StatTone.risk, onTap: () => _show({PresetKey.risk: PresetKey.level(AttentionLevel.serious)})),
                          SummaryStatCard(title: 'High risk', value: v(n?.high), icon: Icons.trending_down_rounded, tone: StatTone.high, onTap: () => _show({PresetKey.risk: PresetKey.level(AttentionLevel.high)})),
                          SummaryStatCard(title: 'Moderate risk', value: v(n?.moderate), icon: Icons.warning_amber_rounded, tone: StatTone.warning, onTap: () => _show({PresetKey.risk: PresetKey.level(AttentionLevel.moderate)})),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 32),

                  // Actions (search, filters and sorting are in the directory below)
                  Wrap(
                    runSpacing: 8,
                    children: [
                      if (canEditStudents) ...[
                        OutlinedButton.icon(
                          onPressed: () => showArchivedStudents(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.inventory_2_outlined, size: 18),
                          label: const Text('Archived', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (RbacService().can('students', RbacAction.create)) ...[
                        const ImportCsvButton(only: ImportKind.students),
                        const SizedBox(width: 12),
                      ],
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
                    key: _listKey,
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
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 16,
                          runSpacing: 12,
                          children: [
                            const Text('Enrolled Student Directory', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                            ViewSwitch(table: _table, otherLabel: 'Directory', onChanged: (v) => setState(() => _table = v)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Loaded 100 at a time; search finds anyone.
                        StudentPager(
                          preset: _preset,
                          onClearPreset: () => _show({}),
                          builder: (context, docs, complete) => docs.isEmpty
                              ? const EmptyState(
                                  icon: Icons.school_outlined,
                                  message: 'No students in this department yet.',
                                )
                              : _table
                                  ? StudentDataTable(
                                      students: [for (final d in docs) MapEntry(d.id, d.data() as Map<String, dynamic>)],
                                      exportName: 'students',
                                      preset: _preset,
                                    )
                                  : FilterableList<QueryDocumentSnapshot>(
                            preset: _preset,
                            items: docs,
                            searchHint: 'Search by student name or ID',
                            searchText: (d) {
                              final m = d.data() as Map<String, dynamic>;
                              return '${m['fullName']} ${m['studentId']} ${m['email']} ${m['assignedMentorName'] ?? ''}';
                            },
                            filters: [
                              ListFilter('Mentor assignment', (d) => (d.data() as Map)['assignedMentorName'] == null ? 'Unassigned' : 'Assigned'),
                              ListFilter('Mentor', (d) => '${(d.data() as Map)['assignedMentorName'] ?? ''}'),
                              ListFilter(PresetKey.department, (d) => '${(d.data() as Map)['department'] ?? ''}'),
                              ListFilter('Program', (d) => '${(d.data() as Map)['program'] ?? ''}'),
                              ListFilter(PresetKey.risk, (d) => AttentionLevel.label(effectiveAttentionLevel(d.data() as Map<String, dynamic>)), groups: FilterGroups.risk),
                              ListFilter(PresetKey.activity, (d) => Inactivity.label(d.data() as Map<String, dynamic>), groups: const {Inactivity.anyInactive: Inactivity.isInactive}),
                              ListFilter('Semester', (d) => '${(d.data() as Map)['currentSemester'] ?? ''}'),
                              ListFilter('Batch', (d) => '${(d.data() as Map)['batch'] ?? ''}'),
                              ListFilter('Status', (d) => '${(d.data() as Map)['studentStatus'] ?? 'Active'}'),
                            ],
                            sorts: [
                              ListSort('Name', (d) => (d.data() as Map)['fullName'] as String?),
                              ListSort('Student ID', (d) => (d.data() as Map)['studentId'] as String?),
                              ListSort('CGPA (lowest first)', (d) => StudentFigures.cgpa(d.data() as Map<String, dynamic>)),
                              ListSort('Mentoring score (lowest first)', (d) => MentoringScore.of(d.data() as Map<String, dynamic>)),
                              ListSort('Attention (worst first)', (d) => AttentionLevel.rank(effectiveAttentionLevel(d.data() as Map<String, dynamic>)), descending: true),
                              ListSort('Fee due (highest first)', (d) => StudentFigures.feeDue(d.data() as Map<String, dynamic>), descending: true),
                              ListSort('Credits completed', (d) => StudentFigures.creditsCompleted(d.data() as Map<String, dynamic>)),
                              ListSort('Semester', (d) => (d.data() as Map)['currentSemester'] as String?),
                              ListSort('Batch', (d) => (d.data() as Map)['batch'] as String?),
                              ListSort('Program', (d) => (d.data() as Map)['program'] as String?),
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
                                                  onPressed: () => showStudentProfile(context, doc.id),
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
                                                if (canEditStudents || canArchiveStudents)
                                                  PopupMenuButton<String>(
                                                    tooltip: 'More',
                                                    icon: const Icon(Icons.more_vert, color: AppColors.textSecondary, size: 20),
                                                    onSelected: (val) {
                                                      if (val == 'edit') {
                                                        showDialog(
                                                          context: context,
                                                          barrierDismissible: false,
                                                          builder: (_) => AddStudentDialog(docId: doc.id, existing: data),
                                                        );
                                                      } else if (val == 'archive') {
                                                        confirmArchiveStudent(context, doc.id, data);
                                                      }
                                                    },
                                                    itemBuilder: (_) => [
                                                      if (canEditStudents)
                                                        const PopupMenuItem(value: 'edit', child: Text('Edit Record', style: TextStyle(fontSize: 13))),
                                                      if (canArchiveStudents)
                                                        const PopupMenuItem(value: 'archive', child: Text('Archive Student', style: TextStyle(fontSize: 13, color: Colors.redAccent))),
                                                    ],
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
