import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/attention.dart';

void main() {
  const three = RiskZones([
    RiskZone(AttentionLevel.moderate, 70),
    RiskZone(AttentionLevel.high, 55),
    RiskZone(AttentionLevel.serious, 35),
  ]);

  test('the built-in zones keep the old 60% / 40% behaviour', () {
    expect(AttentionLevel.forPercent(65), AttentionLevel.none);
    expect(AttentionLevel.forPercent(59.9), AttentionLevel.moderate);
    expect(AttentionLevel.forPercent(39.9), AttentionLevel.serious);
    expect(AttentionLevel.moderate, 'warning', reason: 'stored value unchanged for old records');
  });

  test('custom zones: each percentage lands in the worst zone it is below', () {
    expect(three.levelFor(75), AttentionLevel.none);
    expect(three.levelFor(70), AttentionLevel.none, reason: 'below is strict');
    expect(three.levelFor(69), AttentionLevel.moderate);
    expect(three.levelFor(54), AttentionLevel.high);
    expect(three.levelFor(10), AttentionLevel.serious);
    expect(AttentionLevel.forPercent(54, three), AttentionLevel.high);
  });

  test('levels rank moderate < high < serious', () {
    expect(AttentionLevel.worst(AttentionLevel.high, AttentionLevel.moderate), AttentionLevel.high);
    expect(AttentionLevel.worst(AttentionLevel.high, AttentionLevel.serious), AttentionLevel.serious);
    expect(AttentionLevel.isAtRisk(AttentionLevel.none), isFalse);
    expect(AttentionLevel.label(AttentionLevel.high), 'High risk');
  });

  test('validation: worse zones must start lower, no duplicates, 1–100', () {
    expect(three.problems(), isEmpty);
    expect(const RiskZones([RiskZone(AttentionLevel.moderate, 40), RiskZone(AttentionLevel.serious, 60)]).problems().single,
        contains('Serious risk must start below Moderate risk'));
    expect(const RiskZones([RiskZone(AttentionLevel.high, 50), RiskZone(AttentionLevel.high, 40)]).problems().join(), contains('more than once'));
    expect(const RiskZones([RiskZone(AttentionLevel.serious, 0)]).problems().join(), contains('between 1 and 100'));
    expect(const RiskZones([]).problems().single, contains('at least one'));
  });

  test('saved and read back; empty lists fall back to the built-in zones', () {
    expect(RiskZones.fromList(three.toList()).zones, three.zones);
    expect(RiskZones.fromList(null).zones, RiskZones.defaults.zones);
    expect(three.describe(), 'Moderate risk below 70% • High risk below 55% • Serious risk below 35%');
  });
}
