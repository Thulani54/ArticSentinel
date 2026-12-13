import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:artic_sentinel/reports/maintenance_pdf.dart';

void main() {
  test('numbers retain true zero and reject missing or invalid costs', () {
    expect(maintenanceNumber(null), isNull);
    expect(maintenanceNumber(true), isNull);
    expect(maintenanceNumber(''), isNull);
    expect(maintenanceNumber('NaN'), isNull);
    expect(maintenanceNumber('0'), 0);
    expect(maintenanceNumber('123.45'), 123.45);
    expect(
        maintenanceCounts([
          {'status': 'completed'},
          {'status': 'completed'},
          {}
        ], 'status'),
        {'completed': 2, 'Not recorded': 1});
  });
  test(
      'snapshot analytics compare matched costs and distinguish unknown status',
      () {
    final at = DateTime.parse('2026-12-05T10:00:00Z');
    final rows = [
      {
        'id': 1,
        'status': 'scheduled',
        'priority': 'high',
        'scheduled_date': '2026-12-04T10:00:00Z',
        'actual_cost': 80,
        'estimated_cost': 100,
        'checklist_items': [
          {'is_completed': false, 'is_critical': true}
        ]
      },
      {
        'id': 2,
        'status': 'completed',
        'scheduled_date': '2026-11-01T10:00:00Z',
        'actual_cost': 1000
      },
      {
        'id': 3,
        'status': 'cancelled',
        'scheduled_date': '2026-11-01T10:00:00Z',
        'estimated_cost': 600
      },
      {
        'id': 4,
        'status': 'in_progress',
        'scheduled_date': '2026-12-06T10:00:00Z',
        'actual_cost': 0,
        'estimated_cost': 0,
        'assigned_to': {'id': 9}
      },
      {'id': 5, 'status': 'pending', 'scheduled_date': 'invalid'},
      {'id': 6, 'status': null, 'scheduled_date': '2026-11-01T10:00:00Z'},
    ];
    final s = maintenanceInsights(rows, at);
    expect(s['open'], 3);
    expect(s['overdue'], 1);
    expect(s['cancelled'], 1);
    expect(s['unknownStatus'], 1);
    expect(s['pairedCount'], 2);
    expect(s['pairedEstimated'], 100);
    expect(s['pairedActual'], 80);
    expect(s['cost'], 1080);
    expect(s['costCount'], 3);
    expect(s['unassigned'], 2);
    expect(s['unscheduledOpen'], 1);
    expect(s['criticalPending'], 1);
    expect(s['ages'],
        {'Under 1 day': 0, '1-7 days': 1, '8-30 days': 0, '31+ days': 0});
    expect(
        maintenanceFinding(
            {'text': 'Inspect sensor_020', 'description': 'old'}),
        'Inspect sensor_020');
    expect(maintenanceSeverity({'is_critical': true}), 'Critical');
    expect(maintenanceSeverity({'is_critical': false}), 'Not flagged critical');
    expect(maintenanceAttentionReason(rows.first, at),
        contains('critical checklist'));
    final followup = maintenanceInsights([
      {'id': 7, 'status': 'completed', 'outcome': 'needs_follow_up'},
      {
        'id': 8,
        'status': 'completed',
        'checklist_items': [
          {'is_critical': true, 'is_completed': false}
        ]
      }
    ], at);
    expect(followup['open'], 0);
    expect((followup['attention'] as List).length, 2);
  });
  test(
      'monthly and activity PDFs render empty and multi-page real-shaped records',
      () async {
    final rows = List.generate(
        80,
        (i) => <String, dynamic>{
              'id': i,
              'device': {
                'name': 'Example ice machine ${i + 1}',
                'device_id': 'TEST-$i',
                'location': 'Test kitchen'
              },
              'maintenance_type': {'name': 'Preventive inspection'},
              'scheduled_date':
                  '2026-12-${(i % 28 + 1).toString().padLeft(2, '0')}T09:00:00Z',
              'status': i % 3 == 0 ? 'completed' : 'scheduled',
              'actual_cost': i % 2 == 0 ? i * 20 : null,
              'assigned_to':
                  i % 5 == 0 ? null : {'full_name': 'Example technician'},
              'priority': ['normal', 'high', 'critical'][i % 3],
              'estimated_cost': i % 4 == 0 ? i * 25 : null,
            });
    final out = Directory('tmp/reports-modernization')
      ..createSync(recursive: true);
    final cases = {
      'mobile-maintenance-review': await buildMonthlyMaintenancePdf(
          year: 2026,
          month: 12,
          records: rows.take(8).toList(),
          generatedAt: DateTime.parse('2026-12-05T10:00:00Z')),
      'mobile-maintenance-monthly': await buildMonthlyMaintenancePdf(
          year: 2026, month: 12, records: rows),
      'mobile-maintenance-empty':
          await buildMonthlyMaintenancePdf(year: 2026, month: 12, records: []),
      'mobile-maintenance-activity': await buildMaintenanceActivityPdf(record: {
        ...rows.first,
        'estimated_cost': 0,
        'actual_cost': 100,
        'work_description':
            'Test fixture: inspect all connections and verify the recorded values.',
        'checklist_items': [
          {'description': 'Check supply', 'is_completed': true},
          {'description': 'Verify readings', 'is_completed': false}
        ],
      }, observations: [
        {
          'category': 'performance',
          'severity': 'high',
          'text': 'Test fixture: sensor_020 needs a connection inspection.',
          'is_critical': true,
          'created_at': '2026-12-05T08:00:00Z'
        }
      ]),
    };
    for (final entry in cases.entries) {
      expect(ascii.decode(entry.value.take(5).toList()), '%PDF-');
      File('${out.path}/${entry.key}.pdf').writeAsBytesSync(entry.value);
    }
  });
}
