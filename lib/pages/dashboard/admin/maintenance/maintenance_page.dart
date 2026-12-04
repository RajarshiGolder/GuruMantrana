// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/notice.dart';
import '../../../../core/forms/input_checks.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/maintenance_service.dart';
import '../../shared/filterable_list.dart';
import '../../shared/mentoring_widgets.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';

/// Maintenance requests: staff log problems, the University Admin (and the
/// General Administrator) tracks them from Open to Done.
class MaintenancePage extends StatefulWidget {
  const MaintenancePage({super.key});

  @override
  State<MaintenancePage> createState() => _MaintenancePageState();
}

class _MaintenancePageState extends State<MaintenancePage> {
  final _service = MaintenanceService();
  late final _stream = _service.stream();

  static int _priorityRank(String p) => MaintenanceService.priorities.indexOf(p);
  static int _statusRank(String s) => MaintenanceStatus.all.indexOf(s);

  ListPreset? _preset;
  void _show(Map<String, String> filters) => setState(() => _preset = ListPreset(filters));

  @override
  Widget build(BuildContext context) {
    final manage = _service.canManage;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Maintenance Requests',
            description: manage
                ? 'Problems reported by staff across the university. Update each request as it is worked on.'
                : 'Report a problem (equipment, network, rooms) and follow its progress.',
            action: _service.canCreate
                ? headerButton('New Request', Icons.add, () => showDialog(context: context, builder: (_) => const _NewRequestDialog()))
                : null,
          ),
          LiveList<MaintenanceRequest>(
            stream: _stream,
            builder: (context, requests) {
              int count(String s) => requests.where((r) => r.status == s).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) => GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1), crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                      children: [
                        SummaryStatCard(title: 'Total Requests', value: '${requests.length}', icon: Icons.build_circle_outlined, onTap: () => _show({})),
                        SummaryStatCard(title: 'Open', value: '${count(MaintenanceStatus.open)}', icon: Icons.pending_actions_outlined, onTap: () => _show({PresetKey.status: MaintenanceStatus.open})),
                        SummaryStatCard(title: 'In Progress', value: '${count(MaintenanceStatus.inProgress)}', icon: Icons.engineering_outlined, onTap: () => _show({PresetKey.status: MaintenanceStatus.inProgress})),
                        SummaryStatCard(title: 'Done', value: '${count(MaintenanceStatus.done)}', icon: Icons.check_circle_outline, onTap: () => _show({PresetKey.status: MaintenanceStatus.done})),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilterableList<MaintenanceRequest>(
                    preset: _preset,
                    items: requests,
                    searchHint: 'Search title, details, location, requester',
                    searchText: (r) => '${r.title} ${r.details} ${r.location} ${r.requestedByName} ${r.department}',
                    filters: [
                      ListFilter('Status', (r) => r.status, options: MaintenanceStatus.all),
                      ListFilter('Priority', (r) => r.priority, options: MaintenanceService.priorities),
                      ListFilter('Category', (r) => r.category),
                      if (manage) ListFilter('Department', (r) => r.department.isEmpty ? 'University-wide' : r.department),
                    ],
                    sorts: [
                      ListSort('Newest first', (r) => r.createdAt, descending: true),
                      ListSort('Priority (urgent first)', (r) => _priorityRank(r.priority), descending: true),
                      ListSort('Status (open first)', (r) => _statusRank(r.status)),
                      ListSort('Recently updated', (r) => r.updatedAt, descending: true),
                    ],
                    builder: (context, shown) => MentoringSection(
                      title: 'Requests (${shown.length})',
                      emptyMessage: manage
                          ? 'No maintenance requests have been logged.'
                          : 'You have not logged any requests. Use "New Request" to report a problem.',
                      children: [for (final r in shown) _RequestCard(request: r, manage: manage)],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

Color _statusColor(String s) => switch (s) {
      MaintenanceStatus.open => Colors.orange,
      MaintenanceStatus.inProgress => Colors.blue,
      _ => Colors.green,
    };

Color _priorityColor(String p) => switch (p) {
      'Urgent' => Colors.red,
      'High' => Colors.deepOrange,
      'Medium' => Colors.amber.shade800,
      _ => Colors.blueGrey,
    };

Widget _chip(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    );

class _RequestCard extends StatelessWidget {
  final MaintenanceRequest request;
  final bool manage;
  const _RequestCard({required this.request, required this.manage});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final meta = [
      if (r.category.isNotEmpty) r.category,
      if (r.location.isNotEmpty) r.location,
      if (manage) '${r.requestedByName}${r.requestedByRole.isEmpty ? '' : ' (${r.requestedByRole})'}',
      if (manage && r.department.isNotEmpty) r.department,
      if (r.createdAt != null) 'Logged ${formatDateTime(r.createdAt!)}',
    ].join('  •  ');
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
              Expanded(child: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
              _chip(r.priority, _priorityColor(r.priority)),
              const SizedBox(width: 8),
              _chip(r.status, _statusColor(r.status)),
            ],
          ),
          const SizedBox(height: 6),
          Text(meta, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          Text(r.details, style: const TextStyle(fontSize: 13, height: 1.4)),
          if (r.statusNote.isNotEmpty || r.updatedByName.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
              child: Text(
                [
                  if (r.statusNote.isNotEmpty) r.statusNote,
                  if (r.updatedByName.isNotEmpty) '— ${r.updatedByName}${r.updatedAt == null ? '' : ', ${formatDateTime(r.updatedAt!)}'}',
                ].join('\n'),
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ),
          ],
          if (manage) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                cardAction('Update Status', () => showDialog(context: context, builder: (_) => _StatusDialog(request: r)), primary: true),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _NewRequestDialog extends StatefulWidget {
  const _NewRequestDialog();

  @override
  State<_NewRequestDialog> createState() => _NewRequestDialogState();
}

class _NewRequestDialogState extends State<_NewRequestDialog> {
  final _title = TextEditingController();
  final _details = TextEditingController();
  final _location = TextEditingController();
  String _category = MaintenanceService.categories.first;
  String _priority = 'Medium';
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (warnFirst(context, [Check.text(_title.text, 'Title', max: 120), Check.text(_details.text, 'Details', max: 2000)])) return;
    setState(() => _busy = true);
    try {
      await MaintenanceService().create(
        title: _title.text,
        details: _details.text,
        category: _category,
        priority: _priority,
        location: _location.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      showResult(context, 'Request logged. You will be notified when its status changes.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showResult(context, errorText(e), error: true);
    }
  }

  Widget _dropdown(String label, String value, List<String> options, ValueChanged<String> onChanged) => DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: mentoringInput(label),
        items: [for (final o in options) DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis))],
        onChanged: _busy ? null : (v) => onChanged(v ?? value),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('New Maintenance Request'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _title, decoration: mentoringInput('Short title, e.g. "Projector not working"')),
              const SizedBox(height: 12),
              TextField(controller: _details, maxLines: 4, decoration: mentoringInput('What is wrong? Include anything that helps fix it.')),
              const SizedBox(height: 12),
              TextField(controller: _location, decoration: mentoringInput('Location (room, lab, building) - optional')),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _dropdown('Category', _category, MaintenanceService.categories, (v) => setState(() => _category = v))),
                  const SizedBox(width: 12),
                  Expanded(child: _dropdown('Priority', _priority, MaintenanceService.priorities, (v) => setState(() => _priority = v))),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _busy ? null : _submit,
          child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Log Request'),
        ),
      ],
    );
  }
}

class _StatusDialog extends StatefulWidget {
  final MaintenanceRequest request;
  const _StatusDialog({required this.request});

  @override
  State<_StatusDialog> createState() => _StatusDialogState();
}

class _StatusDialogState extends State<_StatusDialog> {
  late String _status = widget.request.status;
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await MaintenanceService().updateStatus(widget.request, _status, note: _note.text);
      if (!mounted) return;
      Navigator.pop(context);
      showResult(context, 'Status updated. ${widget.request.requestedByName} has been notified.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showResult(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Update: ${widget.request.title}'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final s in MaintenanceStatus.all)
                  ChoiceChip(
                    label: Text(s),
                    selected: _status == s,
                    onSelected: _busy ? null : (_) => setState(() => _status = s),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(controller: _note, maxLines: 3, decoration: mentoringInput('Note for the requester (optional)')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _busy ? null : _save,
          child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save'),
        ),
      ],
    );
  }
}
