// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/forms/input_checks.dart';
import '../../../core/models/profile_fields.dart';
import '../../../core/services/profile_service.dart';
import '../../../core/widgets/notice.dart';
import 'mentoring_widgets.dart';
import 'phone_field.dart';

/// Lets the signed-in user edit their own contact details and addresses.
Future<void> showEditProfileDialog(BuildContext context, Map<String, dynamic> record, {required bool student}) => showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EditProfileDialog(record: record, student: student),
    );

class _EditProfileDialog extends StatefulWidget {
  final Map<String, dynamic> record;
  final bool student;
  const _EditProfileDialog({required this.record, required this.student});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _form = GlobalKey<FormState>();
  late final List<ProfileField> _fields = widget.student ? ProfileFields.student : ProfileFields.staff;
  final _text = <String, TextEditingController>{};
  final _other = <String, Object?>{};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final f in _fields) {
      final v = widget.record[f.key];
      switch (f.kind) {
        case ProfileKind.date:
          _other[f.key] = v is Timestamp ? v.toDate() : DateTime.tryParse('${v ?? ''}');
        case ProfileKind.choice:
          _other[f.key] = f.options.contains(v) ? v : null;
        case ProfileKind.phone:
          _text[f.key] = TextEditingController(text: BdPhone.local(v));
        default:
          _text[f.key] = TextEditingController(text: '${v ?? ''}');
      }
    }
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) {
      showWarning(context, formIncomplete);
      return;
    }
    final values = <String, dynamic>{};
    for (final f in _fields) {
      if (!f.canEdit(widget.record)) continue;
      if (f.kind == ProfileKind.phone) {
        // An older number that was not touched is left as it is saved.
        if (BdPhone.local(widget.record[f.key]) != _text[f.key]!.text.trim()) values[f.key] = BdPhone.save(_text[f.key]!.text);
      } else if (_text.containsKey(f.key)) {
        final v = _text[f.key]!.text.trim();
        if (v != '${widget.record[f.key] ?? ''}'.trim()) values[f.key] = v;
      } else if (_other[f.key] != null && !f.isFilled(widget.record)) {
        values[f.key] = _other[f.key];
      }
    }
    await runDialogAction(
      context,
      setBusy: (v) => setState(() => _busy = v),
      success: 'Your profile was updated.',
      action: () => ProfileService().save(widget.record, values, student: widget.student),
    );
  }

  Widget _input(ProfileField f) {
    final enabled = !_busy && f.canEdit(widget.record);
    final box = mentoringInput(f.label).copyWith(errorMaxLines: 1);
    switch (f.kind) {
      case ProfileKind.phone:
        return PhoneField(controller: _text[f.key]!, decoration: box, label: f.label, enabled: enabled);
      case ProfileKind.choice:
        return DropdownButtonFormField<String>(
          initialValue: _other[f.key] as String?,
          decoration: box,
          items: [for (final o in f.options) DropdownMenuItem(value: o, child: Text(o))],
          onChanged: enabled ? (v) => setState(() => _other[f.key] = v) : null,
        );
      case ProfileKind.date:
        final d = _other[f.key] as DateTime?;
        return InkWell(
          onTap: !enabled
              ? null
              : () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: d ?? DateTime(widget.student ? 2004 : 1990),
                    firstDate: DateTime(1940),
                    lastDate: DateTime.now().subtract(const Duration(days: 365 * 10)),
                  );
                  if (picked != null && mounted) setState(() => _other[f.key] = picked);
                },
          child: InputDecorator(
            decoration: box.copyWith(suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18)),
            child: Text(d == null ? 'Select date' : '${d.day}/${d.month}/${d.year}',
                style: TextStyle(color: d == null ? AppColors.textSecondary : AppColors.textPrimary)),
          ),
        );
      case ProfileKind.address:
      case ProfileKind.email:
      case ProfileKind.name:
        return TextFormField(
          controller: _text[f.key],
          enabled: enabled,
          maxLines: f.kind == ProfileKind.address ? 2 : 1,
          keyboardType: f.kind == ProfileKind.email ? TextInputType.emailAddress : null,
          inputFormatters: f.kind == ProfileKind.name ? Typing.name : null,
          decoration: box,
          validator: (v) => switch (f.kind) {
            ProfileKind.email => Check.email(v, required: false),
            ProfileKind.name => Check.name(v, required: false),
            _ => Check.text(v, f.label, required: false),
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit my details', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: SizedBox(
          width: 480,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final f in _fields) ...[
                    Text(f.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _input(f),
                    if (f.once)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          f.canEdit(widget.record) ? 'Check it carefully: only your university can change it later.' : 'Only your university can change this.',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Save')),
        ],
      );
}

/// "Complete your profile" message above the dashboard, until it is 100%.
class ProfileCompletionCard extends StatelessWidget {
  final Map<String, dynamic> record;
  final bool student;
  const ProfileCompletionCard({super.key, required this.record, required this.student});

  @override
  Widget build(BuildContext context) {
    final fields = student ? ProfileFields.student : ProfileFields.staff;
    final missing = ProfileFields.missing(record, fields);
    if (record.isEmpty || missing.isEmpty) return const SizedBox.shrink();
    final percent = ProfileFields.percent(record, fields);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: Stack(alignment: Alignment.center, children: [
              CircularProgressIndicator(value: percent / 100, strokeWidth: 4, backgroundColor: AppColors.border, color: Colors.green.shade700),
              Text('$percent%', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Complete your profile to 100%', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                Text('Missing: ${missing.join(', ')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => showEditProfileDialog(context, record, student: student),
            child: const Text('Complete', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}

/// A staff or admin home page with the profile message above it.
class WithProfileCompletion extends StatelessWidget {
  final Widget child;
  const WithProfileCompletion({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          StreamBuilder<Map<String, dynamic>?>(
            stream: ProfileService().streamMine(),
            builder: (context, snap) => ProfileCompletionCard(record: snap.data ?? const {}, student: false),
          ),
          Expanded(child: child),
        ],
      );
}
