// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../../../core/models/section_models.dart';
import '../../../../core/services/section_service.dart';
import '../../../../core/session/app_session.dart';
import '../../shared/mentoring_widgets.dart';
import 'section_dialog.dart';

/// Lists course sections (the user's department when department-scoped)
/// and lets permitted users create, edit and delete them.
class CourseSectionsPage extends StatefulWidget {
  const CourseSectionsPage({super.key});

  @override
  State<CourseSectionsPage> createState() => _CourseSectionsPageState();
}

class _CourseSectionsPageState extends State<CourseSectionsPage> {
  final _stream = SectionService().streamManaged();

  Future<void> _confirmDelete(CourseSection s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Section', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.redAccent)),
        content: Text('Delete "${s.title}"? Its ${s.studentDocIds.length} enrolment(s) are removed. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await SectionService().deleteSection(s.id);
      if (mounted) showResult(context, 'Section deleted.');
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rbac = RbacService();
    final dept = AppSession().departmentName;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Course Sections',
            description: dept == null ? 'Courses, their teachers and enrolled students.' : 'Course sections in $dept.',
            action: rbac.can('sections', RbacAction.create)
                ? headerButton('Create Section', Icons.add, () => showDialog(context: context, builder: (_) => const SectionDialog()))
                : null,
          ),
          LiveList<CourseSection>(
            stream: _stream,
            builder: (context, sections) => FilterableList<CourseSection>(
              items: sections,
              searchHint: 'Search course, section or teacher',
              searchText: (s) => '${s.title} ${s.teacherName} ${s.session}',
              filters: [
                ListFilter('Department', (s) => s.departmentName),
                ListFilter('Teacher', (s) => s.teacherName),
                ListFilter('Session', (s) => s.session),
              ],
              sorts: [
                ListSort('Course', (s) => s.title),
                ListSort('Teacher', (s) => s.teacherName),
                ListSort('Most students', (s) => s.studentDocIds.length, descending: true),
                ListSort('Session', (s) => s.session),
              ],
              builder: (context, shown) => MentoringSection(
                title: 'Sections (${shown.length})',
                emptyMessage: 'No course sections yet. Create one to give teachers their course students.',
                children: [
                  for (final s in shown)
                    _SectionCard(
                      section: s,
                      onEdit: rbac.can('sections', RbacAction.edit)
                          ? () => showDialog(context: context, builder: (_) => SectionDialog(existing: s))
                          : null,
                      onDelete: rbac.can('sections', RbacAction.delete) ? () => _confirmDelete(s) : null,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final CourseSection section;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _SectionCard({required this.section, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final s = section;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.menu_book_outlined, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 4),
                Text(
                  'Teacher: ${s.teacherName} • ${s.studentDocIds.length} student(s)'
                  '${s.session.isEmpty ? '' : ' • ${s.session}'}${s.departmentName.isEmpty ? '' : ' • ${s.departmentName}'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (onEdit != null || onDelete != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
              onSelected: (v) => v == 'edit' ? onEdit?.call() : onDelete?.call(),
              itemBuilder: (_) => [
                if (onEdit != null) const PopupMenuItem(value: 'edit', child: Text('Edit Section')),
                if (onDelete != null) const PopupMenuItem(value: 'delete', child: Text('Delete Section', style: TextStyle(color: Colors.redAccent))),
              ],
            ),
        ],
      ),
    );
  }
}
