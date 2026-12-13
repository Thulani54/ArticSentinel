import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:artic_sentinel/reports/modern_report_pdf.dart';
import 'package:artic_sentinel/screens/reports.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
      'ice production uses saved totals and coefficient without inventing missing output',
      () {
    final analytics = <String, dynamic>{
      'ice_machine_summary': {
        'total_readings': 120,
        'total_harvests': 5,
        'ice_kg_per_harvest': 2.5,
        'estimated_ice_kg': 12.5
      },
      'harvest_analytics': {
        'labels': ['2026-12-01 10:00', '2026-12-01 11:00', '2026-12-01 12:00'],
        'harvest_count': [0, null, 5]
      },
    };
    expect(iceReportProduction(analytics)['estimated_ice_kg'], 12.5);
    expect(iceReportHarvestRows(analytics).map((r) => r['harvest_count']),
        [0, null, 5]);
    expect(iceReportHarvestRows(analytics).map((r) => r['estimated_ice_kg']),
        [0, null, 12.5]);
    final missingFactor = {
      ...analytics,
      'ice_machine_summary': {
        'total_readings': 120,
        'total_harvests': 5,
        'estimated_ice_kg': 12.5
      }
    };
    expect(iceReportProduction(missingFactor)['estimated_ice_kg'], isNull);
    expect(
        iceReportHarvestRows(missingFactor)
            .every((r) => r['estimated_ice_kg'] == null),
        isTrue);
    expect(
        iceReportProduction({
          'ice_machine_summary': {
            'total_readings': 120,
            'ice_kg_per_harvest': 2.5,
            'estimated_ice_kg': 12.5
          }
        })['estimated_ice_kg'],
        isNull);
    final noReadings = {
      ...analytics,
      'ice_machine_summary': {
        'total_readings': 0,
        'total_harvests': 0,
        'ice_kg_per_harvest': 2.5,
        'estimated_ice_kg': 0
      }
    };
    expect(iceReportProduction(noReadings)['total_harvests'], isNull);
    expect(iceReportHarvestRows(noReadings), isEmpty);
  });

  test(
      'dedicated ice snapshot renders production summary and all recorded channels',
      () async {
    final labels = ['2026-12-01 10:00', '2026-12-01 11:00', '2026-12-01 12:00'];
    final snapshot = <String, dynamic>{
      'report_type': 'device_performance',
      'report_name': 'TEST FIXTURE - Ice production report',
      'start_date': '2026-12-01',
      'end_date': '2026-12-01',
      'business_id': 1,
      'include_charts': true,
      'include_raw_data': false,
      'report_data': {
        'summary': {'report_kind': 'ice_production', 'metric': 'all'},
        'devices': [
          {
            'device_id': 'TEST-ICE',
            'device_name': 'TEST ONLY ice machine',
            'analytics': {
              'ice_machine_summary': {
                'total_readings': 120,
                'total_harvests': 5,
                'ice_kg_per_harvest': 2.5,
                'estimated_ice_kg': 12.5
              },
              'harvest_analytics': {
                'labels': labels,
                'harvest_count': [0, null, 5]
              },
              'temperature_analytics': {
                'labels': labels,
                'hs_temp': [18, 19, 18],
                'ls_temp': [8, 9, 8],
                'ice_temp': [-10, -11, -10],
                'air_temp': [20, 21, 20]
              },
              'water_analytics': {
                'labels': labels,
                'water_level': [90, 85, 92]
              },
              'amps_analytics': {
                'labels': labels,
                'amps': [4, 5, 4]
              },
            }
          }
        ]
      },
    };
    final pdf = buildModernReportPdf(snapshot);
    final bytes = await pdf.save();
    expect(pdf.document.pdfPageList.pages.length, greaterThan(2));
    Directory('tmp/reports-modernization').createSync(recursive: true);
    File('tmp/reports-modernization/mobile-ice-production.pdf')
        .writeAsBytesSync(bytes);
  });

  test(
      'top-level daily series preserve native channels, units and missing values',
      () {
    final series = reportDailySeries({
      'daily_data': [
        {
          'date': '2026-12-01',
          'compressor8_avg': 0,
          'compressor8_power_kw': 1.2,
          'relay16_duty_cycle': 0,
          'sensor8': -0.1,
          'scans': 0,
          'verified': null,
          'unrelated_id': 123
        },
        {
          'date': '2026-12-02',
          'compressor8_avg': null,
          'sensor8': 0.3,
          'scans': 4,
          'verified': 3
        }
      ]
    });
    expect(
        series.map((s) => s['key']),
        containsAll([
          'compressor8_avg',
          'compressor8_power_kw',
          'relay16_duty_cycle',
          'sensor8',
          'scans',
          'verified'
        ]));
    expect(series.any((s) => s['key'] == 'unrelated_id'), isFalse);
    final current = series.firstWhere((s) => s['key'] == 'compressor8_avg');
    expect(current['unit'], 'A');
    expect(
        (current['rows'] as List).map((r) => r['compressor8_avg']), [0, null]);
    final pressure = series.firstWhere((s) => s['key'] == 'sensor8');
    expect(pressure['unit'], 'bar');
    expect((pressure['rows'] as List).first['sensor8'], -0.1);
    expect(
        reportDailySeries({
          'daily_data': [
            {
              'date': '2026-12-01',
              'compressor1_power_kw': 2,
              'compressor1_avg': 3
            }
          ]
        }, metric: 'power')
            .map((s) => s['key']),
        ['compressor1_power_kw']);
  });

  test(
      'source-data option changes native and web-snapshot PDFs without hiding work registers',
      () async {
    final rows =
        List.generate(90, (i) => {'date': '2026-10-${i + 1}', 'scans': i % 5});
    final datasets = {
      'native-bottle': {
        'devices': [
          {
            'device_id': 'TEST-BOTTLE',
            'device_name': 'TEST ONLY bottle verification',
            'analytics': {
              'device_type': 'device7',
              'total_readings': 90,
              'daily_data': rows
            }
          }
        ]
      },
      'web-source': {
        'report_snapshot': {
          'version': 1,
          'sections': [
            {
              'title': 'TEST ONLY saved web report',
              'metrics': [],
              'insights': [
                'Source snapshot remains unchanged during re-export.'
              ],
              'charts': [
                {
                  'title': 'Recorded scans',
                  'unit': 'scans',
                  'type': 'bar',
                  'fields': [
                    {'key': 'scans', 'name': 'Scans'}
                  ],
                  'rows': rows
                      .map((r) => {'label': r['date'], 'scans': r['scans']})
                      .toList()
                }
              ],
              'tables': [
                {
                  'title': 'Open work register',
                  'heads': ['Work order', 'Status'],
                  'rows': [
                    ['KEEP-THIS-ORDER', 'Pending']
                  ]
                }
              ]
            }
          ]
        }
      }
    };
    final dir = Directory('tmp/reports-modernization')
      ..createSync(recursive: true);
    for (final entry in datasets.entries) {
      final pages = <bool, int>{};
      for (final raw in [false, true]) {
        final doc = buildModernReportPdf({
          'report_type': 'device_performance',
          'report_name': 'TEST FIXTURE - report options',
          'include_charts': true,
          'include_raw_data': raw,
          'report_data': entry.value
        });
        final bytes = await doc.save();
        pages[raw] = doc.document.pdfPageList.pages.length;
        File('${dir.path}/mobile-${entry.key}-${raw ? 'full' : 'summary'}.pdf')
            .writeAsBytesSync(bytes);
      }
      expect(pages[true]!, greaterThan(pages[false]!));
    }
    final actionOnly = buildModernReportPdf({
      'report_type': 'maintenance_report',
      'include_raw_data': false,
      'report_data': {
        'overdue_maintenance': List.generate(
            90,
            (i) => {
                  'device_name': 'TEST-$i',
                  'scheduled_date': '2026-11-01',
                  'days_overdue': 34
                })
      }
    });
    await actionOnly.save();
    expect(actionOnly.document.pdfPageList.pages.length, greaterThan(2));
  });

  test(
      'saved metadata is measured from the selected snapshot and export options',
      () async {
    final data = {
      'devices': [
        {
          'device_name': 'TEST snapshot',
          'device_id': 'TEST',
          'analytics': {
            'total_readings': 70,
            'daily_data': List.generate(
                70, (i) => {'date': '2026-10-${i + 1}', 'scans': i})
          }
        }
      ]
    };
    Map<String, dynamic>? payload;
    await http.runWithClient(() async {
      await ReportApiService.saveReport(
          reportType: 'device_performance',
          reportName: 'TEST metadata',
          businessId: 1,
          deviceIds: ['TEST'],
          startDate: '2026-10-01',
          endDate: '2026-12-05',
          period: 'Test period',
          includeCharts: false,
          includeRawData: true,
          reportData: data,
          generatedBy: 'Test');
    },
        () => MockClient((request) async {
              payload = Map<String, dynamic>.from(jsonDecode(request.body));
              return http.Response('{"report_id":"test"}', 201);
            }));
    expect(payload!['report_data'], data);
    final comparison = buildModernReportPdf(payload!);
    final bytes = await comparison.save();
    expect(
        payload!['page_count'], comparison.document.pdfPageList.pages.length);
    expect(payload!['page_count'], greaterThan(1));
    final recordedKb =
        double.parse((payload!['file_size'] as String).split(' ').first);
    expect(recordedKb, closeTo(bytes.length / 1024, .1));
  });

  test('numeric conversion preserves zero and rejects unavailable measurements',
      () {
    expect(reportNumber(null), isNull);
    expect(reportNumber(''), isNull);
    expect(reportNumber(double.nan), isNull);
    expect(reportNumber(double.infinity), isNull);
    expect(reportNumber(false), isNull);
    expect(reportNumber(0), 0);
    expect(reportNumber('-12.5'), -12.5);
  });
  test(
      'all supported snapshots render with gaps, long names and multipage data',
      () async {
    final folder = Directory('tmp/reports-modernization')
      ..createSync(recursive: true);
    final base = <String, dynamic>{
      'report_name': 'TEST FIXTURE - Artic Sentinel report',
      'business_id': 1,
      'start_date': '2026-11-01',
      'end_date': '2026-12-05',
      'generated_by': 'Automated PDF layout check',
      'generated_at': '2026-12-05T08:00:00Z'
    };
    final series = List.generate(
        90,
        (i) => {
              'date': DateTime(2026, 9, 1)
                  .add(Duration(days: i))
                  .toIso8601String()
                  .substring(0, 10),
              'avg_temperature': i == 5 ? null : -12 + i % 8,
              'min_temperature': -14,
              'max_temperature': -3,
              'total_alerts': i % 4,
              'count': i % 6,
              'month': 'Month ${i + 1}'
            });
    final samples = {
      'ice_machine': {
        'devices': [
          {
            'device_name': 'Ice machine TEST ONLY',
            'device_id': 'TEST-ICE',
            'analytics': {
              'ice_machine_summary': {
                'total_readings': 300,
                'total_harvests': 12,
                'ice_kg_per_harvest': 1.5,
                'estimated_ice_kg': 18
              },
              'harvest_analytics': {
                'labels': ['2026-12-01', '2026-12-02', '2026-12-03'],
                'harvest_count': [0, 5, 7]
              },
              'temperature_analytics': {
                'labels': ['2026-12-01', '2026-12-02', '2026-12-03'],
                'hs_temp': [12, null, 14],
                'ice_temp': [-9, -11, -10]
              }
            }
          }
        ]
      },
      'web_snapshot': {
        'report_snapshot': {
          'version': 1,
          'sections': [
            {
              'title': 'Web snapshot compatibility',
              'metrics': [
                ['Actual snapshot', 42]
              ],
              'charts': [
                {
                  'title': 'Source records',
                  'unit': 'cycles',
                  'type': 'bar',
                  'fields': [
                    {'key': 'harvest_count', 'name': 'Harvest cycles'}
                  ],
                  'rows': [
                    {'label': 'Day 1', 'harvest_count': 0},
                    {'label': 'Day 2', 'harvest_count': null},
                    {'label': 'Day 3', 'harvest_count': 7}
                  ]
                }
              ],
              'tables': [
                {
                  'title': 'Full records',
                  'heads': ['Day', 'Count'],
                  'rows': List.generate(70, (i) => ['Day $i', i])
                }
              ]
            }
          ]
        }
      },
      'device_performance': {
        'devices': [
          {
            'device_name':
                'Cold storage freezer with a particularly long equipment name for layout testing',
            'device_id': 'TEST-ONLY',
            'analytics': {
              'temperature_analytics': {
                'average_temperature': -8,
                'min_temperature': -14,
                'max_temperature': -3,
                'daily_data': series
              }
            }
          }
        ]
      },
      'temperature_analysis': {
        'devices': [
          {
            'device_name': 'Freezer',
            'device_id': 'TEST-ONLY',
            'total_readings': 100,
            'avg_temperature': -8,
            'daily_trends': series
                .map((e) => {...e, 'average_temperature': e['avg_temperature']})
                .toList()
          }
        ]
      },
      'alerts_summary': {
        'overall_statistics': {
          'total_alerts': 12,
          'active_alerts': 2,
          'resolved_alerts': 10
        },
        'daily_trend': series,
        'alerts_by_severity': [
          {'severity': 'High', 'count': 4},
          {'severity': 'Medium', 'count': 8}
        ]
      },
      'maintenance_report': {
        'overall_statistics': {
          'total_maintenance': 10,
          'completed_count': 8,
          'overdue_count': 2
        },
        'monthly_trend': series.take(4).toList(),
        'overdue_maintenance': [
          {
            'device_name': 'Freezer',
            'scheduled_date': '2026-11-10',
            'priority': 'High',
            'days_overdue': 25
          }
        ]
      },
    };
    for (final entry in samples.entries) {
      final doc = buildModernReportPdf(
          {...base, 'report_type': entry.key, 'report_data': entry.value});
      final bytes = await doc.save();
      expect(bytes.length, greaterThan(2000));
      expect(doc.document.pdfPageList.pages.length, greaterThan(1));
      File('${folder.path}/mobile-${entry.key}.pdf').writeAsBytesSync(bytes);
    }
    final empty = buildModernReportPdf(
        {...base, 'report_data': {}, 'report_type': 'device_performance'});
    expect((await empty.save()).length, greaterThan(1000));
  });
}
