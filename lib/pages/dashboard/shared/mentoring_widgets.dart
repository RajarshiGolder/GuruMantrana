// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/forms/input_checks.dart';
import '../../../core/widgets/notice.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/mentoring_models.dart';
import '../../../core/services/mentoring_service.dart';

/// Shared pieces for counselling requests and meetings, used by the teacher,
/// student and coordinator pages.

String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

String formatDateTime(DateTime d) =>
    '${formatDate(d)} at ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String errorText(Object e) => e.toString().replaceFirst('Exception: ', '').replaceFirst('Bad state: ', '');

void showResult(BuildContext context, String message, {bool error = false}) {
  if (error) return showProblem(context, message);
  hideWarning();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: Colors.green,
    behavior: SnackBarBehavior.floating,
  ));
}

/// Runs a dialog's save [action]: shows it is busy, closes the dialog when the
/// save succeeds and shows the result. The navigator and messenger are taken
/// before waiting, so this works even when saving removes the card (or page)
/// the dialog was opened from. On an error the dialog stays open for a retry.
Future<void> runDialogAction(
  BuildContext dialogContext, {
  required void Function(bool busy) setBusy,
  required Future<void> Function() action,
  required String success,
}) async {
  final navigator = Navigator.of(dialogContext);
  final messenger = ScaffoldMessenger.of(dialogContext);
  hideWarning();
  void say(String message, Color color) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), backgroundColor: color, behavior: SnackBarBehavior.floating));
  setBusy(true);
  try {
    await action();
    if (dialogContext.mounted) navigator.pop();
    say(success, Colors.green);
  } catch (e) {
    if (dialogContext.mounted) {
      showProblem(dialogContext, errorText(e));
      setBusy(false);
    } else {
      say(errorText(e), Colors.redAccent);
    }
  }
}

InputDecoration mentoringInput(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.textPrimary, width: 1.5)),
    );

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  Color get _color {
    switch (status) {
      case CounsellingStatus.pending:
      case MeetingStatus.scheduled:
        return Colors.orange;
      case CounsellingStatus.accepted:
        return Colors.blue;
      case CounsellingStatus.completed:
      case 'Approved': // mentee drop requests
        return Colors.green;
      default:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: _color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(status, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _color)),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: child,
    );
  }
}

class _Box extends StatelessWidget {
  final String label;
  final String text;
  const _Box(this.label, this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 13, height: 1.4)),
        ],
      ),
    );
  }
}

/// One counselling request. [actions] are shown at the bottom when given.
class CounsellingRequestCard extends StatelessWidget {
  final CounsellingRequest request;
  final bool showStudent;
  final bool showMentor;
  final List<Widget> actions;

  const CounsellingRequestCard({
    super.key,
    required this.request,
    this.showStudent = true,
    this.showMentor = false,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final r = request;
    final who = [
      if (showStudent) '${r.studentName}${r.studentId.isEmpty ? '' : ' (${r.studentId})'}',
      if (showMentor) 'Mentor: ${r.mentorName}',
    ].join(' • ');
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(r.subject, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              StatusChip(r.status),
            ],
          ),
          const SizedBox(height: 6),
          if (who.isNotEmpty) Text(who, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          Text(
            '${r.category} • requested by ${r.requestedByName}${r.requestedByRole.isEmpty ? '' : ' (${r.requestedByRole})'} on ${formatDate(r.createdAt)}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          _Box('Message', r.message),
          if (r.mentorResponse != null && r.mentorResponse!.isNotEmpty) _Box('Mentor reply', r.mentorResponse!),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }
}

/// One meeting. [actions] are shown at the bottom when given.
class MeetingCard extends StatelessWidget {
  final MentoringMeeting meeting;
  final bool showStudent;
  final bool showMentor;
  final List<Widget> actions;

  const MeetingCard({
    super.key,
    required this.meeting,
    this.showStudent = true,
    this.showMentor = false,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final m = meeting;
    final who = [
      if (showStudent) '${m.studentName}${m.studentId.isEmpty ? '' : ' (${m.studentId})'}',
      if (showMentor) 'Mentor: ${m.mentorName}',
    ].join(' • ');
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(m.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              StatusChip(m.status),
            ],
          ),
          const SizedBox(height: 6),
          if (who.isNotEmpty) Text(who, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          Text(
            '${formatDateTime(m.dateTime)} • ${m.durationMinutes} min • ${m.mode}${m.location.isEmpty ? '' : ' • ${m.location}'}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (m.agenda.isNotEmpty) _Box('Agenda', m.agenda),
          if (m.notes != null && m.notes!.isNotEmpty) _Box('Notes', m.notes!),
          if (m.agreedActions != null && m.agreedActions!.isNotEmpty) _Box('Agreed actions', m.agreedActions!),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ],
      ),
    );
  }
}

/// A small primary or outlined button for card actions.
Widget cardAction(String label, VoidCallback onPressed, {bool primary = false, bool danger = false}) {
  if (primary) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
  return OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: danger ? Colors.redAccent : AppColors.textPrimary,
      side: BorderSide(color: danger ? Colors.red.shade200 : AppColors.border),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
  );
}

/// Asks for a short text (e.g. a decline reason) and runs [onSubmit] with it.
Future<void> showTextPrompt(
  BuildContext context, {
  required String title,
  required String hint,
  required String submitLabel,
  required Future<void> Function(String text) onSubmit,
  required String successMessage,
  bool required = true,
  String label = 'This box',
}) {
  final controller = TextEditingController();
  bool busy = false;
  return showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: SizedBox(
          width: 420,
          child: TextField(controller: controller, maxLines: 3, decoration: mentoringInput(hint)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
          ElevatedButton(
            onPressed: busy
                ? null
                : () async {
                    if (required && warnFirst(dialogContext, [Check.text(controller.text, label, max: 2000)])) return;
                    await runDialogAction(
                      dialogContext,
                      setBusy: (v) => setState(() => busy = v),
                      success: successMessage,
                      action: () => onSubmit(controller.text),
                    );
                  },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.textPrimary, elevation: 0),
            child: Text(busy ? 'Saving…' : submitLabel),
          ),
        ],
      ),
    ),
  );
}

/// Mentor records what happened in a meeting.
/// Five tappable stars for a 1–5 rating (0 = not rated yet).
class StarRating extends StatelessWidget {
  final int value;
  final ValueChanged<int>? onChanged;
  final List<String> hints;
  const StarRating({super.key, required this.value, this.onChanged, this.hints = const []});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            IconButton(
              tooltip: i <= hints.length ? hints[i - 1] : '$i / 5',
              visualDensity: VisualDensity.compact,
              onPressed: onChanged == null ? null : () => onChanged!(i),
              icon: Icon(i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: i <= value ? Colors.amber.shade700 : AppColors.textSecondary, size: 28),
            ),
          if (value > 0 && value <= hints.length) ...[
            const SizedBox(width: 6),
            Text(hints[value - 1], style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ],
      );
}

Future<void> showCompleteMeetingDialog(BuildContext context, MentoringMeeting meeting) {
  final notes = TextEditingController();
  final actions = TextEditingController();
  bool busy = false;
  var rating = 0;
  return showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Complete: ${meeting.title}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('What was discussed? *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(controller: notes, maxLines: 4, decoration: mentoringInput('Summary of the meeting')),
              const SizedBox(height: 16),
              const Text('Agreed actions', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(controller: actions, maxLines: 3, decoration: mentoringInput('Follow-ups for the student (optional)')),
              const SizedBox(height: 16),
              const Text('How did the session go? *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const Text('Your rating of the student\'s engagement counts towards their mentoring score.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              StarRating(
                value: rating,
                hints: const ['Very poor', 'Poor', 'Okay', 'Good', 'Excellent'],
                onChanged: busy ? null : (v) => setState(() => rating = v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
          ElevatedButton(
            onPressed: busy
                ? null
                : () async {
                    if (warnFirst(dialogContext, [
                      Check.text(notes.text, 'What was discussed', max: 4000),
                      rating == 0 ? 'Rate the session from 1 to 5 stars.' : null,
                    ])) {
                      return;
                    }
                    await runDialogAction(
                      dialogContext,
                      setBusy: (v) => setState(() => busy = v),
                      success: 'Meeting recorded.',
                      action: () => MentoringService().completeMeeting(meeting.id, notes: notes.text, agreedActions: actions.text, rating: rating),
                    );
                  },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.textPrimary, elevation: 0),
            child: Text(busy ? 'Saving…' : 'Save Notes'),
          ),
        ],
      ),
    ),
  );
}

/// A titled section with an empty message when [children] is empty.
class MentoringSection extends StatelessWidget {
  final String title;
  final String emptyMessage;
  final List<Widget> children;

  const MentoringSection({super.key, required this.title, required this.emptyMessage, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        if (children.isEmpty)
          _Card(child: Text(emptyMessage, style: const TextStyle(color: AppColors.textSecondary)))
        else
          for (final c in children) ...[c, const SizedBox(height: 12)],
        const SizedBox(height: 24),
      ],
    );
  }
}

/// Header with title, description and an optional action button.
class MentoringHeader extends StatelessWidget {
  final String title;
  final String description;
  final Widget? action;

  const MentoringHeader({super.key, required this.title, required this.description, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(description, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
          ?action,
        ],
      ),
    );
  }
}

/// The accent "primary" button used in page headers.
Widget headerButton(String label, IconData icon, VoidCallback onPressed) {
  return ElevatedButton.icon(
    onPressed: onPressed,
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.accent,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: Icon(icon, size: 18),
    label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}

/// Loads [stream] and builds with its data, showing loading and error states.
/// Two live lists a page needs, opened at the same time (nesting two
/// [LiveList]s would only ask for the second after the first arrived).
class LivePair<A, B> extends StatelessWidget {
  final Stream<List<A>> first;
  final Stream<List<B>> second;
  final Widget Function(BuildContext context, List<A> a, List<B> b) builder;
  final Widget skeleton;

  const LivePair({super.key, required this.first, required this.second, required this.builder, this.skeleton = const SkeletonPage()});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<A>>(
        stream: first,
        builder: (context, a) => StreamBuilder<List<B>>(
          stream: second,
          builder: (context, b) {
            final error = a.error ?? b.error;
            if (error != null) return Text('Could not load: ${errorText(error)}', style: const TextStyle(color: Colors.red));
            if (!a.hasData || !b.hasData) return skeleton;
            return builder(context, a.data!, b.data!);
          },
        ),
      );
}

class LiveList<T> extends StatelessWidget {
  final Stream<List<T>> stream;
  final Widget Function(BuildContext context, List<T> items) builder;

  /// Shown until the first data arrives.
  final Widget skeleton;

  const LiveList({super.key, required this.stream, required this.builder, this.skeleton = const SkeletonList()});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<T>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Could not load: ${errorText(snapshot.error!)}', style: const TextStyle(color: Colors.red));
        }
        if (!snapshot.hasData) {
          return skeleton;
        }
        return builder(context, snapshot.data!);
      },
    );
  }
}
