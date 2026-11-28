// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/pages/dashboard/shared/filterable_list.dart';

typedef Person = ({String name, String dept, int age});

const people = <Person>[
  (name: 'Rafi', dept: 'CSE', age: 22),
  (name: 'Ayesha', dept: 'EEE', age: 21),
  (name: 'Mim', dept: 'CSE', age: 23),
];

Widget harness() => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: FilterableList<Person>(
            items: people,
            searchText: (p) => p.name,
            filters: [ListFilter('Department', (p) => p.dept)],
            sorts: [ListSort('Name', (p) => p.name), ListSort('Age', (p) => p.age, descending: true)],
            builder: (context, visible) => Text(visible.map((p) => p.name).join(','), key: const Key('out')),
          ),
        ),
      ),
    );

String out(WidgetTester t) => (t.widget(find.byKey(const Key('out'))) as Text).data!;

void main() {
  testWidgets('sorts by the first option ascending by default', (t) async {
    await t.pumpWidget(harness());
    expect(out(t), 'Ayesha,Mim,Rafi');
    expect(find.text('3 total'), findsOneWidget);
  });

  testWidgets('search narrows the list, case-insensitively', (t) async {
    await t.pumpWidget(harness());
    await t.enterText(find.byType(TextField), 'mi');
    await t.pump();
    expect(out(t), 'Mim');
    expect(find.text('Showing 1 of 3'), findsOneWidget);
  });

  testWidgets('the direction toggle reverses the order', (t) async {
    await t.pumpWidget(harness());
    await t.tap(find.byIcon(Icons.arrow_upward_rounded));
    await t.pump();
    expect(out(t), 'Rafi,Mim,Ayesha');
  });

  testWidgets('filter options come from the data and narrow the list', (t) async {
    await t.pumpWidget(harness());
    await t.tap(find.text('All: Department'));
    await t.pumpAndSettle();
    await t.tap(find.text('EEE').last);
    await t.pumpAndSettle();
    expect(out(t), 'Ayesha');
    await t.tap(find.text('Clear'));
    await t.pumpAndSettle();
    expect(out(t), 'Ayesha,Mim,Rafi');
  });

  testWidgets('no matches shows a message instead of the list', (t) async {
    await t.pumpWidget(harness());
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pump();
    expect(find.text('Nothing matches your search or filters.'), findsOneWidget);
    expect(find.byKey(const Key('out')), findsNothing);
  });
}
