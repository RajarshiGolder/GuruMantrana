// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/department_option.dart';
import '../../../../core/models/section_models.dart';
import '../../../../core/services/section_service.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/department_dropdown.dart';
import '../../shared/mentoring_widgets.dart';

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
  final _allStudents = UniversityAdminService().streamStudents();

  List<DepartmentOption> _departments = [];
  bool _loadingDepartments = true;
  String? _courseDocId;
  String? _departmentId;
  String? _teacherId;
  String _search = '';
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
    if (_courseDocId == null || _departmentId == null || _teacherId == null) {
      showResult(context, 'Choose a course, a department and a teacher.', error: true);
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
              else ...[
                TextField(
                  decoration: mentoringInput('Search students').copyWith(prefixIcon: const Icon(Icons.search, size: 20)),
                  onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                ),
                const SizedBox(height: 8),
                Container(
                  constraints: const BoxConstraints(maxHeight: 240),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _allStudents,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                      }
                      final students = snapshot.data!.docs.where((d) {
                        final data = d.data() as Map<String, dynamic>;
                        if (data['departmentId'] != _departmentId) return false;
                        return _search.isEmpty || '${data['fullName']} ${data['studentId']}'.toLowerCase().contains(_search);
                      }).toList();
                      if (students.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No students in this department.', style: TextStyle(color: AppColors.textSecondary)),
                        );
                      }
                      return Material(
                        type: MaterialType.transparency,
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (final d in students)
                              CheckboxListTile(
                                dense: true,
                                controlAffinity: ListTileControlAffinity.leading,
                                activeColor: AppColors.accent,
                                checkColor: AppColors.textPrimary,
                                value: _students.contains(d.id),
                                title: Text('${(d.data() as Map<String, dynamic>)['fullName']}'),
                                subtitle: Text('ID: ${(d.data() as Map<String, dynamic>)['studentId'] ?? '-'}'),
                                onChanged: (on) => setState(() => on == true ? _students.add(d.id) : _students.remove(d.id)),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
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
