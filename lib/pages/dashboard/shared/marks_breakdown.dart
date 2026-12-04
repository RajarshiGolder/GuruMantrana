// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/assessment_models.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/section_models.dart';
import '../../../core/services/section_service.dart';
import '../../../core/services/risk_zone_service.dart';

/// Read-only view of one student's assessment marks in a section, for the
/// student and their mentor.
Future<void> showMarksBreakdown(BuildContext context, CourseSection section, String studentDocId) {
  return showDialog(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(section.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      content: SizedBox(width: 520, child: MarksBreakdown(section: section, studentDocId: studentDocId)),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    ),
  );
}

class MarksBreakdown extends StatefulWidget {
  final CourseSection section;
  final String studentDocId;
  const MarksBreakdown({super.key, required this.section, required this.studentDocId});

  @override
  State<MarksBreakdown> createState() => _MarksBreakdownState();
}

class _MarksBreakdownState extends State<MarksBreakdown> {
  late final Future<(MarkDistribution, RiskZones)> _distribution = () async {
    final dist = await SectionService().distributionOf(widget.section);
    // The course department's risk zones decide the colours.
    final zones = await RiskZoneService().forDepartment(widget.section.departmentId);
    return (dist, zones);
  }();
  RiskZones _zones = RiskZones.defaults;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(MarkDistribution, RiskZones)>(
      future: _distribution,
      builder: (context, snap) {
        if (snap.hasError) return Text('Could not load the mark distribution: ${snap.error}', style: const TextStyle(color: Colors.red));
        if (!snap.hasData) return const SkeletonLines(lines: 5);
        final (dist, zones) = snap.data!;
        _zones = zones;
        final grade = widget.section.grades[widget.studentDocId];
        if (dist.isEmpty) {
          return Text(
            grade == null ? 'No marks have been entered yet.' : 'Final grade: ${grade.summary}',
            style: const TextStyle(fontSize: 14),
          );
        }
        final marks = widget.section.assessmentMarks[widget.studentDocId] ?? const {};
        final result = dist.resultFor(marks);
        final attention = StudentAttention.evaluate(widget.studentDocId, [(widget.section, dist)], zones: zones);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!attention.isClear)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AttentionLevel.background(attention.level), borderRadius: BorderRadius.circular(10)),
                child: Text(
                  '${AttentionLevel.categoryName(attention.level)}: '
                  '${attention.reasons.where((r) => r.level == attention.level).map((r) => r.assessment).join(', ')}'
                  '${attention.level == AttentionLevel.serious ? '. Counselling with the mentor is recommended.' : '.'}',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AttentionLevel.color(attention.level)),
                ),
              ),
            for (final c in dist.components) _line(c, marks[c.key] ?? const [], result.scores[c.key]),
            const Divider(height: 24),
            Row(
              children: [
                const Expanded(child: Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                Text(
                  result.total == null ? '— / 100' : '${formatMarks(result.total!)} / 100',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              result.grade != null
                  ? 'Grade: ${result.grade!.letter} (${result.grade!.point.toStringAsFixed(2)})'
                  : 'In progress: the grade appears once every mark is entered.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: result.grade?.letter == 'F' ? Colors.red : (result.grade == null ? AppColors.textSecondary : AppColors.textPrimary),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _line(AssessmentComponent c, List<double?> entries, double? score) {
    final items = [for (var i = 0; i < c.items; i++) i < entries.length ? entries[i] : null];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(
                  [
                    c.countingLabel,
                    if (c.itemOutOf != c.marks) 'each out of ${formatMarks(c.itemOutOf)}',
                    if (c.repeated || items.first != null) 'entered: ${items.map((v) => v == null ? '—' : formatMarks(v)).join(', ')}',
                  ].join(' • '),
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Builder(builder: (context) {
            final level = score == null || c.marks <= 0 ? AttentionLevel.none : AttentionLevel.forPercent(score / c.marks * 100, _zones);
            return Text(
              score == null ? '— / ${formatMarks(c.marks)}' : '${formatMarks(score)} / ${formatMarks(c.marks)}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: level == AttentionLevel.none ? AppColors.textPrimary : AttentionLevel.color(level),
              ),
            );
          }),
        ],
      ),
    );
  }
}
