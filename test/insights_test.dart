// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/attention.dart';
import 'package:mantrana/core/models/dropout_request.dart';
import 'package:mantrana/core/models/inactivity.dart';
import 'package:mantrana/core/models/mentoring_insights.dart';
import 'package:mantrana/pages/dashboard/shared/charts.dart';
import 'package:mantrana/pages/dashboard/shared/filterable_list.dart';
import 'package:mantrana/pages/dashboard/shared/list_preset.dart';
import 'package:mantrana/pages/dashboard/shared/mentoring_widgets.dart';
import 'package:mantrana/pages/dashboard/shared/summary_stat_card.dart';

void main() {
  const none = AttentionLevel.none, moderate = AttentionLevel.moderate, high = AttentionLevel.high, serious = AttentionLevel.serious;
  final now = DateTime(2026, 12, 2, 12);

  group('inactivity', () {
    Map<String, dynamic> s(int days, {String status = 'Active'}) => {'lastActiveAt': now.subtract(Duration(days: days)), 'studentStatus': status, 'assignedMentorId': 'm'};
    test('labels by days without activity', () {
      expect(Inactivity.label(s(5), now: now), Inactivity.active);
      expect(Inactivity.label(s(30), now: now), Inactivity.quiet);
      expect(Inactivity.label(s(60), now: now), Inactivity.inactive);
      expect(Inactivity.label(s(95), now: now), Inactivity.longInactive);
      expect(Inactivity.label(s(95, status: 'Graduated'), now: now), Inactivity.notTracked);
      expect(Inactivity.label({'createdAt': now.subtract(const Duration(days: 61))}, now: now), Inactivity.inactive);
    });
    test('a mentor may ask to drop after 60 days, not before', () {
      String? problem(int days) => DropoutRequest.problem(student: s(days), mentorUserId: 'm', hasPendingRequest: false, reason: 'No contact at all', kind: DropoutKind.inactive, now: now);
      expect(problem(59), contains('60 days'));
      expect(problem(60), isNull);
    });
  });

  group('insights', () {
    RiskEvent e(String id, String key, String level, DateTime at) => RiskEvent(id, key, level, at);
    final insights = MentoringInsights(
      students: [
        InsightStudent('a', mentorId: 'm1', level: none, levelSince: DateTime(2026, 11, 1)),
        InsightStudent('b', mentorId: 'm1', level: serious, levelSince: DateTime(2026, 10, 1)),
        const InsightStudent('c', mentorId: 'm2'),
        InsightStudent('d', mentorId: 'm2', level: high, levelSince: DateTime(2026, 10, 5)),
      ],
      events: [
        e('a', 'x', high, DateTime(2026, 6, 1)),
        e('a', 'x', none, DateTime(2026, 11, 1)), // recovered
        e('b', 'x', moderate, DateTime(2026, 7, 1)),
        e('b', 'y', serious, DateTime(2026, 10, 1)), // worse: the worst of both counts
      ],
      changes: [MentorChange('d', 'm2', 'm1', DateTime(2026, 10, 20))],
    );
    test('level from a reason', () {
      expect(RiskEvent.levelOf('Serious risk: CSE-301 Midterm: 9/25 (36%)'), serious);
      expect(RiskEvent.levelOf('No longer applies: CSE-301|Midterm'), none);
    });
    test('levels over time use the worst assessment, and the stored level is the last word', () {
      expect(insights.levelAt('a', DateTime(2026, 8)), high);
      expect(insights.levelAt('a', now), none);
      expect(insights.levelAt('b', DateTime(2026, 8)), moderate);
      expect(insights.levelAt('b', now), serious);
      expect(insights.levelAt('d', now), high); // no history entry, only the record
      expect(insights.historyStart, DateTime(2026, 6, 1));
    });
    test('trend, movement and persistence', () {
      final months = insights.trend(Period.last(InsightUnit.month, now), now);
      expect(months.length, 12);
      expect(months.last.atEnd, {moderate: 0, high: 1, serious: 1});
      final nov = months[10];
      expect((nov.gotBetter, nov.gotWorse), (1, 0));
      final fall = Period.semester(now);
      expect((fall.label, fall.start, fall.end), ('Fall 2026', DateTime(2026, 9), DateTime(2027)));
      expect(Period.semester(DateTime(2026, 2), 1).label, 'Fall 2025');
      final m = insights.movement(fall);
      expect(m[high]![none], 1);
      expect(m[moderate]![serious], 1);
      expect(m[none]![high], 1);
      expect(m[none]![none], 1);
      expect(insights.persistence(now), [1, 1, 0, 0]); // d: 1 semester, b: 2
    });
    test('mentor results count mentees kept for the whole period', () {
      final r = {for (final o in insights.mentorOutcomes(Period.semester(now), {'m1': 'One', 'm2': 'Two'})) o.mentorId: o};
      expect((r['m1']!.better, r['m1']!.worse, r['m1']!.mentees), (1, 1, 2));
      // d came from m1 during the semester: a mentee of m2, but not judged.
      expect((r['m2']!.mentees, r['m2']!.judged, r['m2']!.fine), (2, 0, 1));
      expect(r['m1']!.verdict, 'Too few to judge');
    });
    test('axis tops are round', () {
      expect([BarsChart.niceTop(0), BarsChart.niceTop(5), BarsChart.niceTop(9), BarsChart.niceTop(130)], [4, 8, 20, 200]);
    });
  });

  testWidgets('a card filters a list, including groups', (tester) async {
    ListPreset? preset;
    late StateSetter set;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          set = setState;
          return SingleChildScrollView(
            child: Column(children: [
              SummaryStatCard(title: 'High', value: '1', icon: Icons.abc, onTap: () => set(() => preset = ListPreset({PresetKey.risk: AttentionLevel.label(high)}))),
              FilterableList<String>(
                preset: preset,
                items: [none, moderate, high, serious],
                searchText: (s) => s,
                filters: [ListFilter(PresetKey.risk, AttentionLevel.label, groups: FilterGroups.risk)],
                builder: (context, v) => Text('shown:${v.join(',')}'),
              ),
            ]),
          );
        }),
      ),
    ));
    expect(find.text('shown:none,warning,high,serious'), findsOneWidget);
    await tester.tap(find.text('High'));
    await tester.pumpAndSettle();
    expect(find.text('shown:high'), findsOneWidget);
    set(() => preset = ListPreset({PresetKey.risk: PresetKey.anyRisk}));
    await tester.pumpAndSettle();
    expect(find.text('shown:warning,high,serious'), findsOneWidget);
    set(() => preset = ListPreset({}));
    await tester.pumpAndSettle();
    expect(find.text('shown:none,warning,high,serious'), findsOneWidget);
  });

  testWidgets('a dialog closes after saving even when its opener is gone, and stays open on an error', (tester) async {
    var show = true;
    var fail = false;
    late StateSetter set;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          set = setState;
          return !show
              ? const Text('gone')
              : Builder(
                  builder: (card) => TextButton(
                    onPressed: () => showTextPrompt(card, title: 'T', hint: 'h', submitLabel: 'Send', successMessage: 'Saved!', onSubmit: (_) async {
                      if (fail) throw Exception('Nope');
                      set(() => show = false); // saving removes the card
                      await Future<void>.delayed(const Duration(milliseconds: 50));
                    }),
                    child: const Text('open'),
                  ),
                );
        }),
      ),
    ));
    fail = true;
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'x');
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('T'), findsOneWidget);
    expect(find.textContaining('Nope'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('T'), findsNothing);
    expect(find.text('gone'), findsOneWidget);
  });

  testWidgets('charts fit phone, tablet and desktop widths', (tester) async {
    final movement = {for (final a in MovementGrid.levels) a: {for (final b in MovementGrid.levels) b: 3}};
    for (final width in [320.0, 768.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 2000);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [
              for (final stacked in [true, false])
                ChartCard(
                  title: 'A chart',
                  subtitle: 'About something',
                  legend: const [('A', Colors.red), ('B', Colors.blue)],
                  columns: const ['x'],
                  rows: const [],
                  chart: BarsChart(stacked: stacked, labels: [for (var i = 0; i < 30; i++) '$i Dec'], series: [
                    ChartSeries('A', Colors.red, List.filled(30, 7)),
                    ChartSeries('B', Colors.blue, List.filled(30, 13)),
                  ]),
                ),
              MovementGrid(movement: movement),
              const SplitBar(label: 'A very long teacher name for a narrow screen', note: 'Needs a look • 12 mentees • 4 meetings', max: 9, parts: [
                ChartSeries('A', Colors.red, [2]),
                ChartSeries('B', Colors.blue, [0]),
              ]),
            ]),
          ),
        ),
      ));
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
    addTearDown(tester.view.reset);
  });
}
