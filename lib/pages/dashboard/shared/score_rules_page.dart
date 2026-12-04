// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/forms/input_checks.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/mentoring_score.dart';
import '../../../core/services/mentoring_score_service.dart';
import 'mentoring_widgets.dart';

/// The Proctor's table of how many points each event adds to or takes from
/// a student's mentoring score.
class ScoreRulesPage extends StatefulWidget {
  const ScoreRulesPage({super.key});

  @override
  State<ScoreRulesPage> createState() => _ScoreRulesPageState();
}

class _ScoreRulesPageState extends State<ScoreRulesPage> {
  final Map<String, TextEditingController> _fields = {};
  bool _loaded = false;
  bool _busy = false;
  String? _error;

  static const _feedbackLabels = ['1 star', '2 stars', '3 stars', '4 stars', '5 stars'];

  @override
  void initState() {
    super.initState();
    _load(ScoreRules.defaults);
    MentoringScoreService().rules(fresh: true).then((r) {
      if (mounted) setState(() => _load(r));
    });
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _set(String key, double v) =>
      (_fields[key] ??= TextEditingController()).text = MentoringScore.format(v);

  void _load(ScoreRules r) {
    r.grades.forEach((k, v) => _set('g:$k', v));
    r.zones.forEach((k, v) => _set('z:$k', v));
    r.proctor.forEach((k, v) => _set('p:$k', v));
    for (var i = 0; i < 5; i++) {
      _set('f:$i', r.feedback[i]);
      _set('s:$i', r.session[i]);
    }
    _loaded = true;
  }

  ScoreRules? _read() {
    double? n(String k) => double.tryParse(_fields[k]!.text.trim());
    final values = {for (final k in _fields.keys) k: n(k)};
    if (values.values.any((v) => v == null)) return null;
    const d = ScoreRules.defaults;
    return ScoreRules(
      grades: {for (final k in d.grades.keys) k: values['g:$k']!},
      zones: {for (final k in d.zones.keys) k: values['z:$k']!},
      proctor: {for (final k in d.proctor.keys) k: values['p:$k']!},
      feedback: [for (var i = 0; i < 5; i++) values['f:$i']!],
      session: [for (var i = 0; i < 5; i++) values['s:$i']!],
    );
  }

  Future<void> _save() async {
    final rules = _read();
    if (rules == null) {
      setState(() => _error = 'Every box needs a number (use 0 for no change).');
      return;
    }
    final problems = rules.problems();
    if (problems.isNotEmpty) {
      setState(() => _error = problems.first);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await MentoringScoreService().saveRules(rules);
      if (mounted) showResult(context, 'Score rules saved. They apply to new events from now on.');
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SkeletonForm(fields: 6);
    const d = ScoreRules.defaults;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Mentoring Score Rules',
            description: 'Every student starts at ${MentoringScore.format(ScoreRules.startScore)}. Set how many points each event adds (+) '
                'or takes away (−). The score never goes below 0. Changes apply to new events; past entries keep their points.',
          ),
          _group('Course grades (when a grade is published)', [for (final k in d.grades.keys) ('g:$k', 'Grade $k')]),
          _group('Risk zones (while an assessment is in the zone; given back when it recovers)', [
            for (final k in d.zones.keys) ('z:$k', AttentionLevel.categoryName(k)),
          ]),
          _group('Teacher feedback (academic and behaviour, each)', [for (var i = 0; i < 5; i++) ('f:$i', _feedbackLabels[i])]),
          _group('Mentoring session rating (by the mentor)', [for (var i = 0; i < 5; i++) ('s:$i', _feedbackLabels[i])]),
          _group('Proctor office records', [for (final k in d.proctor.keys) ('p:$k', ProctorRecordType.label(k))]),
          if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          Wrap(spacing: 8, children: [
            ElevatedButton(onPressed: _busy ? null : _save, child: const Text('Save rules')),
            TextButton(
              onPressed: _busy ? null : () => setState(() => _load(ScoreRules.defaults)),
              child: const Text('Fill in the defaults'),
            ),
          ]),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _group(String title, List<(String, String)> items) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (key, label) in items)
                  SizedBox(
                    width: 150,
                    child: TextField(
                      controller: _fields[key],
                      enabled: !_busy && MentoringScoreService().canEditRules,
                      keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                            inputFormatters: Typing.signed,
                      decoration: InputDecoration(
                        labelText: label,
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
}
