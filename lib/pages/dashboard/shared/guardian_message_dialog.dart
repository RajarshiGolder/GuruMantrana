// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/notice.dart';
import '../../../core/forms/input_checks.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/guardian_message.dart';
import '../../../core/models/mentoring_score.dart';
import '../../../core/services/guardian_message_service.dart';
import '../../../core/session/app_session.dart';
import 'mentoring_widgets.dart';

/// The mentor writes one message to the guardians of several mentees.
/// [mentees] maps student doc id -> record; [preselect] are ticked first
/// (by default every mentee in a risk zone or with a score below 85).
Future<void> showGuardianMessageDialog(BuildContext context, Map<String, Map<String, dynamic>> mentees, {Set<String>? preselect}) =>
    showDialog(context: context, builder: (_) => _GuardianMessageDialog(mentees: mentees, preselect: preselect));

bool _atRisk(Map<String, dynamic> d) => AttentionLevel.isAtRisk(effectiveAttentionLevel(d));
bool _lowScore(Map<String, dynamic> d) => MentoringScore.of(d) < 85;

class _GuardianMessageDialog extends StatefulWidget {
  final Map<String, Map<String, dynamic>> mentees;
  final Set<String>? preselect;
  const _GuardianMessageDialog({required this.mentees, this.preselect});

  @override
  State<_GuardianMessageDialog> createState() => _GuardianMessageDialogState();
}

class _GuardianMessageDialogState extends State<_GuardianMessageDialog> {
  late final Set<String> _selected = widget.preselect ??
      {for (final e in widget.mentees.entries) if (_atRisk(e.value) || _lowScore(e.value)) e.key};
  bool _father = true;
  bool _mother = true;
  String _channel = GuardianChannel.email;
  final _subject = TextEditingController(text: 'About your child\'s academic performance');
  final _body = TextEditingController();
  bool _busy = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _body.text = GuardianContacts.template(mentorName: AppSession().fullName, university: 'the university');
    final uni = AppSession().universityId;
    if (uni != null) {
      FirebaseFirestore.instance.collection('universities').doc(uni).get().then((doc) {
        final name = doc.data()?['name'] as String?;
        if (name != null && mounted && !_saved) {
          setState(() => _body.text = _body.text.replaceFirst('the university', name));
        }
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Map<String, Map<String, dynamic>> get _chosen => {for (final id in _selected) id: widget.mentees[id]!};
  List<GuardianContact> get _contacts => GuardianContacts.collect(_chosen, channel: _channel, father: _father, mother: _mother);
  bool get _email => _channel == GuardianChannel.email;

  void _pick(bool Function(Map<String, dynamic>) test) =>
      setState(() => _selected
        ..clear()
        ..addAll([for (final e in widget.mentees.entries) if (test(e.value)) e.key]));

  Future<void> _open(Uri uri) async {
    if (!await launchUrl(uri)) {
      if (mounted) showResult(context, 'Could not open your ${_email ? 'email' : 'SMS'} app. Use the copy buttons instead.', error: true);
    }
  }

  List<Uri> get _links {
    final addresses = _contacts.map((c) => c.address).toList();
    return _email
        ? GuardianContacts.mailtoLinks(addresses, subject: _subject.text.trim(), body: _body.text.trim())
        : [GuardianContacts.smsLink(addresses, body: _body.text.trim())];
  }

  Future<void> _send() async {
    if (warnFirst(context, [
      _contacts.isEmpty ? 'No guardian to send to. Choose other students or another way.' : null,
      if (_email) Check.text(_subject.text, 'Subject', max: 150),
      Check.text(_body.text, 'Message', max: 4000),
    ])) {
      return;
    }
    setState(() => _busy = true);
    try {
      await GuardianMessageService().record(
        students: _chosen,
        contacts: _contacts,
        channel: _channel,
        subject: _email ? _subject.text : '',
        body: _body.text,
      );
      setState(() => _saved = true);
      final links = _links;
      if (links.length == 1) await _open(links.first);
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _copy(String text, String what) {
    Clipboard.setData(ClipboardData(text: text));
    showResult(context, '$what copied.');
  }

  @override
  Widget build(BuildContext context) {
    final contacts = _contacts;
    final missing = GuardianContacts.missing(_chosen, channel: _channel, father: _father, mother: _mother);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(_saved ? 'Message saved: now send it' : 'Message guardians',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(width: 620, child: SingleChildScrollView(child: _saved ? _sendStep(contacts) : _writeStep(contacts, missing))),
      actions: _saved
          ? [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))]
          : [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
              ElevatedButton.icon(
                onPressed: _busy ? null : _send,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.textPrimary, elevation: 0),
                icon: Icon(_email ? Icons.email_outlined : Icons.sms_outlined, size: 18),
                label: Text(_email ? 'Save & open email app' : 'Save & open SMS app'),
              ),
            ],
    );
  }

  Widget _writeStep(List<GuardianContact> contacts, List<String> missing) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Students (${_selected.length} of ${widget.mentees.length})', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            ActionChip(label: const Text('At risk or score < 85'), onPressed: () => _pick((d) => _atRisk(d) || _lowScore(d))),
            ActionChip(label: const Text('Serious zone'), onPressed: () => _pick((d) => effectiveAttentionLevel(d) == AttentionLevel.serious)),
            ActionChip(label: const Text('Any risk zone'), onPressed: () => _pick(_atRisk)),
            ActionChip(label: const Text('Score < 85'), onPressed: () => _pick(_lowScore)),
            ActionChip(label: const Text('All'), onPressed: () => _pick((_) => true)),
            ActionChip(label: const Text('None'), onPressed: () => _pick((_) => false)),
          ]),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(10)),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final e in (widget.mentees.entries.toList()
                  ..sort((a, b) => '${a.value['fullName']}'.compareTo('${b.value['fullName']}'))))
                  CheckboxListTile(
                    dense: true,
                    value: _selected.contains(e.key),
                    onChanged: (v) => setState(() => v == true ? _selected.add(e.key) : _selected.remove(e.key)),
                    title: Text('${e.value['fullName']} (${e.value['studentId'] ?? ''})', style: const TextStyle(fontSize: 13)),
                    subtitle: Text(
                      '${AttentionLevel.label(effectiveAttentionLevel(e.value))} • Score ${MentoringScore.format(MentoringScore.of(e.value))}',
                      style: TextStyle(fontSize: 11, color: AttentionLevel.color(effectiveAttentionLevel(e.value))),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('Send to:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            FilterChip(label: const Text('Father'), selected: _father, onSelected: (v) => setState(() => _father = v)),
            FilterChip(label: const Text('Mother'), selected: _mother, onSelected: (v) => setState(() => _mother = v)),
            const SizedBox(width: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: GuardianChannel.email, label: Text('Email'), icon: Icon(Icons.email_outlined, size: 16)),
                ButtonSegment(value: GuardianChannel.sms, label: Text('SMS'), icon: Icon(Icons.sms_outlined, size: 16)),
              ],
              selected: {_channel},
              onSelectionChanged: (s) => setState(() => _channel = s.first),
            ),
          ]),
          const SizedBox(height: 8),
          // Who gets it, shown before the message so it is never hidden.
          Text(
            '${contacts.length} guardian${contacts.length == 1 ? '' : 's'} will get this by ${GuardianChannel.label(_channel)}. '
            '${_email ? 'They are put in BCC, so they do not see each other\'s addresses.' : 'SMS opens on a phone; on a computer, copy the numbers instead.'}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (missing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('No guardian ${_email ? 'email' : 'phone number'} on record for: ${missing.join(', ')}.',
                  style: const TextStyle(fontSize: 12, color: Colors.orange)),
            ),
          const SizedBox(height: 14),
          if (_email) ...[
            TextField(controller: _subject, decoration: mentoringInput('Subject')),
            const SizedBox(height: 10),
          ],
          TextField(controller: _body, minLines: 4, maxLines: 6, onChanged: (_) => setState(() {}), decoration: mentoringInput('Message')),
        ],
      );

  Widget _sendStep(List<GuardianContact> contacts) {
    final links = _links;
    final addresses = contacts.map((c) => c.address).join(_email ? ', ' : ', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'The message is saved in each student\'s record and on their guardian page. '
          'Finish sending it from your ${_email ? 'email' : 'SMS'} app${links.length > 1 ? ' (in ${links.length} parts, so no email gets too long)' : ''}.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < links.length; i++)
            cardAction(links.length == 1 ? 'Open ${_email ? 'email' : 'SMS'} app again' : 'Open part ${i + 1} of ${links.length}', () => _open(links[i]),
                primary: true),
          cardAction('Copy ${_email ? 'email addresses' : 'phone numbers'}', () => _copy(addresses, _email ? 'Email addresses' : 'Phone numbers')),
          cardAction('Copy message', () => _copy(_email ? '${_subject.text.trim()}\n\n${_body.text.trim()}' : _body.text.trim(), 'Message')),
        ]),
      ],
    );
  }
}

/// The guardian messages of one student, newest first (student profile).
class GuardianMessageHistory extends StatelessWidget {
  final String studentDocId;
  const GuardianMessageHistory({super.key, required this.studentDocId});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<GuardianMessage>>(
        stream: GuardianMessageService().streamForStudent(studentDocId),
        builder: (context, snap) {
          if (snap.hasError) return Text('Could not load: ${errorText(snap.error!)}', style: const TextStyle(color: Colors.red));
          final list = snap.data;
          if (list == null) return const SkeletonLines();
          if (list.isEmpty) {
            return const Text('No messages have been sent to the guardians.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final m in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${GuardianChannel.label(m.channel)}${m.subject.isEmpty ? '' : ': ${m.subject}'}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      Text('${m.mentorName}${m.sentAt == null ? '' : ' • ${formatDateTime(m.sentAt!)}'} • to ${m.recipients.join(', ')}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      const SizedBox(height: 2),
                      Text(m.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
            ],
          );
        },
      );
}
