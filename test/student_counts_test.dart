import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/student_counts.dart';

void main() {
  test('mentee average counts students without a recorded score as 100', () {
    // 4 mentees, 2 with scores 90 and 110 (sum 200, average 100) -> all 100.
    expect(MenteeStats.fromAggregate(4, 200, 100).averageScore, 100);
    // 3 mentees, 1 scored 70, 2 unscored (100): (70 + 200) / 3 = 90.
    expect(MenteeStats.fromAggregate(3, 70, 70).averageScore, 90);
    // Nobody has a recorded score yet.
    expect(MenteeStats.fromAggregate(5, 0, null).averageScore, 100);
    expect(MenteeStats.fromAggregate(0, null, null).averageScore, isNull);
  });

  test('every raw count has its own key', () {
    final keys = StudentCounts.rawKeys;
    expect(keys.toSet().length, keys.length);
    expect(keys, containsAll(['all', 'archived', 'assigned', 'archivedAssigned', 'ra', 'level:serious', 'status:Graduated']));
  });

  test('archived students are left out and "Requires Attention" counts as serious', () {
    final c = StudentCounts.fromRaw({
      'all': 22, 'archived': 2,
      'assigned': 16, 'archivedAssigned': 1,
      'level:serious': 3, 'archivedLevel:serious': 1,
      'level:high': 2, 'archivedLevel:high': 0,
      'level:warning': 4, 'archivedLevel:warning': 1,
      // 2 students marked Requires Attention: one already serious, one moderate.
      'ra': 2, 'raLevel:serious': 1, 'raLevel:warning': 1,
      'status:Requires Attention': 2, 'status:On Leave': 1,
    });
    expect(c.total, 20);
    expect(c.assigned, 15);
    expect(c.unassigned, 5);
    expect(c.serious, 3); // 3 - 1 archived + 2 marked - 1 already serious
    expect(c.high, 2);
    expect(c.moderate, 2); // 4 - 1 archived - 1 marked (counted as serious)
    expect(c.byStatus['Active'], 17); // 20 - 2 - 1
    expect(c.byStatus['On Leave'], 1);
    expect(c.byStatus.containsKey('Graduated'), isFalse); // zero counts are dropped
  });
}
