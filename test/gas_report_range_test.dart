import 'package:flutter_test/flutter_test.dart';
import 'package:artic_sentinel/gasmon/gas_core.dart';

void main() {
  test('report dates retain the opening baseline and exclude future readings',
      () {
    final points = dailyUsageForRange([
      GasReading(at: DateTime(2026, 11, 5, 10), weightKg: 80),
      GasReading(at: DateTime(2026, 11, 6, 9), weightKg: 79.6),
      GasReading(at: DateTime(2026, 11, 6, 18), weightKg: 79.4),
      GasReading(at: DateTime(2026, 12, 5, 13), weightKg: 70),
    ], pricePerKg: 39, rangeDays: 30, now: DateTime(2026, 12, 5, 12));
    expect(points.length, 1);
    expect(points.single.day, DateTime(2026, 11, 6));
    expect(points.single.kg, closeTo(.6, 0.000001));
    expect(points.single.cost, closeTo(23.4, 0.000001));
    expect(weeklyUsagePoints(points).single.kg, closeTo(.6, 0.000001));
    expect(weeklyUsagePoints(points).single.cost, closeTo(23.4, 0.000001));
  });
}
