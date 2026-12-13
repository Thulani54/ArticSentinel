import 'package:artic_sentinel/gasmon/gas_core.dart';
import 'package:artic_sentinel/gasmon/gas_report.dart';
import 'package:artic_sentinel/screens/reports.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saved reports group by type, including web and older type names', () {
    final groups = groupSavedReports([
      {'report_type': 'gas_consumption'},
      {'report_type': 'maintenance'},
      {'report_type': 'comprehensive_analytics'},
      {'report_type': 'maintenance_report'},
      {'report_type': 'temperature_analytics'},
      {'report_type': 'mystery_kind'},
    ]);
    expect([for (final g in groups) '${g.title}:${g.reports.length}'], [
      'Operations overview:1',
      'Maintenance review:2',
      'Temperature analysis:1',
      'Gas cylinders:1',
      'Mystery kind:1',
    ]);
    expect(savedReportType('compliance_report').title, 'Operational review');
    expect(savedReportType('gas_consumption').group, 'equipment');
  });

  // Net kg: 10 -> 9 -> 8.5 on day 1, 8 -> 7 on day 2, refill to 19 on day 3 then 18.4.
  Map<String, dynamic> cylinder(String id, String name) => {
        'device_id': id,
        'device_name': name,
        'tare_kg': 15,
        'capacity_kg': 19,
        'price_per_kg': 30,
        'readings': [
          for (final (d, h, kg) in [
            (1, 6, 10.0),
            (1, 12, 9.0),
            (1, 20, 8.5),
            (2, 9, 8.0),
            (2, 18, 7.0),
            (3, 8, 19.0),
            (3, 20, 18.4),
          ])
            [DateTime(2026, 12, d, h).toUtc().toIso8601String(), kg]
        ],
      };

  test('a saved gas cylinder (same data as the website saves) rebuilds daily use',
      () {
    final input = gasInputFromPayload(cylinder('GAS-1', 'Kitchen'),
        rangeDays: 4, end: DateTime(2026, 12, 4, 23, 59, 59));
    final kg = {
      for (final p in input.points)
        '${p.day.month}-${p.day.day}': double.parse(p.kg.toStringAsFixed(2))
    };
    expect(kg, {'12-1': 1.5, '12-2': 1.5, '12-3': 0.6});
    expect(input.netKg, closeTo(18.4, 1e-9));
    expect(input.levelPct, closeTo(18.4 / 19 * 100, 1e-6));
    expect(input.spec.tareKg, 15);
  });

  test('payload keeps a day of baseline before the period and round-trips', () {
    final spec = const GasSpec(gasKg: 19, tareKg: 15, fullKg: 34);
    final readings = [
      for (var d = 1; d <= 10; d++)
        GasReading(at: DateTime(2026, 12, d, 12), weightKg: 15 + 20 - d.toDouble())
    ];
    final payload = gasReportPayload(
        deviceId: 'GAS-1',
        deviceName: 'Kitchen',
        spec: spec,
        pricePerKg: 30,
        readings: readings,
        rangeDays: 3,
        now: DateTime(2026, 12, 10, 18));
    final days = [
      for (final r in payload['readings'] as List)
        DateTime.parse(r[0] as String).toLocal().day
    ];
    expect(days, [7, 8, 9, 10]);
    expect((payload['readings'] as List).last[1], 10.0);
  });

  test('several cylinders make one PDF with a comparison page', () async {
    final end = DateTime(2026, 12, 4, 23, 59, 59);
    final inputs = [
      gasInputFromPayload(cylinder('GAS-1', 'Kitchen'), rangeDays: 4, end: end),
      gasInputFromPayload(cylinder('GAS-2', 'Grill'), rangeDays: 4, end: end),
    ];
    final both = await buildGasCylindersPdf(inputs, now: end);
    final one = await buildGasReportPdf(inputs.first, now: end);
    expect(String.fromCharCodes(both.take(5)), '%PDF-');
    expect(both.length, greaterThan(one.length));
  });

  test('equipment report kinds map to their equipment and share the readings PDF',
      () {
    expect(equipmentReportKinds['refrigeration']!.$1, 'device1');
    expect(equipmentReportKinds['compressor']!.$1, 'device4');
    expect(pdfTypeFor('pressure'), 'device_performance');
    expect(pdfTypeFor('ice_production'), 'ice_production');
    expect(pdfTypeFor('alerts_summary'), 'alerts_summary');
    expect([
      for (final g in groupSavedReports([
        {'report_type': 'pressure'},
        {'report_type': 'refrigeration'},
        {'report_type': 'device_performance'},
      ]))
        g.title
    ], ['Equipment performance', 'Refrigeration', 'Pressure']);
  });
}
