import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/services/guardian_card_service.dart';

void main() {
  test('card key ignores letter case and spaces in the Student ID', () {
    final dob = DateTime(2004, 5, 15);
    expect(GuardianCardService.keyFor(' gt-001 ', dob), GuardianCardService.keyFor('GT-001', dob));
  });

  test('card key changes with the date of birth or Student ID', () {
    final a = GuardianCardService.keyFor('GT-001', DateTime(2004, 5, 15));
    expect(GuardianCardService.keyFor('GT-001', DateTime(2004, 5, 16)), isNot(a));
    expect(GuardianCardService.keyFor('GT-002', DateTime(2004, 5, 15)), isNot(a));
  });

  test('card key does not contain the Student ID itself', () {
    expect(GuardianCardService.keyFor('GT-001', DateTime(2004, 5, 15)).contains('GT'), isFalse);
  });
}
