// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/attention.dart';

/// Chart colours, checked for colour-blind separation. Every chart also has
/// labels and a table, so colour is never the only clue.
class ChartColors {
  static const moderate = Color(0xFFE5A50A);
  static const high = Color(0xFFD9480F);
  static const serious = Color(0xFFA3203F);
  static const better = Color(0xFF2A78D6);
  static const worse = Color(0xFFEB6834);
  static const same = Color(0xFFB5B2AC);
  static const grid = Color(0xFFEDEAE7);

  static Color level(String l) => switch (l) {
        AttentionLevel.serious => serious,
        AttentionLevel.high => high,
        AttentionLevel.moderate => moderate,
        _ => same,
      };
}

class ChartSeries {
  final String name;
  final Color color;
  final List<int> values;
  const ChartSeries(this.name, this.color, this.values);
}

/// A titled chart with a legend, and a switch to see the numbers instead.
class ChartCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<(String, Color)> legend;
  final Widget chart;

  /// Column titles, then rows.
  final List<String> columns;
  final List<List<String>> rows;

  const ChartCard({super.key, required this.title, required this.subtitle, required this.chart, required this.columns, required this.rows, this.legend = const []});

  @override
  State<ChartCard> createState() => _ChartCardState();
}

class _ChartCardState extends State<ChartCard> {
  bool _table = false;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(widget.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _table ? 'Show the chart' : 'Show the numbers',
                  icon: Icon(_table ? Icons.bar_chart_rounded : Icons.table_rows_outlined, size: 20),
                  onPressed: () => setState(() => _table = !_table),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (widget.legend.length > 1 && !_table) ...[
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  for (final (name, color) in widget.legend)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 6),
                      Text(name, style: const TextStyle(fontSize: 12)),
                    ]),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (_table)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowHeight: 36,
                      dataRowMinHeight: 30,
                      dataRowMaxHeight: 36,
                      columnSpacing: 22,
                      columns: [for (final c in widget.columns) DataColumn(label: Text(c, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)))],
                      rows: [
                        for (final r in widget.rows) DataRow(cells: [for (final v in r) DataCell(Text(v, style: const TextStyle(fontSize: 12)))]),
                      ],
                    ),
                  ),
                ),
              )
            else
              widget.chart,
          ],
        ),
      );
}

/// Vertical bars over time, stacked or side by side. Hover (or long-press) a
/// bar for its numbers.
class BarsChart extends StatelessWidget {
  final List<String> labels;
  final List<ChartSeries> series;
  final bool stacked;
  final double height;

  const BarsChart({super.key, required this.labels, required this.series, this.stacked = true, this.height = 190});

  /// The smallest "round" axis top at or above [v].
  static int niceTop(int v) {
    if (v <= 4) return 4;
    var step = 1;
    while (true) {
      for (final m in [1, 2, 5]) {
        if (step * m * 4 >= v) return step * m * 4;
      }
      step *= 10;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const Text('Nothing recorded yet.', style: TextStyle(color: AppColors.textSecondary));
    var top = 0;
    for (var i = 0; i < labels.length; i++) {
      final v = stacked ? series.fold<int>(0, (a, s) => a + s.values[i]) : series.fold<int>(0, (a, s) => a > s.values[i] ? a : s.values[i]);
      if (v > top) top = v;
    }
    final axis = niceTop(top);
    return LayoutBuilder(builder: (context, box) {
      final slot = (box.maxWidth - 32) / labels.length;
      // Show as many labels as fit.
      final every = (46 / slot).ceil().clamp(1, labels.length);
      return Column(
        children: [
          SizedBox(
            height: height,
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [for (var i = 4; i >= 0; i--) Text('${axis * i ~/ 4}', style: const TextStyle(fontSize: 10, height: 1, color: AppColors.textSecondary))],
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Stack(
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [for (var i = 0; i < 5; i++) Container(height: 1, color: i == 4 ? AppColors.border : ChartColors.grid)],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [for (var i = 0; i < labels.length; i++) Expanded(child: _slot(i, axis, slot))],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(width: 32),
              for (var i = 0; i < labels.length; i += every)
                Expanded(
                  flex: (labels.length - i) < every ? labels.length - i : every,
                  child: Text(labels[i], maxLines: 1, overflow: TextOverflow.clip, softWrap: false, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ),
            ],
          ),
        ],
      );
    });
  }

  Widget _slot(int i, int axis, double slot) {
    double h(int v) => v == 0 ? 0 : (height - 1) * v / axis;
    final width = (slot * (stacked ? 0.55 : 0.3)).clamp(3.0, 24.0);
    Widget bar(ChartSeries s, {bool top = true}) => Container(
          width: width,
          height: h(s.values[i]).clamp(0, height),
          decoration: BoxDecoration(color: s.color, borderRadius: top ? const BorderRadius.vertical(top: Radius.circular(4)) : null),
        );
    final shown = [for (final s in series) if (s.values[i] > 0) s];
    return Tooltip(
      message: [labels[i], for (final s in series) '${s.name}: ${s.values[i]}'].join('\n'),
      waitDuration: Duration.zero,
      child: Container(
        // The whole slot is hoverable, not only the bar.
        color: Colors.transparent,
        height: height,
        alignment: Alignment.bottomCenter,
        child: stacked
            ? Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (var k = shown.length - 1; k >= 0; k--)
                    Container(
                      decoration: k == 0 ? null : const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white, width: 1))),
                      child: bar(shown[k], top: k == shown.length - 1),
                    ),
                ],
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var k = 0; k < series.length; k++) ...[if (k > 0) const SizedBox(width: 2), bar(series[k])],
                ],
              ),
      ),
    );
  }
}

/// One horizontal bar split into parts, with its numbers written beside it.
class SplitBar extends StatelessWidget {
  final String label;
  final String note;
  final List<ChartSeries> parts;

  /// The largest total among the bars, so lengths can be compared.
  final int max;
  const SplitBar({super.key, required this.label, required this.note, required this.parts, required this.max});

  @override
  Widget build(BuildContext context) {
    final total = parts.fold<int>(0, (a, p) => a + p.values.first);
    return Tooltip(
      message: [label, for (final p in parts) '${p.name}: ${p.values.first}'].join('\n'),
      waitDuration: Duration.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(spacing: 10, runSpacing: 2, children: [
              Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text(note, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ]),
            const SizedBox(height: 4),
            if (total == 0)
              Container(height: 2, color: ChartColors.grid)
            else
              Row(children: [
                for (final p in parts)
                  if (p.values.first > 0)
                    Expanded(
                      flex: p.values.first,
                      child: Container(
                        height: 16,
                        margin: const EdgeInsets.only(right: 2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: p.color, borderRadius: BorderRadius.circular(3)),
                        child: Text('${p.values.first}', style: const TextStyle(fontSize: 10, height: 1, fontWeight: FontWeight.w700, color: Color(0xFF0B0B0B))),
                      ),
                    ),
                if (max > total) Expanded(flex: max - total, child: const SizedBox()),
              ]),
          ],
        ),
      ),
    );
  }
}

/// How students moved between risk levels: rows are where they started,
/// columns where they ended.
class MovementGrid extends StatelessWidget {
  final Map<String, Map<String, int>> movement;
  const MovementGrid({super.key, required this.movement});

  static const levels = [AttentionLevel.none, AttentionLevel.moderate, AttentionLevel.high, AttentionLevel.serious];
  static String name(String l) => AttentionLevel.categoryName(l).replaceAll(' risk', '');

  @override
  Widget build(BuildContext context) {
    var max = 1;
    for (final a in levels) {
      for (final b in levels) {
        // "On track to on track" is most students; it must not wash out the rest.
        if (a == AttentionLevel.none && b == AttentionLevel.none) continue;
        if (movement[a]![b]! > max) max = movement[a]![b]!;
      }
    }
    Widget text(String s) => Padding(
          padding: const EdgeInsets.all(6),
          child: Text(s, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        );
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(children: [text('Start ↓  End →'), for (final b in levels) text(name(b))]),
        for (final a in levels)
          TableRow(children: [
            text(name(a)),
            for (final b in levels)
              () {
                final n = movement[a]![b]!;
                final d = AttentionLevel.rank(b) - AttentionLevel.rank(a);
                final base = d < 0 ? ChartColors.better : (d > 0 ? ChartColors.worse : ChartColors.same);
                final strength = n == 0 ? 0.0 : 0.2 + 0.6 * (n / max).clamp(0.0, 1.0);
                final how = d < 0 ? 'got better' : (d > 0 ? 'got worse' : 'stayed the same');
                return Tooltip(
                  message: '$n student(s): ${name(a)} to ${name(b)} ($how)',
                  waitDuration: Duration.zero,
                  child: Container(
                    height: 40,
                    margin: const EdgeInsets.all(1),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: n == 0 ? AppColors.background : base.withValues(alpha: strength), borderRadius: BorderRadius.circular(6)),
                    child: Text('$n', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: n == 0 ? AppColors.textSecondary : AppColors.textPrimary)),
                  ),
                );
              }(),
          ]),
      ],
    );
  }
}
