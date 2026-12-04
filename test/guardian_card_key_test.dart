import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/services/guardian_card_service.dart';

void main() {
  test('card key ignores case, spaces and dashes in the Student ID and code', () {
    expect(GuardianCardService.keyFor(' gt-001 ', 'k7qm-4xpa'), GuardianCardService.keyFor('GT-001', 'K7QM4XPA'));
    expect(GuardianCardService.keyFor('GT-001', 'K7QM 4XPA'), GuardianCardService.keyFor('GT-001', 'K7QM-4XPA'));
  });

  test('card key changes with the access code or Student ID', () {
    final a = GuardianCardService.keyFor('GT-001', 'K7QM4XPA');
    expect(GuardianCardService.keyFor('GT-001', 'K7QM4XPB'), isNot(a));
    expect(GuardianCardService.keyFor('GT-002', 'K7QM4XPA'), isNot(a));
  });

  test('card key contains neither the Student ID nor the code', () {
    final key = GuardianCardService.keyFor('GT-001', 'K7QM4XPA');
    expect(key.contains('GT'), isFalse);
    expect(key.toUpperCase().contains('K7QM'), isFalse);
  });

  test('new codes are 8 unambiguous characters and differ each time', () {
    final codes = {for (var i = 0; i < 200; i++) GuardianCardService.newCode()};
    expect(codes.length, 200);
    for (final c in codes) {
      expect(c, matches(RegExp(r'^[A-HJ-NP-Z2-9]{8}$')));
    }
    expect(GuardianCardService.formatCode('k7qm4xpa'), 'K7QM-4XPA');
  });
}
