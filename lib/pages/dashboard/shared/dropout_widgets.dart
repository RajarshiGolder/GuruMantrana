// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/dropout_request.dart';
import '../../../core/services/dropout_service.dart';
import 'filterable_list.dart';
import 'mentoring_widgets.dart';
import 'student_profile_dialog.dart';

/// The mentor asks the Department Head to drop a mentee in the serious zone.
Future<void> showDropRequestDialog(BuildContext context, {required String studentDocId, required String studentName, String kind = DropoutKind.risk}) {
  return showTextPrompt(
    context,
    title: kind == DropoutKind.inactive ? 'Ask to drop $studentName (inactive)' : 'Ask to drop $studentName',
    hint: 'Why can you no longer mentor this student? The Department Head reads this.',
    submitLabel: 'Send to Department Head',
    successMessage: 'Request sent. You stay the mentor until the Department Head approves it.',
    onSubmit: (text) => DropoutService().request(studentDocId, text, kind: kind),
  );
}

/// Drop requests of the department (Department Head approves or declines;
/// coordinators and the Proctor follow them up).
class DropoutRequestsPage extends StatefulWidget {
  const DropoutRequestsPage({super.key});

  @override
  State<DropoutRequestsPage> createState() => _DropoutRequestsPageState();
}

class _DropoutRequestsPageState extends State<DropoutRequestsPage> {
  final _stream = DropoutService().streamForReview();

  @override
  Widget build(BuildContext context) {
    final canDecide = DropoutService().canDecide;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Mentee Drop Requests',
            description: canDecide
                ? 'Mentors ask to stop mentoring students who are in the serious risk zone or inactive for 2+ months. Approving an inactive student sends them to the Proctor\'s archive; otherwise, approving leaves the student without a mentor until the department assigns a new one.'
                : 'Mentors\' requests to stop mentoring students in the serious risk zone. The Department Head decides; approved students need a new mentor.',
          ),
          LiveList<DropoutRequest>(
            stream: _stream,
            builder: (context, all) => FilterableList<DropoutRequest>(
              items: all,
              searchHint: 'Search student, ID, mentor or reason',
              searchText: (r) => '${r.studentName} ${r.studentId} ${r.mentorName} ${r.reason}',
              filters: [
                ListFilter('Status', (r) => r.status),
                ListFilter('Reason type', (r) => DropoutKind.label(r.kind)),
                ListFilter('Mentor', (r) => r.mentorName),
                ListFilter('Decided by', (r) => r.decidedByName ?? 'Not decided'),
              ],
              sorts: [
                ListSort('Newest first', (r) => r.createdAt, descending: true),
                ListSort('Student', (r) => r.studentName),
                ListSort('Student ID', (r) => r.studentId),
                ListSort('Mentor', (r) => r.mentorName),
                ListSort('Decision date', (r) => r.decidedAt, descending: true),
              ],
              builder: (context, shown) {
              final pending = shown.where((r) => r.isPending).toList();
              final decided = shown.where((r) => !r.isPending).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MentoringSection(
                    title: 'Waiting for a decision (${pending.length})',
                    emptyMessage: 'No drop requests are waiting.',
                    children: [for (final r in pending) _RequestCard(request: r, canDecide: canDecide)],
                  ),
                  MentoringSection(
                    title: 'Decided',
                    emptyMessage: 'No requests have been decided yet.',
                    children: [for (final r in decided) _RequestCard(request: r, canDecide: false)],
                  ),
                ],
              );
            },
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final DropoutRequest request;
  final bool canDecide;
  const _RequestCard({required this.request, required this.canDecide});

  Future<void> _approve(BuildContext context) => showTextPrompt(
        context,
        title: 'Approve: drop ${request.studentName}',
        hint: request.isInactive ? 'Note (optional). The student moves to the Proctor\'s inactive archive.' : 'Note for the mentor (optional)',
        submitLabel: 'Approve',
        required: false,
        successMessage: request.isInactive
            ? '${request.studentName} moved to the inactive archive. The Proctor has been told.'
            : '${request.studentName} no longer has a mentor. The coordinators have been asked to assign one.',
        onSubmit: (text) => DropoutService().decide(request.id, approve: true, note: text),
      );

  Future<void> _decline(BuildContext context) => showTextPrompt(
        context,
        title: 'Decline: keep ${request.mentorName} as mentor',
        hint: 'Why should the mentor continue? *',
        submitLabel: 'Decline',
        successMessage: 'Request declined. The mentor has been told.',
        onSubmit: (text) => DropoutService().decide(request.id, approve: false, note: text),
      );

  @override
  Widget build(BuildContext context) {
    final r = request;
    final when = r.createdAt == null ? '' : ' • ${formatDateTime(r.createdAt!)}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.studentName} (${r.studentId})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text('Mentor: ${r.mentorName}$when', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              StatusChip(r.status),
            ],
          ),
          if (r.zoneSummary.isNotEmpty) _box(r.isInactive ? 'Inactive student' : 'Serious risk zone when asked', r.zoneSummary),
          _box('Mentor\'s reason', r.reason),
          if (!r.isPending)
            _box(
              '${r.status} by ${r.decidedByName ?? 'Department Head'}${r.decidedAt == null ? '' : ' on ${formatDate(r.decidedAt!)}'}',
              (r.decisionNote ?? '').isEmpty ? 'No note.' : r.decisionNote!,
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              cardAction('Student profile', () => showStudentProfile(context, r.studentDocId)),
              if (canDecide && r.isPending) ...[
                cardAction('Decline', () => _decline(context), danger: true),
                cardAction('Approve drop', () => _approve(context), primary: true),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _box(String label, String text) => Container(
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
