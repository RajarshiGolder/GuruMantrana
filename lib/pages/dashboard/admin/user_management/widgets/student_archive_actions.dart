// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/services/university_admin_service.dart';
import '../../../shared/mentoring_widgets.dart';

/// Asks for confirmation (and an optional reason), then archives the student.
Future<void> confirmArchiveStudent(BuildContext context, String docId, Map<String, dynamic> data) async {
  final reason = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Archive ${data['fullName'] ?? 'student'}?'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The student is hidden from all lists and can no longer sign in. '
              'Their marks, meetings and history are kept, and you can restore them '
              'from Archived Students.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(controller: reason, decoration: mentoringInput('Reason (optional)')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Archive'),
        ),
      ],
    ),
  );
  final text = reason.text;
  reason.dispose();
  if (ok != true || !context.mounted) return;
  try {
    await UniversityAdminService().archiveStudent(docId, reason: text);
    if (context.mounted) showResult(context, '${data['fullName'] ?? 'Student'} archived.');
  } catch (e) {
    if (context.mounted) showResult(context, errorText(e), error: true);
  }
}

/// Restores an archived student with their previous status and login.
Future<void> restoreStudent(BuildContext context, String docId, Map<String, dynamic> data) async {
  try {
    await UniversityAdminService().restoreStudent(docId);
    if (context.mounted) showResult(context, '${data['fullName'] ?? 'Student'} restored.');
  } catch (e) {
    if (context.mounted) showResult(context, errorText(e), error: true);
  }
}

/// A list of the archived students in the user's scope, each with Restore.
Future<void> showArchivedStudents(BuildContext context) => showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Archived Students'),
        content: SizedBox(
          width: 520,
          height: 420,
          child: StreamBuilder<QuerySnapshot>(
            stream: UniversityAdminService().streamStudents(archived: true),
            builder: (ctx, snap) {
              if (!snap.hasData) return const SkeletonList(cards: false);
              final docs = snap.data!.docs;
              if (docs.isEmpty) {
                return const Center(child: Text('No archived students.', style: TextStyle(color: AppColors.textSecondary)));
              }
              return ListView.separated(
                itemCount: docs.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final d = docs[i].data() as Map<String, dynamic>;
                  final reason = '${d['archiveReason'] ?? ''}'.trim();
                  return ListTile(
                    title: Text('${d['fullName'] ?? 'Unknown'}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('ID: ${d['studentId'] ?? '-'} • ${d['department'] ?? '-'}${reason.isEmpty ? '' : '\nReason: $reason'}'),
                    trailing: TextButton(
                      onPressed: () => restoreStudent(context, docs[i].id, d),
                      child: const Text('Restore'),
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
