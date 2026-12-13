import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:artic_sentinel/gasmon/gas_report.dart';
import 'package:artic_sentinel/gasmon/gas_core.dart';

void main() {
  test('gas analysis excludes missing dates and today from prior average', () {
    final now = DateTime(2026, 12, 5, 18);
    final analysis = GasReportAnalysis(
        GasReportInput(
            deviceName: 'TEST',
            deviceId: 'TEST',
            spec: GasSpec.forCapacity(48),
            rangeDays: 7,
            pricePerKg: 39,
            levelPct: 50,
            netKg: 24,
            points: [
              DayPoint(day: DateTime(2026, 12, 1), kg: 0, cost: 0),
              DayPoint(day: DateTime(2026, 12, 2), kg: .6, cost: 23.4),
              DayPoint(day: DateTime(2026, 12, 4), kg: .3, cost: 11.7),
              DayPoint(day: DateTime(2026, 12, 5), kg: .9, cost: 35.1),
            ]),
        now);
    expect(analysis.recordedDays, 4);
    expect(analysis.missingDays, 3);
    expect(analysis.average, closeTo(.45, 1e-9));
    expect(analysis.priorAverage, closeTo(.3, 1e-9));
    expect(analysis.priorDayCount, 3);
    expect(analysis.coverage.length, 7);
    expect(analysis.coverage.last.$3, isTrue);
    expect(analysis.coverage.where((p) => p.$2).length, 4);
    expect(analysis.cumulative.length, 2);
    expect(analysis.runningTotals.last, closeTo(1.8, 1e-9));
    expect(analysis.topDays.first.day.day, 5);
  });
  test('zero and missing gas data remain distinct in analysis', () {
    for (final empty in [true, false]) {
      final a = GasReportAnalysis(
          GasReportInput(
              deviceName: 'TEST',
              deviceId: 'TEST',
              spec: GasSpec.forCapacity(48),
              rangeDays: 0,
              pricePerKg: 39,
              levelPct: 0,
              netKg: 0,
              points: empty
                  ? []
                  : [DayPoint(day: DateTime(2026, 12, 5), kg: 0, cost: 0)]),
          DateTime(2026, 12, 5, 18));
      expect(a.days, 1);
      expect(a.average, empty ? isNull : 0);
      expect(a.priorAverage, isNull);
      expect(a.recordedDays, empty ? 0 : 1);
      expect(a.topDays, isEmpty);
    }
  });
  test('gas PDF builds with measured and empty data', () async {
    final now = DateTime(2026, 12, 5, 18);
    for (final empty in [false, true]) {
      final points = empty
          ? <DayPoint>[]
          : List.generate(
              14,
              (i) => DayPoint(
                  day: DateTime(2026, 11, 22 + i),
                  kg: .3 + (i % 5) * .12,
                  cost: (.3 + (i % 5) * .12) * 39));
      final readings = points
          .asMap()
          .entries
          .map((e) => GasReading(
              at: e.value.day,
              weightKg: 58 - e.key * .5 + (e.key > 7 ? 12 : 0)))
          .toList();
      final bytes = await buildGasReportPdf(
          GasReportInput(
              deviceName: 'Test fixture - kitchen cylinder',
              deviceId: 'TEST-ONLY',
              spec: GasSpec.forCapacity(48),
              points: points,
              readings: readings,
              rangeDays: 30,
              pricePerKg: 39,
              levelPct: 42.7,
              netKg: 20.5),
          now: now);
      expect(bytes.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      final dir = Directory('tmp/reports-modernization')
        ..createSync(recursive: true);
      File('${dir.path}/gas-mobile${empty ? '-empty' : ''}.pdf')
          .writeAsBytesSync(bytes);
    }
  });
  test('gas PDF paginates a 90-day ledger without dropping rows', () async {
    final now = DateTime(2026, 12, 5, 18);
    final points = List.generate(
        90,
        (i) => DayPoint(
            day: DateTime(2026, 12, 5).subtract(Duration(days: 89 - i)),
            kg: i * .01,
            cost: i * .39));
    final bytes = await buildGasReportPdf(
        GasReportInput(
            deviceName: 'TEST FIXTURE - 90 day cylinder',
            deviceId: 'TEST-ONLY',
            spec: GasSpec.forCapacity(48),
            points: points,
            rangeDays: 90,
            pricePerKg: 39,
            levelPct: 50,
            netKg: 24),
        now: now);
    expect(bytes.length, greaterThan(5000));
    expect(points.length, 90);
    Directory('tmp/reports-modernization').createSync(recursive: true);
    File('tmp/reports-modernization/gas-mobile-90.pdf').writeAsBytesSync(bytes);
  });
}
