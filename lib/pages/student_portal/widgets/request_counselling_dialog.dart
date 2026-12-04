// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/notice.dart';
import '../../../core/forms/input_checks.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/mentoring_service.dart';
import '../../../core/session/app_session.dart';
import '../../dashboard/shared/mentoring_widgets.dart';

/// Sends a counselling request to a student's mentor. Students use it for
/// themselves (no arguments); coordinators pass the student.
class RequestCounsellingDialog extends StatefulWidget {
  final String? studentDocId;
  final String? studentName;

  const RequestCounsellingDialog({super.key, this.studentDocId, this.studentName});

  @override
  State<RequestCounsellingDialog> createState() => _RequestCounsellingDialogState();
}

class _RequestCounsellingDialogState extends State<RequestCounsellingDialog> {
  static const _categories = ['Academic Performance', 'Attendance', 'Career Guidance', 'Personal Wellbeing', 'Course Selection', 'Other'];

  final _subject = TextEditingController();
  final _message = TextEditingController();
  String _category = _categories.first;
  bool _busy = false;

  String? get _studentDocId => widget.studentDocId ?? AppSession().studentDocId;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final id = _studentDocId;
    if (id == null) {
      showResult(context, 'Demo accounts cannot send requests. Sign in with a real student account.', error: true);
      return;
    }
    if (warnFirst(context, [Check.text(_subject.text, 'Subject', max: 120), Check.text(_message.text, 'Message', max: 2000)])) return;
    setState(() => _busy = true);
    try {
      final toMentor = await MentoringService().requestCounselling(
        studentDocId: id,
        subject: _subject.text,
        category: _category,
        message: _message.text,
      );
      if (mounted) {
        Navigator.pop(context, true);
        showResult(context, toMentor
            ? 'Counselling request sent to the mentor.'
            : 'No mentor is assigned yet, so the request was sent to the department coordinator. It moves to the mentor once one is assigned.');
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
    final forSomeoneElse = widget.studentName != null;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        forSomeoneElse ? 'Request Counselling for ${widget.studentName}' : 'Request Counselling',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                forSomeoneElse
                    ? 'The request goes to the student\'s assigned mentor.'
                    : 'Your request goes to your assigned mentor, who can reply or schedule a meeting.',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              const Text('Category *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: _category,
                isExpanded: true,
                decoration: mentoringInput('Category'),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 14)))).toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 16),
              const Text('Subject *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(controller: _subject, decoration: mentoringInput('e.g. Struggling with Data Structures')),
              const SizedBox(height: 16),
              const Text('Message *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(controller: _message, maxLines: 4, decoration: mentoringInput('Describe what you need help with')),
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
              : const Text('Send Request'),
        ),
      ],
    );
  }
}
