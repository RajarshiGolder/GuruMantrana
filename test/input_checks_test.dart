// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/forms/input_checks.dart';
import 'package:mantrana/core/models/profile_fields.dart';
import 'package:mantrana/core/widgets/notice.dart';
import 'package:mantrana/pages/dashboard/shared/phone_field.dart';

void main() {
  test('phone: 11 digits starting with 01, saved with +88', () {
    expect(BdPhone.save('01712345678'), '+8801712345678');
    expect(BdPhone.local('+8801712345678'), '01712345678');
    expect(BdPhone.local('8801712345678'), '01712345678');
    expect(BdPhone.local('1712345678'), '01712345678'); // spreadsheet dropped the 0
    expect(BdPhone.save(''), '');
    expect(BdPhone.problem(''), isNull);
    expect(BdPhone.problem('', required: true), isNotNull);
    for (final bad in ['0171234567', '017123456789', '02712345678', '555']) {
      expect(BdPhone.problem(bad), isNotNull, reason: bad);
    }
  });

  test('names, emails, codes, numbers and links', () {
    for (final ok in ['Dr. Kamal Hossain', "O'Neil", 'আয়েশা রহমান', 'Anne-Marie (Rita)']) {
      expect(Check.name(ok), isNull, reason: ok);
    }
    for (final bad in ['', 'R2D2', 'a@b', '123']) {
      expect(Check.name(bad), isNotNull, reason: bad);
    }
    expect(Check.email('a.b+c@diu.edu.bd'), isNull);
    for (final bad in ['a@b', 'a b@c.com', 'a@.com', '@x.com']) {
      expect(Check.email(bad), isNotNull, reason: bad);
    }
    expect(Check.email('', required: false), isNull);
    expect(Check.code('0242310005101001'), isNull);
    expect(Check.code('EMP-2024/1'), isNull);
    expect(Check.code('<b>'), isNotNull);
    expect(Check.code('123', min: 6), isNotNull);
    expect(Check.number('3.5', min: 0, max: 5), isNull);
    expect(Check.number('5.1', min: 0, max: 5), isNotNull);
    expect(Check.number('1.2', whole: true), isNotNull);
    expect(Check.number('50,000', min: 0), isNull);
    expect(Check.number('1.2.3'), isNotNull);
    expect(Check.link('https://meet.google.com/abc'), isNull);
    expect(Check.link('meet'), isNotNull);
  });

  test('profile completion', () {
    expect(ProfileFields.percent(const {}, ProfileFields.student), 0);
    final full = {for (final f in ProfileFields.student) f.key: 'x'};
    expect(ProfileFields.percent(full, ProfileFields.student), 100);
    expect(ProfileFields.missing({...full, 'presentAddress': ''}, ProfileFields.student), ['Present address']);
    // Emails of the parents are optional.
    expect(ProfileFields.percent({...full, 'fatherEmail': null}, ProfileFields.student), 100);
    final father = ProfileFields.student.firstWhere((f) => f.key == 'fatherContact');
    expect(father.canEdit(const {}), isTrue);
    expect(father.canEdit(const {'fatherContact': '+8801712345678'}), isFalse);
  });

  testWidgets('the phone box keeps 11 digits and shows +88', (tester) async {
    final c = TextEditingController();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PhoneField(controller: c, decoration: const InputDecoration()))));
    expect(find.text('+88'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '01712abc3456789');
    expect(c.text, '01712345678');
    await tester.enterText(find.byType(TextFormField), '+8801812345678');
    expect(c.text, '01812345678');
  });

  testWidgets('a warning is one line and shows above a dialog', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog(
              context: context,
              builder: (c) => AlertDialog(
                actions: [TextButton(onPressed: () => warnFirst(c, [null, Check.text('', 'Title')]), child: const Text('Save'))],
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Title is required.'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Title is required.')).maxLines, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Title is required.'), findsNothing);
  });
}
