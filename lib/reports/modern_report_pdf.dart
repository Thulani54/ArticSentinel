/// Shared print layout for saved report snapshots. No network or synthetic data.
library;

import 'dart:math' as math;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _navy = PdfColor.fromInt(0xff222b45);
const _teal = PdfColor.fromInt(0xff138575);
const _muted = PdfColor.fromInt(0xff627585);
const _paper = PdfColor.fromInt(0xfff1f6f8);

Map<String, dynamic> reportMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
List<Map<String, dynamic>> reportRows(dynamic value) => value is List
    ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : [];
double? reportNumber(dynamic value) {
  if (value == null || value is bool) return null;
  final n = value is num ? value.toDouble() : double.tryParse('$value');
  return n != null && n.isFinite ? n : null;
}

/// Counts and coefficient come from the saved server summary, never live device
/// settings. Missing calibration or counts must not produce an output estimate.
Map<String, dynamic> iceReportProduction(Map<String, dynamic> analytics) {
  final stats = reportMap(analytics['ice_machine_summary']);
  final readings = reportNumber(stats['total_readings']);
  final rawCount = reportNumber(stats['total_harvests']);
  final count =
      readings == 0 || rawCount == null || rawCount < 0 ? null : rawCount;
  final rawFactor = reportNumber(stats['ice_kg_per_harvest']);
  final factor = rawFactor != null && rawFactor > 0 ? rawFactor : null;
  final rawOutput = reportNumber(stats['estimated_ice_kg']);
  return {
    'total_readings': readings,
    'total_harvests': count,
    'estimated_ice_kg':
        count != null && factor != null && rawOutput != null && rawOutput >= 0
            ? rawOutput
            : null,
    'ice_kg_per_harvest': factor,
  };
}

/// Server harvest_count buckets contain increments, not repeated lifetime totals.
/// Preserve those buckets exactly; only derive kg when their saved factor exists.
List<Map<String, dynamic>> iceReportHarvestRows(
    Map<String, dynamic> analytics) {
  final production = iceReportProduction(analytics);
  if (production['total_readings'] == 0) return [];
  final factor = reportNumber(production['ice_kg_per_harvest']);
  final source = reportMap(analytics['harvest_analytics']);
  final labels = source['labels'] is List ? source['labels'] as List : const [];
  final values = source['harvest_count'] is List
      ? source['harvest_count'] as List
      : const [];
  return List.generate(labels.length, (i) {
    final raw = i < values.length ? reportNumber(values[i]) : null;
    final count = raw != null && raw >= 0 ? raw : null;
    return <String, dynamic>{
      'date': labels[i],
      'harvest_count': count,
      'estimated_ice_kg':
          count != null && factor != null ? count * factor : null,
    };
  });
}

/// Native analytics for devices whose API returns daily rows at the top level.
/// Only known measurement keys are accepted; IDs and flags are not charted.
List<Map<String, dynamic>> reportDailySeries(Map<String, dynamic> analytics,
    {String metric = 'all'}) {
  final rows = reportRows(analytics['daily_data']);
  final fields = <Map<String, dynamic>>[];
  void add(String key, String title, String unit, String category,
      {bool bars = false}) {
    if (metric != 'all' && metric != category) return;
    if (!rows.any((r) => r.containsKey(key))) return;
    fields.add({
      'key': key,
      'title': title,
      'unit': unit,
      'bars': bars,
      'rows': rows
          .map((r) =>
              <String, dynamic>{'date': r['date'], key: reportNumber(r[key])})
          .toList()
    });
  }

  for (var i = 1; i <= 8; i++) {
    add('compressor${i}_avg', 'Compressor $i current', 'A', 'current');
    add('compressor${i}_power_kw', 'Compressor $i power', 'kW', 'power');
    add('sensor$i', 'Pressure sensor $i', 'bar', 'pressure');
  }
  for (var i = 1; i <= 16; i++) {
    add('relay${i}_duty_cycle', 'Relay $i duty cycle', '%', 'uptime');
  }
  for (final entry in {
    'scans': 'Bottle scans',
    'verified': 'Verified bottles',
    'scans_in': 'Bottles scanned in',
    'scans_out': 'Bottles scanned out'
  }.entries) {
    add(entry.key, entry.value, 'scans', 'scans', bars: true);
  }
  return fields;
}

String _text(dynamic value) => (value == null ? 'Unavailable' : '$value')
    .replaceAll('°', ' deg ')
    .replaceAll('–', '-')
    .replaceAll('—', '-')
    .replaceAll(RegExp(r'[^\x20-\x7E\n]'), '');
String _label(String key) {
  const labels = {
    'hs_temp': 'High side temperature',
    'ls_temp': 'Low side temperature',
    'ice_temp': 'Ice temperature',
    'air_temp': 'Air temperature',
    'avg_temperature': 'Average temperature',
    'min_temperature': 'Minimum temperature',
    'max_temperature': 'Maximum temperature',
    'ice_kg_per_harvest': 'Kilograms per harvest',
    'estimated_ice_kg': 'Estimated ice output (kg)',
    'total_harvests': 'Harvest cycles',
    'harvest_count': 'Harvest cycles',
    'total_readings': 'Recorded readings',
    'water_level': 'Water level',
    'amps': 'Current draw'
  };
  if (labels.containsKey(key)) return labels[key]!;
  final words = key.replaceAll('_', ' ');
  return words.isEmpty ? words : words[0].toUpperCase() + words.substring(1);
}

String _number(dynamic value) {
  final n = reportNumber(value);
  if (n == null) return value == null ? 'Unavailable' : _text(value);
  return n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
}

pw.Widget _title(String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 10),
    child: pw.Text(_text(value),
        style: pw.TextStyle(
            color: _navy, fontSize: 15, fontWeight: pw.FontWeight.bold)));
pw.Widget _note(String value) => pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.all(12),
    margin: const pw.EdgeInsets.only(bottom: 10),
    color: _paper,
    child: pw.Text(_text(value),
        style: const pw.TextStyle(fontSize: 9, color: _muted)));

/// A vector chart with real zeroes and negatives preserved. Missing values break
/// lines; no interpolated readings are invented. Long series are split by caller.
pw.Widget reportPdfChart(String title, List<Map<String, dynamic>> rows,
    {required String valueKey,
    String labelKey = 'date',
    String unit = '',
    bool bars = false}) {
  final values = rows.map((r) => reportNumber(r[valueKey])).toList();
  final valid = values.whereType<double>().toList();
  if (valid.isEmpty) return _note('$title: no recorded values in this period.');
  var low = valid.reduce(math.min);
  var high = valid.reduce(math.max);
  if (bars) {
    low = math.min(0, low);
    high = math.max(0, high);
  }
  if (low == high) {
    low -= math.max(1, low.abs() * .1);
    high += math.max(1, high.abs() * .1);
  }
  const w = 500.0,
      h = 170.0,
      left = 48.0,
      right = 12.0,
      top = 14.0,
      bottom = 32.0;
  final plotW = w - left - right, plotH = h - top - bottom;
  double x(int i) => left + (i + .5) * plotW / math.max(1, rows.length);
  double y(double v) => top + (high - v) / (high - low) * plotH;
  final svg = StringBuffer(
      '<svg xmlns="http://www.w3.org/2000/svg" width="500" height="170" viewBox="0 0 500 170">');
  String escape(String v) => v
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  for (var i = 0; i < 4; i++) {
    final v = low + (high - low) * i / 3, yy = y(v);
    svg.write(
        '<line x1="$left" y1="$yy" x2="488" y2="$yy" stroke="#dce6eb" stroke-width="1"/><text x="42" y="${yy + 3}" text-anchor="end" font-size="9" fill="#627585">${v.toStringAsFixed(1)}</text>');
  }
  for (var i = 0; i < values.length; i++) {
    final v = values[i];
    if (v == null) continue;
    if (bars) {
      if (v == 0) continue;
      final zero = y(0),
          bw = math.min(32.0, plotW / math.max(1, rows.length) * .65);
      svg.write(
          '<rect x="${x(i) - bw / 2}" y="${math.min(y(v), zero)}" width="$bw" height="${(zero - y(v)).abs()}" fill="#138575"/>');
    } else {
      if (i > 0 && values[i - 1] != null)
        svg.write(
            '<line x1="${x(i - 1)}" y1="${y(values[i - 1]!)}" x2="${x(i)}" y2="${y(v)}" stroke="#138575" stroke-width="2"/>');
      svg.write('<circle cx="${x(i)}" cy="${y(v)}" r="2.3" fill="#138575"/>');
    }
  }
  final indexes = <int>{
    0,
    if (rows.length > 2) rows.length ~/ 2,
    rows.length - 1
  };
  for (final i in indexes) {
    final raw = _text(rows[i][labelKey] ?? '${i + 1}');
    final label = raw.length > 16 ? raw.substring(0, 16) : raw;
    svg.write(
        '<text x="${x(i)}" y="159" text-anchor="${i == 0 ? 'start' : i == rows.length - 1 ? 'end' : 'middle'}" font-size="9" fill="#627585">${escape(label)}</text>');
  }
  svg.write('</svg>');
  return pw.Inseparable(
      child:
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
    pw.Text(_text('$title${unit.isEmpty ? '' : ' ($unit)'}'),
        style: pw.TextStyle(
            fontSize: 11, fontWeight: pw.FontWeight.bold, color: _navy)),
    pw.SizedBox(height: 8),
    pw.SvgImage(svg: svg.toString(), width: 500, height: 170),
    pw.Text(
        '${valid.length} recorded values${valid.length < rows.length ? ' - Missing readings are not plotted.' : ''}',
        style: const pw.TextStyle(fontSize: 8, color: _muted)),
    pw.SizedBox(height: 12),
  ]));
}

pw.Widget reportPdfTable(List<String> columns, List<List<dynamic>> data) =>
    pw.TableHelper.fromTextArray(
        headers: columns.map(_text).toList(),
        data: data.map((r) => r.map(_text).toList()).toList(),
        headerStyle: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: _navy),
        cellStyle: const pw.TextStyle(fontSize: 8, color: _navy),
        cellAlignment: pw.Alignment.centerLeft,
        cellPadding: const pw.EdgeInsets.all(7),
        oddRowDecoration: const pw.BoxDecoration(color: _paper),
        border: null);

pw.Document buildModernReportPdf(Map<String, dynamic> snapshot) {
  final data = reportMap(snapshot['report_data']);
  final type = '${snapshot['report_type'] ?? 'device_performance'}';
  final name = _text(snapshot['report_name'] ?? _label(type));
  final charts = snapshot['include_charts'] != false;
  final includeSourceData = snapshot['include_raw_data'] == true;
  final isIceProduction = type == 'ice_production' ||
      reportMap(data['summary'])['report_kind'] == 'ice_production';
  final content = <pw.Widget>[];
  void summary(Map<String, dynamic> stats) {
    final entries = stats.entries
        .where((e) => e.value is! Map && e.value is! List)
        .toList();
    if (entries.isEmpty) {
      content
          .add(_note('No summary measurements were recorded for this period.'));
      return;
    }
    content.add(reportPdfTable(['Measure', 'Recorded value'],
        entries.map((e) => [_label(e.key), _number(e.value)]).toList()));
  }

  void section(String title, List<Map<String, dynamic>> rows,
      {String? valueKey,
      String labelKey = 'date',
      String unit = '',
      bool bars = false,
      bool sourceBuckets = false}) {
    // The chart owns its title so a duplicate heading cannot orphan on a page.
    if (!sourceBuckets || !charts || valueKey == null || rows.isEmpty) {
      content.add(_title(title));
    }
    if (rows.isEmpty) {
      content.add(_note(
          'No records available for this section in the selected period.'));
      return;
    }
    if (charts && valueKey != null) {
      // Preserve every point without squeezing a year's observations onto one page.
      for (var start = 0; start < rows.length; start += 31) {
        final chunk = rows.sublist(start, math.min(start + 31, rows.length));
        content.add(reportPdfChart(title, chunk,
            valueKey: valueKey, labelKey: labelKey, unit: unit, bars: bars));
      }
    }
    if (sourceBuckets && valueKey != null) {
      final values = rows
          .map((r) => reportNumber(r[valueKey]))
          .whereType<double>()
          .toList();
      if (values.isNotEmpty) {
        content.add(pw.Inseparable(
            child: reportPdfTable(
          [
            'Recorded buckets',
            'Minimum${unit.isEmpty ? '' : ' ($unit)'}',
            'Bucket mean${unit.isEmpty ? '' : ' ($unit)'}',
            'Maximum${unit.isEmpty ? '' : ' ($unit)'}'
          ],
          [
            [
              values.length,
              _number(values.reduce(math.min)),
              _number(values.reduce((a, b) => a + b) / values.length),
              _number(values.reduce(math.max))
            ]
          ],
        )));
      }
    }
    if (sourceBuckets && !includeSourceData) return;
    final keys = <String>{};
    for (final r in rows) {
      keys.addAll(r.entries
          .where((e) => e.value is! List && e.value is! Map)
          .map((e) => e.key));
    }
    final allColumns = keys.toList();
    for (var offset = 0; offset < allColumns.length; offset += 6) {
      final columns = [
        if (offset > 0) allColumns.first,
        ...allColumns.skip(offset).take(6)
      ];
      content.add(reportPdfTable(
          columns.map(_label).toList(),
          rows
              .map((r) => columns
                  .map((k) => r[k] == null ? 'Unavailable' : _number(r[k]))
                  .toList())
              .toList()));
    }
  }

  content.add(_title('Report overview'));
  content.add(_note(
      'Period: ${snapshot['start_date'] ?? 'Not specified'} to ${snapshot['end_date'] ?? 'Not specified'}\nPrepared for business ${snapshot['business_id'] ?? 'Not specified'} by ${snapshot['generated_by'] ?? 'Artic Sentinel'}\nValues reflect the saved report snapshot. Unavailable is not zero.'));
  final structured = reportMap(data['report_snapshot']);
  if (structured['version'] == 1) {
    final sections = reportRows(structured['sections']);
    for (final error in (structured['errors'] is List
        ? structured['errors'] as List
        : [])) content.add(_note('$error'));
    for (final sectionData in sections) {
      content.add(_title('${sectionData['title'] ?? 'Report section'}'));
      if (sectionData['note'] != null)
        content.add(_note('${sectionData['note']}'));
      if (sectionData['insights'] is List) {
        for (final insight in sectionData['insights'] as List) {
          content.add(_note('$insight'));
        }
      }
      final metrics = sectionData['metrics'];
      if (metrics is List && metrics.isNotEmpty)
        content.add(reportPdfTable(
            ['Measure', 'Recorded value'],
            metrics
                .whereType<List>()
                .map((e) => List<dynamic>.from(e))
                .toList()));
      for (final chart in reportRows(sectionData['charts'])) {
        final rows = reportRows(chart['rows']);
        final fields = reportRows(chart['fields']);
        if (charts)
          for (final field in fields) {
            for (var start = 0; start < rows.length; start += 31)
              content.add(reportPdfChart(
                  '${chart['title'] ?? 'Trend'} - ${field['name'] ?? field['key']}',
                  rows.sublist(start, math.min(start + 31, rows.length)),
                  valueKey: '${field['key']}',
                  labelKey: 'label',
                  unit: '${chart['unit'] ?? ''}',
                  bars: chart['type'] == 'bar'));
            if (rows.isEmpty)
              content.add(_note('${chart['title']}: no recorded values.'));
          }
        if (includeSourceData && rows.isNotEmpty) {
          content.add(_title('${chart['title']}: source buckets'));
          content.add(reportPdfTable(
            [
              'Period',
              ...fields.map((f) => '${f['name']} (${chart['unit'] ?? ''})')
            ],
            rows
                .map((r) => [
                      r['label'],
                      ...fields.map((f) => _number(r['${f['key']}']))
                    ])
                .toList(),
          ));
        }
      }
      for (final table in reportRows(sectionData['tables'])) {
        content.add(_title('${table['title'] ?? 'Records'}'));
        final rows = table['rows'];
        final heads = table['heads'];
        if (rows is List && heads is List)
          content.add(reportPdfTable(
              heads.map((e) => '$e').toList(),
              rows
                  .whereType<List>()
                  .map((e) => List<dynamic>.from(e))
                  .toList()));
      }
    }
  } else if (type == 'alerts_summary') {
    summary(reportMap(data['overall_statistics']));
    section('Daily alert activity', reportRows(data['daily_trend']),
        valueKey: 'total_alerts',
        bars: true,
        unit: 'alerts',
        sourceBuckets: true);
    section('Severity breakdown', reportRows(data['alerts_by_severity']),
        valueKey: 'count', labelKey: 'severity', bars: true, unit: 'alerts');
    section('Affected equipment', reportRows(data['alerts_by_device']));
    section('Alert categories', reportRows(data['alerts_by_type']));
    section('Recent active alerts', reportRows(data['recent_active_alerts']));
  } else if (type == 'maintenance_report' || type == 'maintenance_history') {
    summary(reportMap(data['overall_statistics']));
    section('Monthly service activity', reportRows(data['monthly_trend']),
        valueKey: 'count',
        labelKey: 'month',
        bars: true,
        unit: 'jobs',
        sourceBuckets: true);
    section(
        'Maintenance by equipment', reportRows(data['maintenance_by_device']),
        valueKey: 'maintenance_count',
        labelKey: 'device_name',
        bars: true,
        unit: 'jobs');
    section('Service types', reportRows(data['maintenance_by_type']));
    section('Priority breakdown', reportRows(data['maintenance_by_priority']));
    content.add(_title('Cost analysis'));
    summary(reportMap(data['cost_analysis']));
    content.add(_note(
        'Costs use the currency recorded by the service; no conversion or estimated charges are added.'));
    section('Overdue work', reportRows(data['overdue_maintenance']));
    section('Upcoming work', reportRows(data['upcoming_maintenance']));
    section('Completed work', reportRows(data['recent_completed']));
  } else {
    final devices = reportRows(data['devices']);
    content.add(_note(
        '${devices.length} device records in this snapshot. Charts show only available metrics; missing channels do not indicate zero consumption or a healthy sensor.'));
    if (devices.isEmpty)
      content.add(_note(
          'No device readings available. Choose another period or check the device connection.'));
    if (isIceProduction && devices.isNotEmpty) {
      content.add(_title('Production at a glance'));
      content.add(reportPdfTable(
        [
          'Ice machine',
          'Recorded readings',
          'Harvest cycles',
          'Estimated ice (kg)',
          'Saved kg / harvest'
        ],
        devices.map((d) {
          final production = iceReportProduction(reportMap(d['analytics']));
          return [
            d['device_name'] ?? d['device_id'],
            _number(production['total_readings']),
            _number(production['total_harvests']),
            _number(production['estimated_ice_kg']),
            _number(production['ice_kg_per_harvest'])
          ];
        }).toList(),
      ));
    }
    for (final device in devices) {
      content.add(_title(
          '${device['device_name'] ?? device['device_id'] ?? 'Equipment'}'));
      content.add(_note('Device ID: ${device['device_id'] ?? 'Unavailable'}'));
      if (device['data_error'] != null) {
        content.add(_note('${device['data_error']}'));
        continue;
      }
      final analytics = reportMap(device['analytics']);
      final reportedCounts = <double?>[
        reportNumber(analytics['total_readings']),
        reportNumber(
            reportMap(analytics['overall_statistics'])['total_readings']),
        reportNumber(reportMap(
            analytics['enhanced_temperature_analytics'])['total_readings']),
        for (final e
            in analytics.entries.where((e) => e.key.endsWith('_summary')))
          reportNumber(reportMap(e.value)['total_readings']),
      ].whereType<double>();
      if (reportedCounts.isNotEmpty && reportedCounts.every((n) => n == 0)) {
        content.add(_note(
            'No readings were recorded for this device in the selected period. Sensor defaults are not reported as measurements.'));
        continue;
      }
      if (analytics.isNotEmpty) {
        final metric = '${data['summary']?['metric'] ?? 'all'}';
        if (isIceProduction || analytics.containsKey('ice_machine_summary')) {
          final production = iceReportProduction(analytics);
          content.add(_title('Ice production summary'));
          summary(production);
          content.add(_note(
              'Harvest cycles are the server-recorded increments for the selected period. '
              'Estimated output uses the kilograms-per-harvest setting saved with this report across the entire period; '
              'it is not a weighed batch total or a history of calibration changes.'));
          if (production['ice_kg_per_harvest'] == null) {
            content.add(_note(
                'No kilograms-per-harvest setting was saved. Configure a measured batch weight in the ice machine settings to include output estimates in future reports.'));
          }
          if (metric == 'all' || metric == 'harvest') {
            final harvests = iceReportHarvestRows(analytics);
            section('Harvests by reporting interval', harvests,
                valueKey: 'harvest_count',
                unit: 'cycles',
                bars: true,
                sourceBuckets: true);
            if (production['ice_kg_per_harvest'] != null) {
              section('Estimated ice by reporting interval', harvests,
                  valueKey: 'estimated_ice_kg',
                  unit: 'kg',
                  bars: true,
                  sourceBuckets: true);
            }
          }
          for (final group in <String, Map<String, String>>{
            'temperature': {
              'hs_temp': 'High side temperature',
              'ls_temp': 'Low side temperature',
              'ice_temp': 'Ice temperature',
              'air_temp': 'Air temperature'
            },
            'water': {'water_level': 'Water level'},
            'amps': {'amps': 'Current draw'},
          }.entries) {
            if (metric != 'all' && metric != group.key) continue;
            final source = reportMap(analytics['${group.key}_analytics']);
            final labels =
                source['labels'] is List ? source['labels'] as List : const [];
            for (final field in group.value.entries) {
              final values = source[field.key] is List
                  ? source[field.key] as List
                  : const [];
              final rows = List<Map<String, dynamic>>.generate(
                  labels.length,
                  (i) => {
                        'date': labels[i],
                        field.key:
                            i < values.length ? reportNumber(values[i]) : null
                      });
              section(field.value, rows,
                  valueKey: field.key,
                  unit: group.key == 'temperature'
                      ? 'deg C'
                      : group.key == 'water'
                          ? '%'
                          : 'A',
                  sourceBuckets: true);
            }
          }
          continue;
        }
        var included = 0;
        for (final entry in analytics.entries) {
          final key = entry.key;
          final m = reportMap(entry.value);
          if (m.isEmpty) continue;
          if (key.endsWith('_summary')) {
            content.add(_title(_label(key)));
            summary(m);
            for (final stat in m.entries.where((e) => e.value is Map)) {
              content.add(_title(_label(stat.key)));
              summary(reportMap(stat.value));
            }
            if (m.containsKey('estimated_ice_kg'))
              content.add(_note(
                  'Ice output is an estimate using the kilograms-per-harvest setting saved with this report. Actual batch weights can vary.'));
          }
          if (!key.endsWith('_analytics')) continue;
          if (metric != 'all' &&
              !(key.contains(metric) ||
                  (metric == 'uptime' && key.contains('compressor')))) continue;
          final labels = m['labels'];
          if (labels is List) {
            final fields = m.entries
                .where((e) =>
                    e.key != 'labels' &&
                    e.value is List &&
                    (e.value as List).any((v) => reportNumber(v) != null))
                .map((e) => e.key)
                .toList();
            for (final field in fields) {
              final values = m[field] as List;
              final rows = List<Map<String, dynamic>>.generate(
                  labels.length,
                  (i) => {
                        'date': labels[i],
                        field:
                            i < values.length ? reportNumber(values[i]) : null
                      });
              included++;
              final unit = field.contains('temp')
                  ? 'deg C'
                  : field.contains('harvest')
                      ? 'cycles'
                      : field.contains('amps') || field.contains('current')
                          ? 'A'
                          : field.contains('percentage') ||
                                  field.contains('water_level') ||
                                  field.contains('duty')
                              ? '%'
                              : field.contains('power')
                                  ? 'kW'
                                  : '';
              section(_label(field), rows,
                  valueKey: field,
                  unit: unit,
                  bars: field.contains('count') || field.contains('harvest'),
                  sourceBuckets: true);
            }
          } else if (reportRows(m['daily_data']).isNotEmpty) {
            included++;
            content.add(_title(_label(key)));
            summary(m);
            final rows = reportRows(m['daily_data']);
            final keys = rows.expand((r) => r.keys).toSet().where((k) =>
                k != 'date' && rows.any((r) => reportNumber(r[k]) != null));
            for (final field in keys)
              section(_label(field), rows,
                  valueKey: field, sourceBuckets: true);
          }
        }
        for (final series in reportDailySeries(analytics, metric: metric)) {
          included++;
          section(series['title'] as String, reportRows(series['rows']),
              valueKey: series['key'] as String,
              unit: series['unit'] as String,
              bars: series['bars'] == true,
              sourceBuckets: true);
        }
        if (included == 0)
          content.add(_note(
              'No trend series were returned for the selected metric. Gas consumption is available from the cylinder report.'));
      } else if (type == 'temperature_analysis' ||
          type == 'temperature_analytics') {
        final count = reportNumber(device['total_readings']);
        if (count != null && count <= 0) {
          content.add(_note('No temperature readings in this period.'));
          continue;
        }
        summary(Map.fromEntries(device.entries.where((e) =>
            !['device_name', 'device_id', 'analytics'].contains(e.key))));
        section('Daily temperature', reportRows(device['daily_trends']),
            valueKey: 'average_temperature',
            unit: 'deg C',
            sourceBuckets: true);
        final sensors = reportMap(device['sensor_statistics']);
        for (final e in sensors.entries) {
          content.add(_title(_label(e.key)));
          summary(reportMap(e.value));
        }
      } else {
        summary(Map.fromEntries(device.entries.where((e) => ![
              'device_name',
              'device_id',
              'analytics',
              'data_error'
            ].contains(e.key))));
        for (final cfg in [
          ['daily_temperature_data', 'Temperature', 'avg_temperature', 'deg C'],
          ['daily_pressure_data', 'Pressure', 'avg_pressure', 'PSI'],
          ['daily_door_data', 'Door activity', 'open_count', 'opens'],
          ['daily_power_data', 'Power', 'total_power', 'kW'],
          ['daily_uptime_data', 'Compressor activity', 'uptime_percentage', '%']
        ]) {
          if (reportRows(device[cfg[0]]).isNotEmpty)
            section(cfg[1], reportRows(device[cfg[0]]),
                valueKey: cfg[2], unit: cfg[3], sourceBuckets: true);
        }
        if (device['data_error'] != null)
          content.add(_note('${device['data_error']}'));
        if (!device.keys.any((k) => k.startsWith('daily_')))
          content.add(_note(
              'This older snapshot has no saved daily series. Generate a new report to include trend graphs.'));
      }
    }
  }
  final pdf = pw.Document(
      title: name, author: 'Artic Sentinel', creator: 'Artic Sentinel');
  pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      maxPages: 500,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 32),
      header: (c) => pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.only(bottom: 14),
          margin: const pw.EdgeInsets.only(bottom: 8),
          decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _teal, width: 2))),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Artic Sentinel',
                    style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: _teal)),
                pw.SizedBox(height: 7),
                pw.Text(name,
                    style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: _navy)),
              ])),
      footer: (c) => pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                    'Artic Sentinel | ${_text(snapshot['generated_at'] ?? DateTime.now().toIso8601String()).split('T').first}',
                    style: const pw.TextStyle(fontSize: 8, color: _muted)),
                pw.Text('${c.pageNumber} / ${c.pagesCount}',
                    style: const pw.TextStyle(fontSize: 8, color: _muted)),
              ]),
      build: (_) => content));
  return pdf;
}
