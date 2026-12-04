// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/bulk_import.dart';
import '../../../core/services/bulk_import_service.dart';
import '../../../core/utils/file_download.dart';
import '../../../core/utils/file_pick.dart';
import 'mentoring_widgets.dart';

/// Opens the CSV import for whatever the signed-in user may add. [only]
/// limits it to one kind (e.g. the Student Management page).
Future<void> showBulkImport(BuildContext context, {ImportKind? only}) {
  final kinds = BulkImportService().allowedKinds.where((k) => only == null || k == only).toList();
  if (kinds.isEmpty) {
    showResult(context, 'You do not have permission to add records.', error: true);
    return Future.value();
  }
  return showDialog(context: context, barrierDismissible: false, builder: (_) => _BulkImportDialog(kinds: kinds));
}

/// An "Import CSV" button that opens [showBulkImport]; hidden without permission.
class ImportCsvButton extends StatelessWidget {
  final ImportKind? only;
  const ImportCsvButton({super.key, this.only});

  @override
  Widget build(BuildContext context) {
    final allowed = BulkImportService().allowedKinds.where((k) => only == null || k == only);
    if (allowed.isEmpty) return const SizedBox.shrink();
    return OutlinedButton.icon(
      onPressed: () => showBulkImport(context, only: only),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.inputBackground,
        side: const BorderSide(color: AppColors.containerBorder),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: const Icon(Icons.upload_file_outlined, size: 18),
      label: const Text('Import CSV', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
    );
  }
}

enum _Stage { choose, checking, review, importing, done }

class _BulkImportDialog extends StatefulWidget {
  final List<ImportKind> kinds;
  const _BulkImportDialog({required this.kinds});

  @override
  State<_BulkImportDialog> createState() => _BulkImportDialogState();
}

class _BulkImportDialogState extends State<_BulkImportDialog> {
  late ImportKind _kind = widget.kinds.first;
  _Stage _stage = _Stage.choose;
  String _fileName = '';
  ImportPlan? _plan;
  int _done = 0;
  List<(ImportRow, String)> _failed = const [];

  String get _noun => _kind == ImportKind.students ? 'students' : 'employees';

  void _downloadTemplate() {
    try {
      downloadTextFile('guru-mantrana-$_noun-template.csv', BulkImportPlanner.template(_kind));
    } catch (e) {
      showResult(context, errorText(e), error: true);
    }
  }

  Future<void> _pick() async {
    try {
      final file = await pickTextFile();
      if (file == null || !mounted) return;
      setState(() {
        _stage = _Stage.checking;
        _fileName = file.name;
      });
      final plan = await BulkImportService().check(_kind, file.text);
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _stage = _Stage.review;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _stage = _Stage.choose);
      showResult(context, errorText(e), error: true);
    }
  }

  Future<void> _import() async {
    final plan = _plan!;
    setState(() {
      _stage = _Stage.importing;
      _done = 0;
    });
    final failed = await BulkImportService().run(
      plan,
      fileName: _fileName,
      onProgress: (done, _) {
        if (mounted) setState(() => _done = done);
      },
    );
    if (!mounted) return;
    setState(() {
      _failed = failed;
      _stage = _Stage.done;
    });
  }

  /// Rows that were skipped (problems) or failed on save, with the reason.
  List<(ImportRow, String)> get _problems => [
        for (final r in _plan?.withProblems ?? const <ImportRow>[]) (r, r.errors.join('; ')),
        ..._failed,
      ];

  void _downloadReport() {
    try {
      downloadTextFile('guru-mantrana-$_noun-import-problems.csv', BulkImportPlanner.problemReport(_kind, _problems));
    } catch (e) {
      showResult(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _stage == _Stage.checking || _stage == _Stage.importing;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Import ${_kind == ImportKind.students ? 'Students' : 'Employees'} from CSV',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(width: 760, child: SingleChildScrollView(child: _body())),
      actions: [
        if (_stage == _Stage.review && (_plan?.ready.isNotEmpty ?? false))
          TextButton(onPressed: () => setState(() => _stage = _Stage.choose), child: const Text('Choose another file')),
        TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: Text(_stage == _Stage.done ? 'Close' : 'Cancel')),
        if (_stage == _Stage.review)
          ElevatedButton(
            onPressed: (_plan?.ready.isEmpty ?? true) ? null : _import,
            child: Text('Import ${_plan?.ready.length ?? 0} ${_plan?.ready.length == 1 ? 'row' : 'rows'}'),
          ),
      ],
    );
  }

  Widget _body() {
    switch (_stage) {
      case _Stage.choose:
        return _chooseView();
      case _Stage.checking:
        return Padding(
          padding: const EdgeInsets.all(32),
          child: Column(children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text('Checking "$_fileName"…'),
          ]),
        );
      case _Stage.review:
        return _reviewView();
      case _Stage.importing:
        final total = _plan!.ready.length;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Adding $_noun… $_done of $total', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: total == 0 ? null : _done / total, minHeight: 8, borderRadius: BorderRadius.circular(4)),
            const SizedBox(height: 12),
            const Text('Each record gets its own login, so this takes a moment per row. Keep this window open.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ]),
        );
      case _Stage.done:
        final added = _plan!.ready.length - _failed.length;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _banner(Icons.check_circle_outline, Colors.green, '$added ${added == 1 ? 'record' : 'records'} added.'),
          if (_problems.isNotEmpty) ...[
            const SizedBox(height: 12),
            _banner(Icons.error_outline, Colors.orange,
                '${_problems.length} ${_problems.length == 1 ? 'row was' : 'rows were'} not added. Download the report, fix them and upload that file again.'),
            const SizedBox(height: 12),
            cardAction('Download problem report', _downloadReport, primary: true),
            const SizedBox(height: 12),
            _problemList(_problems),
          ],
        ]);
    }
  }

  Widget _chooseView() {
    final cols = BulkImportPlanner.columnsFor(_kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.kinds.length > 1) ...[
          Wrap(spacing: 8, children: [
            for (final k in widget.kinds)
              ChoiceChip(
                label: Text(k == ImportKind.students ? 'Students' : 'Employees'),
                selected: _kind == k,
                onSelected: (_) => setState(() => _kind = k),
              ),
          ]),
          const SizedBox(height: 16),
        ],
        Text(
          _kind == ImportKind.students
              ? 'Add many students at once. Each student gets a login: their email is the username and their Student ID is the first password (they can change it later from their profile).'
              : 'Add many employees at once. Each gets a login with the password in the file, or their phone number when blank; they change it on first sign-in.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 16),
        const Text('1. Download the template and fill one row per person (Excel or Google Sheets, saved as CSV).',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        cardAction('Download template', _downloadTemplate),
        const SizedBox(height: 16),
        const Text('2. Upload the file. Nothing is saved until you review it.', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        cardAction('Choose CSV file', _pick, primary: true),
        const SizedBox(height: 20),
        const Text('Columns', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final c in cols)
              Tooltip(
                message: c.help.isEmpty ? (c.example.isEmpty ? '' : 'e.g. ${c.example}') : c.help,
                child: Chip(
                  label: Text('${c.header}${c.required ? ' *' : ''}', style: const TextStyle(fontSize: 12)),
                  backgroundColor: c.required ? AppColors.accent.withValues(alpha: 0.3) : AppColors.background,
                  side: BorderSide.none,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        const Text('* required. Hover a column for details. Dates: YYYY-MM-DD.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _reviewView() {
    final plan = _plan!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('File: $_fileName', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 12),
        for (final e in plan.fileErrors) ...[_banner(Icons.error_outline, Colors.red, e), const SizedBox(height: 8)],
        if (plan.rows.isNotEmpty) ...[
          _banner(Icons.check_circle_outline, Colors.green, '${plan.ready.length} ${plan.ready.length == 1 ? 'row is' : 'rows are'} ready to import.'),
          if (plan.withProblems.isNotEmpty) ...[
            const SizedBox(height: 8),
            _banner(Icons.error_outline, Colors.orange,
                '${plan.withProblems.length} ${plan.withProblems.length == 1 ? 'row has' : 'rows have'} problems and will be skipped. Fix them in the file and upload again, or import the ready rows now.'),
            const SizedBox(height: 12),
            _problemList([for (final r in plan.withProblems) (r, r.errors.join('; '))]),
          ],
          if (plan.ready.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Ready', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            for (final r in plan.ready.take(8))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  'Line ${r.line}: ${r.label} • ${r.values['email'] ?? ''}'
                  '${_kind == ImportKind.students ? ' • ${r.values['studentId'] ?? ''}' : ' • ${r.values['role'] ?? ''}'}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            if (plan.ready.length > 8)
              Text('…and ${plan.ready.length - 8} more', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ],
        if (plan.rows.isEmpty && plan.fileErrors.isNotEmpty) ...[
          const SizedBox(height: 12),
          cardAction('Choose another file', () => setState(() => _stage = _Stage.choose)),
        ],
      ],
    );
  }

  Widget _problemList(List<(ImportRow, String)> problems) => Container(
        constraints: const BoxConstraints(maxHeight: 220),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(10),
          children: [
            for (final (row, reason) in problems)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text('Line ${row.line} (${row.label}): $reason', style: const TextStyle(fontSize: 12, color: Colors.red)),
              ),
          ],
        ),
      );

  Widget _banner(IconData icon, Color color, String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ]),
      );
}
