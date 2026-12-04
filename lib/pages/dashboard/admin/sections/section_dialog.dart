// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/notice.dart';
import '../../../../core/forms/input_checks.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/department_option.dart';
import '../../../../core/models/section_models.dart';
import '../../../../core/services/section_service.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/department_dropdown.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/student_picker.dart';

/// Creates or edits a course section: course, section name, session,
/// department, teacher and enrolled students (from that department).
class SectionDialog extends StatefulWidget {
  final CourseSection? existing;

  const SectionDialog({super.key, this.existing});

  @override
  State<SectionDialog> createState() => _SectionDialogState();
}

class _SectionDialogState extends State<SectionDialog> {
  final _service = UniversityAdminService();
  final _sectionName = TextEditingController();
  final _session = TextEditingController();
  final Set<String> _students = {};
  final _courses = UniversityAdminService().streamCourses();
  final _teachers = UniversityAdminService().streamMentors();

  List<DepartmentOption> _departments = [];
  bool _loadingDepartments = true;
  String? _courseDocId;
  String? _departmentId;
  String? _teacherId;
  bool _busy = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    if (s != null) {
      _courseDocId = s.courseDocId;
      _sectionName.text = s.sectionName;
      _session.text = s.session;
      _departmentId = s.departmentId;
      _teacherId = s.teacherId;
      _students.addAll(s.studentDocIds);
    }
    _service.getDepartments().then((depts) {
      if (!mounted) return;
      setState(() {
        _departments = depts;
        _loadingDepartments = false;
        if (_departmentId == null && depts.length == 1) _departmentId = depts.first.id;
      });
    });
  }

  @override
  void dispose() {
    _sectionName.dispose();
    _session.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (warnFirst(context, [
      _courseDocId == null ? 'Course is required.' : null,
      Check.text(_sectionName.text, 'Section', max: 30),
      _departmentId == null ? 'Department is required.' : null,
      _teacherId == null ? 'Teacher is required.' : null,
    ])) {
      return;
    }
    setState(() => _busy = true);
    try {
      final service = SectionService();
      if (_isEdit) {
        await service.updateSection(
          widget.existing!.id,
          courseDocId: _courseDocId!,
          sectionName: _sectionName.text,
          session: _session.text,
          departmentId: _departmentId!,
          teacherId: _teacherId!,
          studentDocIds: _students.toList(),
        );
      } else {
        await service.createSection(
          courseDocId: _courseDocId!,
          sectionName: _sectionName.text,
          session: _session.text,
          departmentId: _departmentId!,
          teacherId: _teacherId!,
          studentDocIds: _students.toList(),
        );
      }
      if (mounted) {
        Navigator.pop(context, true);
        showResult(context, _isEdit ? 'Section updated.' : 'Section created.');
      }
    } catch (e) {
      if (mounted) {
        showResult(context, errorText(e), error: true);
        setState(() => _busy = false);
      }
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  Widget _dropdown(Stream<QuerySnapshot> stream, String? value, String hint, String emptyHint, String Function(Map<String, dynamic>) label, ValueChanged<String?> onChanged) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final empty = snapshot.hasData && docs.isEmpty;
        return DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: docs.any((d) => d.id == value) ? value : null,
          isExpanded: true,
          decoration: mentoringInput(!snapshot.hasData ? 'Loading...' : empty ? emptyHint : hint),
          items: [
            for (final d in docs)
              DropdownMenuItem(value: d.id, child: Text(label(d.data() as Map<String, dynamic>), overflow: TextOverflow.ellipsis)),
          ],
          onChanged: empty ? null : onChanged,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(_isEdit ? 'Edit Section' : 'Create Section', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Course *'),
              _dropdown(_courses, _courseDocId, 'Select a course', 'No courses yet — add one in Academic Management',
                  (c) => '${c['id'] ?? ''} ${c['name'] ?? ''}'.trim(), (v) => setState(() => _courseDocId = v)),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Section *'),
                        TextField(controller: _sectionName, decoration: mentoringInput('e.g. A')),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Session'),
                        TextField(controller: _session, decoration: mentoringInput('e.g. Spring 2027')),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DepartmentDropdown(
                options: _departments,
                value: _departmentId,
                loading: _loadingDepartments,
                decoration: mentoringInput(''),
                onChanged: (v) => setState(() {
                  _departmentId = v;
                  _students.clear(); // enrolment follows the department
                }),
              ),
              _label('Teacher *'),
              _dropdown(_teachers, _teacherId, 'Select a teacher', 'No teachers yet',
                  (t) => '${t['fullName']}${t['department'] == null ? '' : ' • ${t['department']}'}', (v) => setState(() => _teacherId = v)),
              _label('Enrolled students (${_students.length})'),
              if (_departmentId == null)
                const Text('Choose a department to list its students.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary))
              else
                // The department's students: first 50, server search, and
                // the enrolled ones; never the whole list.
                StudentPicker(
                  key: ValueKey(_departmentId),
                  selected: _students,
                  departmentId: _departmentId,
                  onChanged: () => setState(() {}),
                  maxHeight: 240,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        ElevatedButton(
          onPressed: _busy ? null : _submit,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.textPrimary, elevation: 0),
          child: _busy
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary))
              : Text(_isEdit ? 'Save Changes' : 'Create Section'),
        ),
      ],
    );
  }
}
