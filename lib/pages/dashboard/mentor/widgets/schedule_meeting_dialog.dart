// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/notice.dart';
import '../../../../core/forms/input_checks.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/mentoring_widgets.dart';

/// A mentor schedules a meeting with one of their mentees. When opened from
/// a counselling [request], the student is fixed and the request is accepted.
class ScheduleMeetingDialog extends StatefulWidget {
  final CounsellingRequest? request;

  const ScheduleMeetingDialog({super.key, this.request});

  @override
  State<ScheduleMeetingDialog> createState() => _ScheduleMeetingDialogState();
}

class _ScheduleMeetingDialogState extends State<ScheduleMeetingDialog> {
  static const _modes = ['Face-to-Face', 'Online', 'Phone'];
  static const _durations = [15, 30, 45, 60, 90];

  final _title = TextEditingController();
  final _location = TextEditingController();
  final _agenda = TextEditingController();
  final _menteesStream = UniversityAdminService().streamMyMentees();
  String? _studentDocId;
  DateTime? _date;
  TimeOfDay? _time;
  String _mode = _modes.first;
  int _duration = 30;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final r = widget.request;
    if (r != null) {
      _studentDocId = r.studentDocId;
      _title.text = 'Counselling: ${r.subject}';
      _agenda.text = r.message;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _agenda.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time ?? const TimeOfDay(hour: 10, minute: 0));
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    if (warnFirst(context, [
      _studentDocId == null ? 'Mentee is required.' : null,
      Check.text(_title.text, 'Title', max: 120),
      _date == null ? 'Date is required.' : null,
      _time == null ? 'Time is required.' : null,
      if (_mode == 'Online') Check.link(_location.text, label: 'Meeting link'),
    ])) {
      return;
    }
    final when = DateTime(_date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
    if (when.isBefore(DateTime.now())) {
      showResult(context, 'The meeting time is in the past.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await MentoringService().scheduleMeeting(
        studentDocId: _studentDocId!,
        title: _title.text,
        dateTime: when,
        durationMinutes: _duration,
        mode: _mode,
        location: _location.text,
        agenda: _agenda.text,
        counsellingRequestId: widget.request?.id,
      );
      if (mounted) {
        Navigator.pop(context, true);
        showResult(context, 'Meeting scheduled for ${formatDateTime(when)}.');
      }
    } catch (e) {
      if (mounted) {
        showResult(context, errorText(e), error: true);
        setState(() => _busy = false);
      }
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 16),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Schedule Meeting', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Mentee *'),
              if (widget.request != null)
                Text('${widget.request!.studentName} (${widget.request!.studentId})', style: const TextStyle(fontWeight: FontWeight.w600))
              else
                StreamBuilder<QuerySnapshot>(
                  stream: _menteesStream,
                  builder: (context, snapshot) {
                    final docs = snapshot.data?.docs ?? [];
                    final empty = snapshot.hasData && docs.isEmpty;
                    return DropdownButtonFormField<String>(
                      // ignore: deprecated_member_use
                      value: docs.any((d) => d.id == _studentDocId) ? _studentDocId : null,
                      isExpanded: true,
                      decoration: mentoringInput(!snapshot.hasData
                          ? 'Loading mentees...'
                          : empty
                              ? 'You have no mentees assigned yet'
                              : 'Select a mentee'),
                      items: docs.map((d) {
                        final data = d.data() as Map<String, dynamic>;
                        return DropdownMenuItem(
                          value: d.id,
                          child: Text('${data['fullName']} (${data['studentId'] ?? '-'})', overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: empty ? null : (v) => setState(() => _studentDocId = v),
                    );
                  },
                ),
              _label('Title *'),
              TextField(controller: _title, decoration: mentoringInput('e.g. Mid-semester progress review')),
              _label('Date & time *'),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: Text(_date == null ? 'Pick date' : formatDate(_date!)),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.textPrimary, padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.schedule, size: 16),
                      label: Text(_time == null ? 'Pick time' : _time!.format(context)),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.textPrimary, padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Mode'),
                        DropdownButtonFormField<String>(
                          // ignore: deprecated_member_use
                          value: _mode,
                          isExpanded: true,
                          decoration: mentoringInput('Mode'),
                          items: _modes.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                          onChanged: (v) => setState(() => _mode = v ?? _mode),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Duration'),
                        DropdownButtonFormField<int>(
                          // ignore: deprecated_member_use
                          value: _duration,
                          isExpanded: true,
                          decoration: mentoringInput('Duration'),
                          items: _durations.map((d) => DropdownMenuItem(value: d, child: Text('$d minutes'))).toList(),
                          onChanged: (v) => setState(() => _duration = v ?? _duration),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              _label(_mode == 'Online' ? 'Meeting link' : 'Location'),
              TextField(controller: _location, decoration: mentoringInput(_mode == 'Online' ? 'https://...' : 'e.g. Room 402, Faculty Building')),
              _label('Agenda'),
              TextField(controller: _agenda, maxLines: 3, decoration: mentoringInput('What will you discuss? (optional)')),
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
              : const Text('Schedule'),
        ),
      ],
    );
  }
}
