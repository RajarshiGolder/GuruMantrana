// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/widgets/skeleton.dart';
import 'package:mantrana/pages/dashboard/shared/summary_stat_card.dart';

void main() {
  const shapes = <Widget>[
    SkeletonList(),
    SkeletonTable(),
    SkeletonCards(),
    SkeletonCharts(),
    SkeletonForm(),
    SkeletonLines(),
    SkeletonPage(),
    SkeletonPage(table: true),
    SkeletonScreen(),
  ];

  for (final size in const [Size(320, 640), Size(768, 1024), Size(1280, 800)]) {
    testWidgets('skeletons fit at ${size.width.toInt()} px', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final s in shapes) {
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: s)));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: '$s in a page');
        if (s is SkeletonScreen) continue;
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: s))));
        expect(tester.takeException(), isNull, reason: '$s in a scroll');
      }
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AlertDialog(content: SkeletonLines()))));
      expect(tester.takeException(), isNull);
    });
  }

  double opacity(WidgetTester t) => t
      .widget<FadeTransition>(find.descendant(of: find.byType(SkeletonPulse), matching: find.byType(FadeTransition)))
      .opacity
      .value;

  testWidgets('pulses, unless animations are turned off', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SkeletonLines()));
    final start = opacity(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(opacity(tester), lessThan(start));

    await tester.pumpWidget(const MediaQuery(
      data: MediaQueryData(disableAnimations: true),
      child: Directionality(textDirection: TextDirection.ltr, child: SkeletonLines()),
    ));
    final still = opacity(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(opacity(tester), still);
  });

  testWidgets('a card pulses until its number is known', (tester) async {
    Widget card(String v) => MaterialApp(home: Scaffold(body: SummaryStatCard(title: 'Students', value: v, icon: Icons.school)));
    await tester.pumpWidget(card(SummaryStatCard.loading));
    expect(find.byType(SkeletonPulse), findsOneWidget);
    await tester.pumpWidget(card('0'));
    expect(find.byType(SkeletonPulse), findsNothing);
    expect(find.text('0'), findsOneWidget);
    expect(SummaryStatCard.of(const AsyncSnapshot<int>.waiting(), '0'), SummaryStatCard.loading);
    expect(SummaryStatCard.of(const AsyncSnapshot<int>.withError(ConnectionState.done, 'x'), '0'), '—');
  });
}
