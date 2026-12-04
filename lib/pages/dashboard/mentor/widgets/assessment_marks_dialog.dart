// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/forms/input_checks.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/assessment_models.dart';
import '../../../../core/models/attention.dart';
import '../../../../core/models/section_models.dart';
import '../../../../core/services/section_service.dart';
import '../../../../core/services/risk_zone_service.dart';
import '../../shared/mentoring_widgets.dart';
import 'grade_entry_dialog.dart';

/// Opens marks entry for a section: by assessment when the course has a
/// mark distribution, otherwise the simple total-marks entry.
Future<void> showMarksEntry(BuildContext context, CourseSection section, List<Map<String, dynamic>> students) async {
  final distribution = await SectionService().distributionOf(section);
  final zones = await RiskZoneService().forDepartment(section.departmentId);
  if (!context.mounted) return;
  await showDialog(
    context: context,
    builder: (_) => distribution.isEmpty
        ? GradeEntryDialog(section: section, students: students)
        : AssessmentMarksDialog(section: section, students: students, distribution: distribution, zones: zones),
  );
}

/// The section's teacher enters each assessment item for every student;
/// totals and grades follow the course's mark distribution.
class AssessmentMarksDialog extends StatefulWidget {
  final CourseSection section;
  final List<Map<String, dynamic>> students;
  final MarkDistribution distribution;

  /// The course department's risk zones (colours and attention levels).
  final RiskZones zones;

  const AssessmentMarksDialog({super.key, required this.section, required this.students, required this.distribution, this.zones = RiskZones.defaults});

  @override
  State<AssessmentMarksDialog> createState() => _AssessmentMarksDialogState();
}

class _AssessmentMarksDialogState extends State<AssessmentMarksDialog> {
  /// student doc ID -> component key -> one controller per item.
  final Map<String, Map<String, List<TextEditingController>>> _fields = {};
  bool _busy = false;
  final _horizontal = ScrollController();

  List<AssessmentComponent> get _components => widget.distribution.components;

  @override
  void initState() {
    super.initState();
    for (final st in widget.students) {
      final id = st['_docId'] as String;
      final saved = widget.section.assessmentMarks[id] ?? const {};
      _fields[id] = {
        for (final c in _components)
          c.key: [
            for (var i = 0; i < c.items; i++)
              TextEditingController(
                text: () {
                  final list = saved[c.key];
                  final v = list != null && i < list.length ? list[i] : null;
                  return v == null ? '' : formatMarks(v);
                }(),
              ),
          ],
      };
    }
  }

  @override
  void dispose() {
    _horizontal.dispose();
    for (final perStudent in _fields.values) {
      for (final list in perStudent.values) {
        for (final c in list) {
          c.dispose();
        }
      }
    }
    super.dispose();
  }

  /// Parsed marks of one student; throws on a value that is not a number.
  Map<String, List<double?>> _marksOf(String studentId) => {
        for (final c in _components)
          c.key: [
            for (final f in _fields[studentId]![c.key]!)
              f.text.trim().isEmpty
                  ? null
                  : (double.tryParse(f.text.trim()) ?? (throw Exception('"${f.text}" is not a number.'))),
          ],
      };

  Map<String, List<double?>>? _tryMarksOf(String id) {
    try {
      return _marksOf(id);
    } catch (_) {
      return null;
    }
  }

  Future<void> _save() async {
    final Map<String, Map<String, List<double?>>> all;
    try {
      all = {for (final id in _fields.keys) id: _marksOf(id)};
    } catch (e) {
      showResult(context, errorText(e), error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await SectionService().saveAssessmentMarks(widget.section.id, all);
      if (!mounted) return;
      Navigator.pop(context);
      showResult(context, 'Marks saved.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showResult(context, errorText(e), error: true);
    }
  }

  static const _cell = 64.0;
  static const _nameWidth = 190.0;

  // Each assessment column is at least 96 px wide so its name fits; its
  // item boxes share that width.
  static double _colWidth(AssessmentComponent c) => c.items * (_cell + 6) < 96 ? 96 : c.items * (_cell + 6);
  static double _fieldWidth(AssessmentComponent c) => _colWidth(c) / c.items - 6;

  Widget _header(String text, double width, {String? tooltip}) => SizedBox(
        width: width,
        child: Tooltip(
          message: tooltip ?? '',
          child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final tableWidth = _nameWidth + _components.fold<double>(0, (s, c) => s + _colWidth(c)) + 2 * 90;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Marks: ${widget.section.title}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          const SizedBox(height: 6),
          Text(
            _components.map((c) => '${c.name} ${formatMarks(c.marks)}'
                '${c.repeated ? ' (${c.method == CountMethod.best ? 'best ${c.bestOf} of ${c.items}' : 'average of ${c.items}'})' : ''}'
                '${c.itemOutOf != c.marks ? ', each /${formatMarks(c.itemOutOf)}' : ''}').join('  •  '),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w400),
          ),
        ],
      ),
      content: SizedBox(
        width: 900,
        height: 480,
        // The scrollbar and the horizontal scroll share a controller, so
        // moving between boxes with Tab can scroll the grid safely.
        child: Scrollbar(
          controller: _horizontal,
          child: SingleChildScrollView(
            controller: _horizontal,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: ListView(
                children: [
                  // Header: assessment names, then their items.
                  Row(
                    children: [
                      const SizedBox(width: _nameWidth, child: Text('Student', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                      for (final c in _components)
                        _header('${c.name}\n/${formatMarks(c.itemOutOf)} each', _colWidth(c), tooltip: c.countingLabel),
                      _header('Total\n/100', 90),
                      _header('Grade', 90),
                    ],
                  ),
                  Row(
                    children: [
                      const SizedBox(width: _nameWidth),
                      for (final c in _components)
                        for (var i = 0; i < c.items; i++) _header(c.repeated ? '${i + 1}' : '', _fieldWidth(c) + 6),
                    ],
                  ),
                  const Divider(),
                  for (final st in widget.students) _row(st),
                ],
              ),
            ),
          ),
        ),
      ),
      actions: [
        Text('Empty box = not in yet. Risk zones: ${widget.zones.describe()}. Serious risk requests counselling automatically.',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _busy ? null : _save,
          child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save Marks'),
        ),
      ],
    );
  }

  /// Risk level of one entered item, as a share of what it is marked out of.
  String _itemLevel(TextEditingController f, AssessmentComponent c) {
    final v = double.tryParse(f.text.trim());
    if (v == null || c.itemOutOf <= 0) return AttentionLevel.none;
    return AttentionLevel.forPercent(v / c.itemOutOf * 100, widget.zones);
  }

  Widget _row(Map<String, dynamic> st) {
    final id = st['_docId'] as String;
    final marks = _tryMarksOf(id);
    final result = marks == null ? null : widget.distribution.resultFor(marks);
    final grade = result?.grade;
    // The student's attention level from their assessment scores so far.
    final reasons = <String>[];
    var level = AttentionLevel.none;
    if (result != null) {
      for (final c in _components) {
        final s = result.scores[c.key];
        if (s == null || c.marks <= 0) continue;
        final l = AttentionLevel.forPercent(s / c.marks * 100, widget.zones);
        if (l != AttentionLevel.none) {
          level = AttentionLevel.worst(level, l);
          reasons.add('${c.name}: ${formatMarks(s)}/${formatMarks(c.marks)} (${(s / c.marks * 100).round()}%)');
        }
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: _nameWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${st['fullName']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                Text('${st['studentId'] ?? ''}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          for (final c in _components)
            for (final f in _fields[id]![c.key]!)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: SizedBox(
                  width: _fieldWidth(c),
                  child: TextField(
                    controller: f,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: Typing.decimal,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      // Coloured by the department's risk zones.
                      filled: _itemLevel(f, c) != AttentionLevel.none,
                      fillColor: AttentionLevel.background(_itemLevel(f, c)),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
          SizedBox(
            width: 90,
            child: Text(
              result?.total == null ? '—' : '${formatMarks(result!.total!)}${result.complete ? '' : '*'}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(
            width: 90,
            child: Tooltip(
              message: level == AttentionLevel.none ? '' : '${AttentionLevel.label(level)}: ${reasons.join('; ')}',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (level != AttentionLevel.none) ...[
                    Icon(Icons.circle, size: 9, color: AttentionLevel.color(level)),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      marks == null ? 'Check marks' : (grade == null ? 'In progress' : '${grade.letter} (${grade.point.toStringAsFixed(2)})'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: marks == null ? Colors.red : (grade?.letter == 'F' ? Colors.red : AppColors.textPrimary),
                      ),
                    ),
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
