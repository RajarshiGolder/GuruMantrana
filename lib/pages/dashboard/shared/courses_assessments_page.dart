// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/notice.dart';
import '../../../core/forms/input_checks.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/auth/rbac_models.dart';
import '../../../core/auth/rbac_service.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/assessment_models.dart';
import '../../../core/services/assessment_service.dart';
import '../../../core/services/university_admin_service.dart';
import 'course_dialog.dart';
import 'filterable_list.dart';
import 'mentoring_widgets.dart';

/// Department coordinators (and academic admins) manage their department's
/// assessment types and courses with their 100-mark distributions.
class CoursesAssessmentsPage extends StatefulWidget {
  const CoursesAssessmentsPage({super.key});

  @override
  State<CoursesAssessmentsPage> createState() => _CoursesAssessmentsPageState();
}

class _CoursesAssessmentsPageState extends State<CoursesAssessmentsPage> {
  final _departments = UniversityAdminService().streamDepartments();
  String? _department = AssessmentService().scopeDepartmentId;
  int _tab = 0;

  bool get _locked => AssessmentService().scopeDepartmentId != null;
  bool _can(String action) => RbacService().can('assessments', action);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Courses & Assessments',
            description: _can(RbacAction.create)
                ? "Set your department's assessment types and each course's 100-mark distribution."
                : "View each department's courses, assessment types and mark distributions. Department coordinators manage them.",
            action: _department == null || !_can(RbacAction.create)
                ? null
                : (_tab == 0
                    ? headerButton('Add Course', Icons.add, () => showCourseDialog(context, departmentId: _department))
                    : headerButton('Add Assessment Type', Icons.add, () => _showTypeDialog())),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: _departments,
            builder: (context, snap) {
              final docs = snap.data?.docs ?? const [];
              if (!_locked && _department == null && docs.isNotEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && _department == null) setState(() => _department = docs.first.id);
                });
              }
              final current = docs.where((d) => d.id == _department).firstOrNull;
              final name = current == null ? null : (current.data() as Map)['name'] as String?;
              return Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (_locked)
                    Text('Department: ${name ?? '…'}', style: const TextStyle(fontWeight: FontWeight.w600))
                  else
                    SizedBox(
                      width: 320,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: current?.id,
                        decoration: mentoringInput('Department'),
                        items: [
                          for (final d in docs) DropdownMenuItem(value: d.id, child: Text('${(d.data() as Map)['name'] ?? d.id}')),
                        ],
                        onChanged: (v) => setState(() => _department = v),
                      ),
                    ),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Courses'), icon: Icon(Icons.menu_book_outlined, size: 18)),
                      ButtonSegment(value: 1, label: Text('Assessment Types'), icon: Icon(Icons.rule_outlined, size: 18)),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (s) => setState(() => _tab = s.first),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          if (_department == null)
            StreamBuilder<QuerySnapshot>(
              stream: _departments,
              builder: (context, snap) => snap.hasError || (snap.hasData && snap.data!.docs.isEmpty)
                  ? const Text('Add a department first in Academic Management.', style: TextStyle(color: AppColors.textSecondary))
                  : const SkeletonList(),
            )
          else if (_tab == 0)
            _CourseList(key: ValueKey('c$_department'), departmentId: _department!, canEdit: _can(RbacAction.edit), canDelete: _can(RbacAction.delete))
          else
            _TypeList(
              key: ValueKey('t$_department'),
              departmentId: _department!,
              onEdit: _can(RbacAction.edit) ? (t) => _showTypeDialog(existing: t) : null,
              onDelete: _can(RbacAction.delete) ? _deleteType : null,
            ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Future<void> _deleteType(AssessmentType t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete assessment type?'),
        content: Text('"${t.name}" will be removed from this department.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AssessmentService().deleteType(t);
      if (mounted) showResult(context, '"${t.name}" deleted.');
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    }
  }

  Future<void> _showTypeDialog({AssessmentType? existing}) {
    final name = TextEditingController(text: existing?.name ?? '');
    var appliesTo = existing?.appliesTo ?? AppliesTo.both;
    var busy = false;
    return showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(existing == null ? 'Add Assessment Type' : 'Edit Assessment Type', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Name it the way your university does, e.g. Class Test, Presentation, Midterm, Semester Final, Lab Report, Viva.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 16),
                TextField(controller: name, decoration: mentoringInput('Assessment type name')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: appliesTo,
                  decoration: mentoringInput('Used in'),
                  items: [for (final a in AppliesTo.all) DropdownMenuItem(value: a, child: Text(AppliesTo.label(a)))],
                  onChanged: (v) => setLocal(() => appliesTo = v ?? AppliesTo.both),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (warnFirst(dialogContext, [Check.text(name.text, 'Name', max: 60)])) return;
                      await runDialogAction(
                        dialogContext,
                        setBusy: (v) => setLocal(() => busy = v),
                        success: existing == null ? 'Assessment type added.' : 'Assessment type updated.',
                        action: () async {
                        if (existing == null) {
                          await AssessmentService().createType(departmentId: _department!, name: name.text, appliesTo: appliesTo);
                        } else {
                          await AssessmentService().updateType(existing, name: name.text, appliesTo: appliesTo);
                        }
                        },
                      );
                    },
              child: Text(existing == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration get _card => BoxDecoration(
      color: AppColors.inputBackground,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.containerBorder),
    );

class _CourseList extends StatelessWidget {
  final String departmentId;
  final bool canEdit;
  final bool canDelete;
  const _CourseList({super.key, required this.departmentId, required this.canEdit, required this.canDelete});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: AssessmentService().streamCourses(departmentId: departmentId),
      builder: (context, snap) {
        if (snap.hasError) return Text(errorText(snap.error!), style: const TextStyle(color: Colors.red));
        if (!snap.hasData) return const SkeletonList();
        final docs = [...snap.data!.docs]..sort((a, b) => '${a.data()['id']}'.compareTo('${b.data()['id']}'));
        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: _card,
            child: Text(canEdit ? 'No courses in this department yet. Use "Add Course" to create one with its mark distribution.' : 'No courses in this department yet. The department coordinator adds them here.',
                style: TextStyle(color: AppColors.textSecondary)),
          );
        }
        return FilterableList<QueryDocumentSnapshot<Map<String, dynamic>>>(
          items: docs,
          searchHint: 'Search course ID or name',
          searchText: (d) => '${d.data()['id'] ?? ''} ${d.data()['name'] ?? ''}',
          filters: [
            ListFilter('Type', (d) => CourseType.label('${d.data()['courseType'] ?? CourseType.theory}')),
            ListFilter('Distribution', (d) => MarkDistribution.fromList(d.data()['distribution']).isEmpty ? 'Not set' : 'Set'),
          ],
          sorts: [
            ListSort('Course ID', (d) => d.data()['id'] as String?),
            ListSort('Name', (d) => d.data()['name'] as String?),
            ListSort('Type', (d) => CourseType.label('${d.data()['courseType'] ?? CourseType.theory}')),
          ],
          builder: (context, shown) => Column(
            children: [
              for (final doc in shown) _courseCard(context, doc),
            ],
          ),
        );
      },
    );
  }

  Widget _courseCard(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final type = (d['courseType'] as String?) ?? CourseType.theory;
    final dist = MarkDistribution.fromList(d['distribution']);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: _card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${d['id'] ?? ''} — ${d['name'] ?? 'Course'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: type == CourseType.lab ? Colors.blue.shade50 : Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(CourseType.label(type),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: type == CourseType.lab ? Colors.blue.shade900 : Colors.purple.shade900)),
              ),
              if (canEdit || canDelete)
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'edit') {
                      showCourseDialog(context, docId: doc.id, existing: d);
                    } else if (v == 'delete') {
                      try {
                        await AssessmentService().deleteCourse(doc.id);
                        if (context.mounted) showResult(context, 'Course deleted.');
                      } catch (e) {
                        if (context.mounted) showResult(context, errorText(e), error: true);
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    if (canEdit) const PopupMenuItem(value: 'edit', child: Text('Edit course & distribution', style: TextStyle(fontSize: 13))),
                    if (canDelete) const PopupMenuItem(value: 'delete', child: Text('Delete course', style: TextStyle(fontSize: 13, color: Colors.redAccent))),
                  ],
                  icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (dist.isEmpty)
            const Text('No mark distribution yet — edit the course to add one.', style: TextStyle(fontSize: 13, color: Colors.orange))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in dist.components)
                  Tooltip(
                    message: '${c.countingLabel}${c.itemOutOf != c.marks ? ', each out of ${formatMarks(c.itemOutOf)}' : ''}',
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.border)),
                      child: Text(
                        '${c.name}  ${formatMarks(c.marks)}${c.repeated ? '  (${c.method == CountMethod.best ? 'best ${c.bestOf}/${c.items}' : 'avg of ${c.items}'})' : ''}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _TypeList extends StatelessWidget {
  final String departmentId;
  final void Function(AssessmentType)? onEdit;
  final void Function(AssessmentType)? onDelete;
  const _TypeList({super.key, required this.departmentId, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AssessmentType>>(
      stream: AssessmentService().streamTypes(departmentId),
      builder: (context, snap) {
        if (snap.hasError) return Text(errorText(snap.error!), style: const TextStyle(color: Colors.red));
        if (!snap.hasData) return const SkeletonList();
        final allTypes = snap.data!;
        if (allTypes.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: _card,
            child: const Text(
              'No assessment types yet. Add the ones your department uses, e.g. Class Test, Assignment, Presentation, Midterm, Semester Final, Lab Report, Lab Final, Viva.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
          );
        }
        return FilterableList<AssessmentType>(
          items: allTypes,
          searchHint: 'Search assessment types',
          searchText: (t) => t.name,
          filters: [ListFilter('Used in', (t) => AppliesTo.label(t.appliesTo))],
          sorts: [
            ListSort('Name', (t) => t.name),
            ListSort('Used in', (t) => AppliesTo.label(t.appliesTo)),
          ],
          builder: (context, types) => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: _card,
          child: Column(
                  children: [
                    for (final t in types)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.rule_outlined, color: AppColors.textPrimary),
                        title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(AppliesTo.label(t.appliesTo), style: const TextStyle(fontSize: 12)),
                        trailing: Wrap(
                          children: [
                            if (onEdit != null) IconButton(tooltip: 'Edit', onPressed: () => onEdit!(t), icon: const Icon(Icons.edit_outlined, size: 20)),
                            if (onDelete != null)
                              IconButton(tooltip: 'Delete', onPressed: () => onDelete!(t), icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent)),
                          ],
                        ),
                      ),
                  ],
                ),
          ),
        );
      },
    );
  }
}
