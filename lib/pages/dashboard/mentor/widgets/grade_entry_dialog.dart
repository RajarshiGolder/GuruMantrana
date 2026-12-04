// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/forms/input_checks.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/section_models.dart';
import '../../../../core/services/section_service.dart';
import '../../shared/mentoring_widgets.dart';

/// The section's teacher enters marks (0–100) for each enrolled student; the
/// letter grade and grade point are worked out from the grading scale.
class GradeEntryDialog extends StatefulWidget {
  final CourseSection section;
  final List<Map<String, dynamic>> students;

  const GradeEntryDialog({super.key, required this.section, required this.students});

  @override
  State<GradeEntryDialog> createState() => _GradeEntryDialogState();
}

class _GradeEntryDialogState extends State<GradeEntryDialog> {
  final Map<String, TextEditingController> _marks = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final st in widget.students) {
      final id = st['_docId'] as String;
      final existing = widget.section.grades[id];
      final text = existing == null ? '' : (existing.marks % 1 == 0 ? '${existing.marks.toInt()}' : '${existing.marks}');
      _marks[id] = TextEditingController(text: text)..addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in _marks.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// The grade a field would give, or an error message, or null when empty.
  (String?, String?) _preview(String text) {
    if (text.trim().isEmpty) return (null, null);
    final value = double.tryParse(text.trim());
    if (value == null || value < 0 || value > 100) return (null, 'Enter 0–100');
    final band = GradingScale.bandFor(value);
    return ('${band.letter} (${band.point.toStringAsFixed(2)})', null);
  }

  Future<void> _save() async {
    final values = <String, double?>{};
    for (final e in _marks.entries) {
      final text = e.value.text.trim();
      if (text.isEmpty) {
        // Only clear results that existed; untouched empty rows are skipped.
        if (widget.section.grades.containsKey(e.key)) values[e.key] = null;
        continue;
      }
      final value = double.tryParse(text);
      if (value == null || value < 0 || value > 100) {
        showResult(context, 'Marks must be numbers between 0 and 100.', error: true);
        return;
      }
      values[e.key] = value;
    }
    setState(() => _busy = true);
    try {
      await SectionService().saveGrades(widget.section.id, values);
      if (mounted) {
        Navigator.pop(context, true);
        showResult(context, 'Grades saved.');
      }
    } catch (e) {
      if (mounted) {
        showResult(context, errorText(e), error: true);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Grades: ${widget.section.title}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter marks out of 100. The grade is set from the scale (A+ 80+, A 75+, A- 70+, B+ 65+, B 60+, '
                'B- 55+, C+ 50+, C 45+, D 40+, F below 40). Leave a field empty to remove a result.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              for (final st in widget.students)
                Builder(builder: (context) {
                  final id = st['_docId'] as String;
                  final (grade, error) = _preview(_marks[id]!.text);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${st['fullName']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              Text('ID: ${st['studentId'] ?? '-'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: _marks[id],
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: Typing.decimal,
                            decoration: mentoringInput('Marks').copyWith(errorText: error),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 80,
                          child: Text(grade ?? '—', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        ElevatedButton(
          onPressed: _busy ? null : _save,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.textPrimary, elevation: 0),
          child: _busy
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary))
              : const Text('Save Grades'),
        ),
      ],
    );
  }
}
