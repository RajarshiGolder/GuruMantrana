// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/notice.dart';
import '../../../core/forms/input_checks.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/department_option.dart';
import '../../../core/services/risk_zone_service.dart';
import '../../../core/services/university_admin_service.dart';
import '../../../core/session/app_session.dart';
import 'mentoring_widgets.dart';

/// Risk zones settings: which marks put a student in the moderate, high or
/// serious risk zone. Proctor: any department and the university default.
/// Department Head / Coordinator: their own department.
class RiskZonesPage extends StatefulWidget {
  const RiskZonesPage({super.key});

  @override
  State<RiskZonesPage> createState() => _RiskZonesPageState();
}

class _ZoneRow {
  String level;
  final TextEditingController below;
  _ZoneRow(this.level, double value) : below = TextEditingController(text: value == value.roundToDouble() ? '${value.toInt()}' : '$value');
}

class _RiskZonesPageState extends State<RiskZonesPage> {
  final _service = RiskZoneService();
  late final _stream = _service.watch();
  late final Future<List<DepartmentOption>> _departments = UniversityAdminService().getDepartments();

  /// The department being edited; null = university default.
  String? _target;
  bool _targetChosen = false;
  List<_ZoneRow> _rows = [];
  String? _loadedFor;
  bool _dirty = false;
  bool _busy = false;
  String _progress = '';

  bool get _universityWide => _service.canEdit(null);

  @override
  void dispose() {
    for (final r in _rows) {
      r.below.dispose();
    }
    super.dispose();
  }

  void _load(RiskZones zones, String key) {
    if (_loadedFor == key && _dirty) return;
    for (final r in _rows) {
      r.below.dispose();
    }
    _rows = [for (final z in zones.zones) _ZoneRow(z.level, z.below)];
    _loadedFor = key;
    _dirty = false;
  }

  RiskZones? get _edited {
    final zones = <RiskZone>[];
    for (final r in _rows) {
      final v = double.tryParse(r.below.text.trim());
      if (v == null) return null;
      zones.add(RiskZone(r.level, v));
    }
    return RiskZones(zones);
  }

  String _deptName(List<DepartmentOption> depts, String? id) =>
      id == null ? 'University default' : (depts.where((d) => d.id == id).firstOrNull?.label ?? 'Department');

  Future<void> _save(List<DepartmentOption> depts) async {
    final zones = _edited;
    if (zones == null) {
      showWarning(context, 'Every zone needs a number.');
      return;
    }
    if (warnFirst(context, [for (final r in _rows) Check.number(r.below.text, min: 1, max: 100)])) return;
    setState(() => _busy = true);
    try {
      await _service.save(_target, zones, departmentName: _deptName(depts, _target));
      if (!mounted) return;
      setState(() => _dirty = false);
      showResult(context, 'Risk zones saved. New marks use them from now on.');
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useDefault(List<DepartmentOption> depts) async {
    setState(() => _busy = true);
    try {
      await _service.useUniversityDefault(_target!, departmentName: _deptName(depts, _target));
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _loadedFor = null;
      });
      showResult(context, 'This department now uses the university default zones.');
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recheck() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recheck students now?'),
        content: const Text(
          'Every student is checked against the saved zones. Students who move into a worse zone are notified '
          'together with their mentor, and the serious zone requests counselling automatically.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Recheck')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _busy = true;
      _progress = 'Starting…';
    });
    try {
      final n = await _service.recheckStudents(_target, onProgress: (done, total) {
        if (mounted) setState(() => _progress = 'Rechecked $done of $total students…');
      });
      if (mounted) showResult(context, '$n student(s) rechecked.');
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MentoringHeader(
            title: 'Risk Zones',
            description: 'Choose which marks put a student in a moderate, high or serious risk zone. '
                'Every assessment score is compared with these zones; serious risk requests counselling automatically.',
          ),
          FutureBuilder<List<DepartmentOption>>(
            future: _departments,
            builder: (context, deptSnap) {
              if (!deptSnap.hasData) return const SkeletonForm();
              final depts = deptSnap.data!;
              if (!_targetChosen) {
                _target = _universityWide ? null : AppSession().departmentId;
                _targetChosen = true;
              }
              return StreamBuilder<Map<String, RiskZones>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) return Text('Could not load risk zones: ${errorText(snap.error!)}', style: const TextStyle(color: Colors.red));
                  if (!snap.hasData) return const SkeletonForm();
                  final sets = snap.data!;
                  final own = sets[_target ?? ''];
                  final effective = RiskZoneService.resolve(sets, _target);
                  _load(effective, '${_target ?? ''}|${own?.describe() ?? 'inherited'}');
                  return _editor(depts, sets, own, effective);
                },
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _editor(List<DepartmentOption> depts, Map<String, RiskZones> sets, RiskZones? own, RiskZones effective) {
    final canEdit = _service.canEdit(_target);
    final source = own != null
        ? (_target == null ? 'University default' : 'This department\'s own zones')
        : (_target != null && sets.containsKey('') ? 'Using the university default' : 'Using the built-in zones (moderate below 60%, serious below 40%)');
    final edited = _edited;
    final problems = edited == null ? ['Every zone needs a number.'] : edited.problems();
    final unused = AttentionLevel.all.where((l) => !_rows.any((r) => r.level == l)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_universityWide) ...[
          SizedBox(
            width: 420,
            child: DropdownButtonFormField<String?>(
              // ignore: deprecated_member_use
              value: _target,
              isExpanded: true,
              decoration: mentoringInput('Department'),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('University default (all departments without their own)')),
                for (final d in depts) DropdownMenuItem<String?>(value: d.id, child: Text(d.label, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: _busy
                  ? null
                  : (v) => setState(() {
                        _target = v;
                        _loadedFor = null;
                        _dirty = false;
                      }),
            ),
          ),
          const SizedBox(height: 16),
        ] else
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(_deptName(depts, _target), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        Container(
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
              Text(source, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Text('In use now: ${effective.describe()}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              _scale(edited ?? effective),
              const SizedBox(height: 20),
              for (var i = 0; i < _rows.length; i++) _rowEditor(i, canEdit),
              if (canEdit && unused.isNotEmpty && _rows.length < 3)
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            final level = unused.first;
                            final mildest = _rows.isEmpty ? 70.0 : _rows.map((r) => double.tryParse(r.below.text) ?? 0).reduce((a, b) => a < b ? a : b);
                            _rows.add(_ZoneRow(level, (mildest - 10).clamp(1, 100).toDouble()));
                            _dirty = true;
                          }),
                  icon: const Icon(Icons.add),
                  label: const Text('Add zone'),
                ),
              if (problems.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final p in problems) Text(p, style: const TextStyle(fontSize: 12, color: Colors.red)),
              ],
              if (edited != null && edited.belowFor(AttentionLevel.serious) == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Without a Serious risk zone, counselling is never requested automatically.',
                      style: TextStyle(fontSize: 12, color: Colors.deepOrange)),
                ),
              const SizedBox(height: 16),
              if (!canEdit)
                const Text('You can view these zones but only change your own department\'s.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: _busy || problems.isNotEmpty || !_dirty ? null : () => _save(depts),
                      child: const Text('Save zones'),
                    ),
                    if (_dirty)
                      TextButton(
                        onPressed: _busy ? null : () => setState(() => _loadedFor = null),
                        child: const Text('Discard changes'),
                      ),
                    if (_target != null && own != null)
                      OutlinedButton(onPressed: _busy ? null : () => _useDefault(depts), child: const Text('Use university default')),
                    OutlinedButton(
                      onPressed: _busy || _dirty ? null : _recheck,
                      child: Text(_target == null ? 'Recheck all students now' : 'Recheck this department\'s students'),
                    ),
                  ],
                ),
              if (_progress.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(_progress, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Saved zones apply to new marks straight away. Use "Recheck" to apply them to marks already entered.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _rowEditor(int i, bool canEdit) {
    final row = _rows[i];
    final taken = {for (final r in _rows) if (r != row) r.level};
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: AttentionLevel.color(row.level), shape: BoxShape.circle)),
          const SizedBox(width: 12),
          SizedBox(
            width: 220,
            child: DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: row.level,
              isExpanded: true,
              decoration: mentoringInput('Category'),
              items: [
                for (final l in AttentionLevel.all)
                  if (l == row.level || !taken.contains(l)) DropdownMenuItem(value: l, child: Text(AttentionLevel.categoryName(l))),
              ],
              onChanged: !canEdit || _busy
                  ? null
                  : (v) => setState(() {
                        row.level = v ?? row.level;
                        _dirty = true;
                      }),
            ),
          ),
          const SizedBox(width: 12),
          const Text('when below', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 12),
          SizedBox(
            width: 110,
            child: TextField(
              controller: row.below,
              enabled: canEdit && !_busy,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: Typing.decimal,
              decoration: mentoringInput('%').copyWith(suffixText: '%'),
              onChanged: (_) => setState(() => _dirty = true),
            ),
          ),
          if (canEdit)
            IconButton(
              tooltip: 'Remove zone',
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _rows.removeAt(i).below.dispose();
                        _dirty = true;
                      }),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
    );
  }

  /// A 0–100% bar coloured by zone, as a quick preview.
  Widget _scale(RiskZones zones) {
    final ordered = zones.ordered; // worst (lowest) first
    final bands = <(double, double, String)>[];
    var start = 0.0;
    for (final z in ordered) {
      final end = z.below.clamp(0, 100).toDouble();
      if (end > start) bands.add((start, end, z.level));
      start = end > start ? end : start;
    }
    if (start < 100) bands.add((start, 100, AttentionLevel.none));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Row(
            children: [
              for (final (a, b, level) in bands)
                Expanded(
                  flex: ((b - a) * 10).round().clamp(1, 1000),
                  child: Container(
                    height: 28,
                    color: AttentionLevel.background(level),
                    alignment: Alignment.center,
                    child: Text(
                      level == AttentionLevel.none ? 'On track' : AttentionLevel.categoryName(level),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AttentionLevel.color(level)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text('0%', style: TextStyle(fontSize: 11)), Text('100%', style: TextStyle(fontSize: 11))],
        ),
      ],
    );
  }
}
