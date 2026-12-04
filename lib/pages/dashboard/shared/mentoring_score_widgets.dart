// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/notice.dart';
import '../../../core/forms/input_checks.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/mentoring_score.dart';
import '../../../core/services/mentoring_score_service.dart';
import 'mentoring_widgets.dart';
import 'filterable_list.dart';

/// "Score 104 • Good" pill.
class MentoringScoreBadge extends StatelessWidget {
  final double score;
  final bool compact;
  const MentoringScoreBadge({super.key, required this.score, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final color = MentoringScore.color(score);
    return Tooltip(
      message: 'Mentoring score: starts at ${MentoringScore.format(ScoreRules.startScore)}; '
          'grades, risk zones, teacher feedback, proctor records and session ratings move it.',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Text(
          compact ? 'Score ${MentoringScore.format(score)}' : 'Mentoring score ${MentoringScore.format(score)} • ${MentoringScore.band(score)}',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
        ),
      ),
    );
  }
}

/// The full history of a student's mentoring score, newest first.
class ScoreHistory extends StatefulWidget {
  final String studentDocId;
  final int? limit;
  const ScoreHistory({super.key, required this.studentDocId, this.limit});

  @override
  State<ScoreHistory> createState() => _ScoreHistoryState();
}

class _ScoreHistoryState extends State<ScoreHistory> {
  late final _stream = MentoringScoreService().streamEvents(widget.studentDocId);
  bool _all = false;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ScoreEvent>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) return Text('Could not load the score history: ${errorText(snap.error!)}', style: const TextStyle(color: Colors.red));
          if (!snap.hasData) return const SkeletonLines();
          final events = snap.data!;
          if (events.isEmpty) {
            return Text('No changes yet: the score is still the starting ${MentoringScore.format(ScoreRules.startScore)}.',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary));
          }
          Widget list(List<ScoreEvent> filtered) {
          final shown = widget.limit != null && !_all ? filtered.take(widget.limit!).toList() : filtered;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in shown)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(ScoreCategory.icon(e.category), size: 18, color: AppColors.textSecondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.reason, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            if (e.comment.isNotEmpty) Text('“${e.comment}”', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                            Text(
                              '${ScoreCategory.label(e.category)} • ${e.byName}${e.createdAt == null ? '' : ' • ${formatDateTime(e.createdAt!)}'}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            MentoringScore.formatChange(e.points),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: e.points > 0 ? Colors.green.shade700 : (e.points < 0 ? Colors.red.shade700 : AppColors.textSecondary),
                            ),
                          ),
                          Text('= ${MentoringScore.format(e.scoreAfter)}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
              if (widget.limit != null && filtered.length > widget.limit! && !_all)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: () => setState(() => _all = true), child: Text('Show all ${filtered.length} changes')),
                ),
            ],
          );
          }

          // A short history needs no search tools.
          if (events.length <= 3) return list(events);
          return FilterableList<ScoreEvent>(
            items: events,
            searchHint: 'Search reasons and comments',
            searchText: (e) => '${e.reason} ${e.comment} ${e.byName}',
            filters: [
              ListFilter('Category', (e) => ScoreCategory.label(e.category)),
              ListFilter('Change', (e) => e.points > 0 ? 'Gains' : (e.points < 0 ? 'Losses' : 'No change')),
              ListFilter('By', (e) => e.byName),
            ],
            sorts: [
              ListSort('Newest first', (e) => e.createdAt, descending: true),
              ListSort('Oldest first', (e) => e.createdAt),
              ListSort('Biggest loss first', (e) => e.points),
              ListSort('Biggest gain first', (e) => e.points, descending: true),
              ListSort('Category', (e) => ScoreCategory.label(e.category)),
            ],
            builder: (context, filtered) => list(filtered),
          );
        },
      );
}

/// Teacher feedback: academic and behaviour ratings with a comment.
Future<void> showTeacherFeedbackDialog(BuildContext context, String studentDocId, Map<String, dynamic> student) {
  var academic = 0;
  var behaviour = 0;
  final comment = TextEditingController();
  var busy = false;
  const hints = ['Very poor', 'Poor', 'Satisfactory', 'Good', 'Excellent'];
  return showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Feedback: ${student['fullName'] ?? 'Student'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Both ratings count towards the student\'s mentoring score.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 14),
              const Text('Academic performance *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              StarRating(value: academic, hints: hints, onChanged: busy ? null : (v) => setState(() => academic = v)),
              const SizedBox(height: 10),
              const Text('Behaviour *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              StarRating(value: behaviour, hints: hints, onChanged: busy ? null : (v) => setState(() => behaviour = v)),
              const SizedBox(height: 10),
              TextField(controller: comment, maxLines: 3, decoration: mentoringInput('Comment (optional, shown in the score history)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: busy
                ? null
                : () async {
                    if (warnFirst(dialogContext, [
                      academic == 0 ? 'Academic rating is required.' : null,
                      behaviour == 0 ? 'Behaviour rating is required.' : null,
                    ])) {
                      return;
                    }
                    await runDialogAction(
                      dialogContext,
                      setBusy: (v) => setState(() => busy = v),
                      success: 'Feedback recorded.',
                      action: () => MentoringScoreService().giveFeedback(studentDocId, student, academic: academic, behaviour: behaviour, comment: comment.text),
                    );
                  },
            child: Text(busy ? 'Saving…' : 'Save feedback'),
          ),
        ],
      ),
    ),
  );
}

/// Proctor office record: a commendation or a complaint.
Future<void> showProctorRecordDialog(BuildContext context, String studentDocId, Map<String, dynamic> student) async {
  final rules = await MentoringScoreService().rules();
  if (!context.mounted) return;
  var type = ProctorRecordType.complaintMinor;
  final description = TextEditingController();
  var busy = false;
  return showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Proctor record: ${student['fullName'] ?? 'Student'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: type,
                isExpanded: true,
                decoration: mentoringInput('Type'),
                items: [
                  for (final t in ProctorRecordType.all)
                    DropdownMenuItem(value: t, child: Text('${ProctorRecordType.label(t)} (${MentoringScore.formatChange(rules.forProctor(t))})')),
                ],
                onChanged: busy ? null : (v) => setState(() => type = v ?? type),
              ),
              const SizedBox(height: 12),
              TextField(controller: description, maxLines: 4, decoration: mentoringInput('What happened? *')),
              const SizedBox(height: 8),
              const Text('Records are permanent and appear in the student\'s mentoring score history.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: busy
                ? null
                : () async {
                    if (warnFirst(dialogContext, [Check.text(description.text, 'Description', max: 2000)])) return;
                    await runDialogAction(
                      dialogContext,
                      setBusy: (v) => setState(() => busy = v),
                      success: 'Record added.',
                      action: () => MentoringScoreService().addProctorRecord(studentDocId, student, type: type, description: description.text),
                    );
                  },
            child: Text(busy ? 'Saving…' : 'Add record'),
          ),
        ],
      ),
    ),
  );
}
