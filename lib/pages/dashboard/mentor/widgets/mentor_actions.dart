// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../shared/mentoring_widgets.dart';
import 'schedule_meeting_dialog.dart';

/// Buttons a mentor gets on a pending counselling request.
List<Widget> requestActions(BuildContext context, CounsellingRequest r) {
  if (!r.isPending) return const [];
  return [
    cardAction('Schedule Meeting', () => showDialog(context: context, builder: (_) => ScheduleMeetingDialog(request: r)), primary: true),
    cardAction(
      'Decline',
      () => showTextPrompt(
        context,
        title: 'Decline request',
        hint: 'Reply to the student, e.g. why, or what to do instead',
        submitLabel: 'Decline',
        successMessage: 'Request declined.',
        onSubmit: (text) => MentoringService().declineRequest(r.id, text),
      ),
      danger: true,
    ),
  ];
}

/// Buttons a mentor gets on a scheduled meeting.
List<Widget> meetingActions(BuildContext context, MentoringMeeting m) {
  if (!m.isUpcoming) return const [];
  return [
    cardAction('Record Outcome', () => showCompleteMeetingDialog(context, m), primary: true),
    cardAction(
      'Cancel Meeting',
      () => showTextPrompt(
        context,
        title: 'Cancel meeting',
        hint: 'Reason (optional)',
        submitLabel: 'Cancel Meeting',
        successMessage: 'Meeting cancelled.',
        required: false,
        onSubmit: (text) => MentoringService().cancelMeeting(m.id, text),
      ),
      danger: true,
    ),
  ];
}
