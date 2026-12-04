// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/notice.dart';
import '../../../core/forms/input_checks.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/assessment_models.dart';
import '../../../core/services/assessment_service.dart';
import '../../../core/services/university_admin_service.dart';
import 'mentoring_widgets.dart';

/// Create ([docId] null) or edit a course with its type and 100-mark
/// distribution. Coordinators are fixed to their own department.
Future<void> showCourseDialog(BuildContext context, {String? docId, Map<String, dynamic>? existing, String? departmentId}) {
  return showDialog(
    context: context,
    builder: (_) => _CourseDialog(docId: docId, existing: existing ?? const {}, initialDepartment: departmentId),
  );
}

class _Line {
  String? key;
  String method;
  final TextEditingController marks;
  final TextEditingController items;
  final TextEditingController bestOf;
  final TextEditingController outOf;

  _Line({this.key, this.method = CountMethod.best, String marks = '', String items = '1', String bestOf = '1', String outOf = ''})
      : marks = TextEditingController(text: marks),
        items = TextEditingController(text: items),
        bestOf = TextEditingController(text: bestOf),
        outOf = TextEditingController(text: outOf);

  factory _Line.from(AssessmentComponent c) => _Line(
        key: c.key,
        method: c.method == CountMethod.single ? CountMethod.best : c.method,
        marks: formatMarks(c.marks),
        items: '${c.items}',
        bestOf: '${c.bestOf}',
        outOf: c.itemOutOf == c.marks ? '' : formatMarks(c.itemOutOf),
      );

  double get marksValue => double.tryParse(marks.text.trim()) ?? 0;
  int get itemsValue => int.tryParse(items.text.trim()) ?? 1;

  AssessmentComponent toComponent(String name) {
    final m = marksValue;
    final n = itemsValue;
    return AssessmentComponent(
      key: key ?? '',
      name: name,
      marks: m,
      items: n,
      method: n > 1 ? method : CountMethod.single,
      bestOf: int.tryParse(bestOf.text.trim()) ?? 1,
      itemOutOf: double.tryParse(outOf.text.trim()) ?? m,
    );
  }

  void dispose() {
    marks.dispose();
    items.dispose();
    bestOf.dispose();
    outOf.dispose();
  }
}

class _CourseDialog extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic> existing;
  final String? initialDepartment;

  const _CourseDialog({required this.docId, required this.existing, required this.initialDepartment});

  @override
  State<_CourseDialog> createState() => _CourseDialogState();
}

class _CourseDialogState extends State<_CourseDialog> {
  late final TextEditingController _code = TextEditingController(text: widget.existing['id'] as String? ?? '');
  late final TextEditingController _name = TextEditingController(text: widget.existing['name'] as String? ?? '');
  late String? _department = AssessmentService().scopeDepartmentId ??
      (widget.existing['departmentId'] as String?) ??
      widget.initialDepartment;
  late String _type = (widget.existing['courseType'] as String?) ?? CourseType.theory;
  late final List<_Line> _lines = [
    for (final c in MarkDistribution.fromList(widget.existing['distribution']).components) _Line.from(c),
  ];
  final _departments = UniversityAdminService().streamDepartments();
  Stream<List<AssessmentType>>? _types;
  bool _busy = false;

  bool get _locked => AssessmentService().scopeDepartmentId != null;

  @override
  void initState() {
    super.initState();
    if (_department != null) _types = AssessmentService().streamTypes(_department!);
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  void _setDepartment(String? id) {
    if (id == _department) return;
    setState(() {
      _department = id;
      _types = id == null ? null : AssessmentService().streamTypes(id);
      for (final l in _lines) {
        l.dispose();
      }
      _lines.clear();
    });
  }

  MarkDistribution _distribution(Map<String, AssessmentType> types) => MarkDistribution([
        for (final l in _lines) l.toComponent(types[l.key]?.name ?? 'Assessment'),
      ]);

  Future<void> _save(Map<String, AssessmentType> types) async {
    if (warnFirst(context, [
      Check.code(_code.text, label: 'Course ID'),
      Check.text(_name.text, 'Course name', max: 120),
      _department == null ? 'Department is required.' : null,
      for (final l in _lines) ...[
        l.key == null ? 'Choose an assessment for every row.' : null,
        Check.number(l.marks.text, label: 'Marks', required: true, min: 0, max: 100),
        Check.number(l.items.text, label: 'Items', min: 1, whole: true),
        Check.number(l.outOf.text, label: 'Each out of', min: 0),
      ],
    ])) {
      return;
    }
    setState(() => _busy = true);
    try {
      await AssessmentService().saveCourse(
        docId: widget.docId,
        code: _code.text,
        name: _name.text,
        departmentId: _department!,
        courseType: _type,
        distribution: _distribution(types),
      );
      if (!mounted) return;
      Navigator.pop(context);
      showResult(context, widget.docId == null ? 'Course created.' : 'Course updated.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showResult(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(widget.docId == null ? 'Add Course' : 'Edit Course', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(
        width: 680,
        child: StreamBuilder<List<AssessmentType>>(
          stream: _types,
          builder: (context, typeSnap) {
            final allTypes = typeSnap.data ?? const <AssessmentType>[];
            final usable = allTypes.where((t) => AppliesTo.matches(t.appliesTo, _type)).toList();
            final byId = {for (final t in allTypes) t.id: t};
            final total = _lines.fold<double>(0, (s, l) => s + l.marksValue);
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(width: 200, child: TextField(controller: _code, decoration: mentoringInput('Course ID (e.g. CSE-301)'))),
                      SizedBox(width: 420, child: TextField(controller: _name, decoration: mentoringInput('Course name'))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<QuerySnapshot>(
                    stream: _departments,
                    builder: (context, snap) {
                      final docs = snap.data?.docs ?? const [];
                      return DropdownButtonFormField<String>(
                        initialValue: docs.any((d) => d.id == _department) ? _department : null,
                        decoration: mentoringInput(snap.hasData ? 'Department' : 'Loading departments...'),
                        items: [
                          for (final d in docs)
                            DropdownMenuItem(value: d.id, child: Text('${(d.data() as Map)['name'] ?? d.id}')),
                        ],
                        onChanged: _locked ? null : _setDepartment,
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text('Course type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: CourseType.theory, label: Text('Theory'), icon: Icon(Icons.menu_book_outlined, size: 18)),
                      ButtonSegment(value: CourseType.lab, label: Text('Lab'), icon: Icon(Icons.science_outlined, size: 18)),
                    ],
                    selected: {_type},
                    onSelectionChanged: (s) => setState(() {
                      _type = s.first;
                      // Drop lines whose type does not apply to the new course type.
                      _lines.removeWhere((l) {
                        final t = byId[l.key];
                        final remove = t != null && !AppliesTo.matches(t.appliesTo, _type);
                        if (remove) l.dispose();
                        return remove;
                      });
                    }),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(child: Text('Mark distribution (100 marks)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (total - 100).abs() < 0.001 ? Colors.green.shade50 : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Total: ${formatMarks(total)} / 100',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: (total - 100).abs() < 0.001 ? Colors.green.shade900 : Colors.orange.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_department == null)
                    const Text('Choose a department to see its assessment types.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary))
                  else if (typeSnap.hasData && usable.isEmpty)
                    Text(
                      'This department has no assessment types for ${CourseType.label(_type).toLowerCase()} courses yet. '
                      'Add them under Courses & Assessments → Assessment Types.',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  for (final line in _lines) _lineEditor(line, usable),
                  if (_department != null && usable.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => setState(() => _lines.add(_Line())),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add assessment'),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        StreamBuilder<List<AssessmentType>>(
          stream: _types,
          builder: (context, snap) {
            final byId = {for (final t in snap.data ?? const <AssessmentType>[]) t.id: t};
            return ElevatedButton(
              onPressed: _busy ? null : () => _save(byId),
              child: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(widget.docId == null ? 'Create Course' : 'Save Changes'),
            );
          },
        ),
      ],
    );
  }

  Widget _lineEditor(_Line line, List<AssessmentType> usable) {
    final repeated = line.itemsValue > 1;
    final taken = _lines.where((l) => l != line).map((l) => l.key).toSet();
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 190,
            child: DropdownButtonFormField<String>(
              initialValue: usable.any((t) => t.id == line.key) ? line.key : null,
              isExpanded: true,
              decoration: mentoringInput('Assessment'),
              items: [
                for (final t in usable)
                  if (!taken.contains(t.id) || t.id == line.key) DropdownMenuItem(value: t.id, child: Text(t.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => line.key = v),
            ),
          ),
          SizedBox(width: 80, child: _numField(line.marks, 'Marks')),
          SizedBox(width: 80, child: _numField(line.items, 'Items', integer: true)),
          if (repeated)
            SizedBox(
              width: 170,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: line.method,
                decoration: mentoringInput('Counting'),
                items: const [
                  DropdownMenuItem(value: CountMethod.best, child: Text('Best of')),
                  DropdownMenuItem(value: CountMethod.average, child: Text('Average of all')),
                ],
                onChanged: (v) => setState(() => line.method = v ?? CountMethod.best),
              ),
            ),
          if (repeated && line.method == CountMethod.best) SizedBox(width: 80, child: _numField(line.bestOf, 'Best', integer: true)),
          SizedBox(width: 110, child: _numField(line.outOf, 'Each out of')),
          IconButton(
            tooltip: 'Remove',
            onPressed: () => setState(() {
              _lines.remove(line);
              line.dispose();
            }),
            icon: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _numField(TextEditingController c, String hint, {bool integer = false}) => TextField(
        controller: c,
        keyboardType: TextInputType.numberWithOptions(decimal: !integer),
        inputFormatters: integer ? Typing.digits : Typing.decimal,
        decoration: mentoringInput(hint).copyWith(labelText: hint, hintText: hint == 'Each out of' ? 'same as marks' : null),
        onChanged: (_) => setState(() {}),
      );
}
