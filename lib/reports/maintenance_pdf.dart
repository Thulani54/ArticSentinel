/// Maintenance exports built from the fetched records, never fabricated totals.
library;

import 'dart:typed_data';
import 'dart:math' as math;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _navy = PdfColor.fromInt(0xff222b45);
const _teal = PdfColor.fromInt(0xff138575);
const _muted = PdfColor.fromInt(0xff627583);
const _pale = PdfColor.fromInt(0xfff3f6f8);

double? maintenanceNumber(dynamic value) {
  final n = value == null ? null : double.tryParse(value.toString());
  return n != null && n.isFinite ? n : null;
}

String _text(dynamic v) => v == null || v.toString().trim().isEmpty
    ? 'Not recorded'
    : v is List
        ? v.map(_text).join('\n')
        : v.toString();
String _money(dynamic v) => maintenanceNumber(v) == null
    ? 'Not recorded'
    : 'R ${maintenanceNumber(v)!.toStringAsFixed(2)}';
String _date(dynamic v) {
  final date = DateTime.tryParse(v?.toString() ?? '');
  return date == null
      ? 'Not recorded'
      : DateFormat('dd MMM yyyy HH:mm').format(date.toLocal());
}

String _nested(Map row, String key, String child) => _text(row[key] is Map
    ? (row[key][child] ?? (child == 'full_name' ? row[key]['username'] : null))
    : row[key]);

Map<String, int> maintenanceCounts(List<dynamic> rows, String field) {
  final result = <String, int>{};
  for (final row in rows.whereType<Map>()) {
    final label = _text(row[field]).replaceAll('_', ' ');
    result[label] = (result[label] ?? 0) + 1;
  }
  return result;
}

DateTime? _dateValue(dynamic value) =>
    DateTime.tryParse(value?.toString() ?? '');
String _status(Map r) => (r['status'] ?? '').toString().toLowerCase().trim();
bool _isOpen(Map r) => const ['scheduled', 'in_progress', 'overdue', 'pending']
    .contains(_status(r));
bool _knownStatus(Map r) =>
    _isOpen(r) || const ['completed', 'cancelled'].contains(_status(r));
bool _assigned(Map r) {
  final value = r['assigned_to'];
  return value is Map
      ? [value['id'], value['full_name'], value['username']]
          .any((v) => v != null && v.toString().trim().isNotEmpty)
      : value != null && value.toString().trim().isNotEmpty;
}

List<Map> _items(Map r) => r['checklist_items'] is List
    ? (r['checklist_items'] as List).whereType<Map>().toList()
    : [];
String maintenanceFinding(Map row) => _text(row['text'] ?? row['description']);
String maintenanceSeverity(Map row) => row['is_critical'] == true
    ? 'Critical'
    : row['severity'] != null
        ? _text(row['severity'])
        : row['is_critical'] == false
            ? 'Not flagged critical'
            : 'Not recorded';

Map<String, dynamic> maintenanceInsights(
    List<dynamic> input, DateTime generatedAt) {
  final rows = input.whereType<Map>().toList();
  final open = rows.where(_isOpen).toList();
  final overdue = open
      .where(
          (r) => _dateValue(r['scheduled_date'])?.isBefore(generatedAt) == true)
      .toList();
  final paired = rows
      .where((r) =>
          maintenanceNumber(r['actual_cost']) != null &&
          maintenanceNumber(r['estimated_cost']) != null)
      .toList();
  final costRows =
      rows.where((r) => maintenanceNumber(r['actual_cost']) != null).toList();
  final supplied = rows.where((r) => r['checklist_items'] is List).toList();
  final items = supplied.expand(_items).toList();
  final ages = <String, int>{
    'Under 1 day': 0,
    '1-7 days': 0,
    '8-30 days': 0,
    '31+ days': 0
  };
  for (final r in overdue) {
    final days =
        generatedAt.difference(_dateValue(r['scheduled_date'])!).inDays;
    final key = days < 1
        ? 'Under 1 day'
        : days <= 7
            ? '1-7 days'
            : days <= 30
                ? '8-30 days'
                : '31+ days';
    ages[key] = ages[key]! + 1;
  }
  final equipment = <String, Map<String, dynamic>>{};
  for (final r in rows) {
    final device = r['device'];
    final label = _nested(r, 'device', 'name');
    final identity = device is Map
        ? device['id'] ?? device['device_id'] ?? label
        : device ?? label;
    final key = identity.toString();
    final value = equipment.putIfAbsent(
        key,
        () => {
              'label': device is Map && device['device_id'] != null
                  ? '$label (${device['device_id']})'
                  : device is Map && device['id'] != null
                      ? '$label (#${device['id']})'
                      : label,
              'count': 0
            });
    value['count'] = (value['count'] as int) + 1;
  }
  final workload = equipment.values.toList()
    ..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
  final chart = <String, num>{};
  for (final e in workload.take(8)) {
    chart[e['label']] = (chart[e['label']] ?? 0) + e['count'];
  }
  if (workload.length > 8) {
    chart['Other equipment'] =
        workload.skip(8).fold<int>(0, (s, e) => s + (e['count'] as int));
  }
  const priority = {
    'emergency': 0,
    'critical': 1,
    'high': 2,
    'normal': 3,
    'low': 4
  };
  final attention = rows
      .where((r) =>
          _isOpen(r) ||
          !_knownStatus(r) ||
          r['outcome'] == 'needs_follow_up' ||
          _items(r).any(
              (i) => i['is_critical'] == true && i['is_completed'] != true))
      .toList()
    ..sort((a, b) {
      final da = _dateValue(a['scheduled_date']),
          db = _dateValue(b['scheduled_date']);
      final oa = da?.isBefore(generatedAt) == true ? 1 : 0,
          ob = db?.isBefore(generatedAt) == true ? 1 : 0;
      if (oa != ob) return ob - oa;
      final pa = priority[a['priority']] ?? 5,
          pb = priority[b['priority']] ?? 5;
      if (pa != pb) return pa - pb;
      if (da == null) return db == null ? 0 : 1;
      return db == null ? -1 : da.compareTo(db);
    });
  return {
    'count': rows.length,
    'completed': rows.where((r) => _status(r) == 'completed').length,
    'cost': costRows.isEmpty
        ? null
        : costRows.fold<double>(
            0, (s, r) => s + maintenanceNumber(r['actual_cost'])!),
    'costCount': costRows.length,
    'open': open.length,
    'cancelled': rows.where((r) => _status(r) == 'cancelled').length,
    'unknownStatus': rows.where((r) => !_knownStatus(r)).length,
    'overdue': overdue.length,
    'unscheduledOpen':
        open.where((r) => _dateValue(r['scheduled_date']) == null).length,
    'unassigned': open.where((r) => !_assigned(r)).length,
    'urgentOpen': open
        .where((r) =>
            const ['high', 'critical', 'emergency'].contains(r['priority']))
        .length,
    'pairedCount': paired.length,
    'pairedEstimated': paired.fold<double>(
        0, (s, r) => s + maintenanceNumber(r['estimated_cost'])!),
    'pairedActual': paired.fold<double>(
        0, (s, r) => s + maintenanceNumber(r['actual_cost'])!),
    'estimatedCount': rows
        .where((r) => maintenanceNumber(r['estimated_cost']) != null)
        .length,
    'checklistRecordCount': supplied.length,
    'checklistCount': items.length,
    'checklistComplete': items.where((i) => i['is_completed'] == true).length,
    'criticalPending': items
        .where((i) => i['is_critical'] == true && i['is_completed'] != true)
        .length,
    'ages': ages,
    'equipmentChart': chart,
    'attention': attention
  };
}

String maintenanceAttentionReason(Map r, DateTime at) {
  final notes = <String>[];
  if (!_knownStatus(r)) notes.add('Confirm status');
  if (_isOpen(r) && _dateValue(r['scheduled_date'])?.isBefore(at) == true) {
    notes.add('Past scheduled time');
  }
  if (_isOpen(r) && _dateValue(r['scheduled_date']) == null) {
    notes.add('Schedule missing');
  }
  if (_isOpen(r) && !_assigned(r)) notes.add('Assign owner');
  final critical = _items(r)
      .where((i) => i['is_critical'] == true && i['is_completed'] != true)
      .length;
  if (critical > 0) notes.add('$critical critical checklist item(s) pending');
  if (r['outcome'] == 'needs_follow_up') notes.add('Follow-up recorded');
  return notes.isEmpty ? 'Track scheduled work' : notes.join('; ');
}

pw.Widget _heading(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 9),
    child: pw.Text(title,
        style: pw.TextStyle(
            fontSize: 15, fontWeight: pw.FontWeight.bold, color: _navy)));
pw.Widget _note(String text) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 6),
    child:
        pw.Text(text, style: const pw.TextStyle(fontSize: 9, color: _muted)));
pw.Widget _table(List<String> headers, List<List<String>> rows) => rows.isEmpty
    ? _note('No records in this section.')
    : pw.TableHelper.fromTextArray(
        headers: headers,
        columnWidths: headers.length == 6
            ? {
                0: const pw.FixedColumnWidth(89),
                1: const pw.FlexColumnWidth(1.2),
                2: const pw.FlexColumnWidth(1.1),
                3: const pw.FlexColumnWidth(1),
                4: const pw.FixedColumnWidth(69),
                5: const pw.FixedColumnWidth(78)
              }
            : null,
        data: rows,
        border: null,
        cellPadding: const pw.EdgeInsets.all(7),
        headerStyle: pw.TextStyle(
            color: PdfColors.white,
            fontWeight: pw.FontWeight.bold,
            fontSize: 9),
        headerDecoration: const pw.BoxDecoration(color: _navy),
        cellStyle: const pw.TextStyle(fontSize: 9, color: _navy),
        oddRowDecoration: const pw.BoxDecoration(color: _pale),
      );
pw.Widget _bars(Map<String, num> values,
    {bool money = false, double? scaleMax, PdfColor color = _teal}) {
  if (values.isEmpty) {
    return _note('No recorded values available for this chart.');
  }
  final maxValue = scaleMax ??
      values.values.fold<double>(0, (a, b) => math.max(a, b.toDouble()));
  return pw.Column(
      children: values.entries
          .map((entry) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 5),
                child: pw.Row(children: [
                  pw.SizedBox(
                      width: 155,
                      child: pw.Text(entry.key,
                          style: const pw.TextStyle(fontSize: 9))),
                  pw.SizedBox(
                      width: 220,
                      child: pw.Stack(children: [
                        pw.Container(height: 13, width: 220, color: _pale),
                        if (entry.value > 0 && maxValue > 0)
                          pw.Container(
                              height: 13,
                              width: 220 * entry.value / maxValue,
                              color: color),
                      ])),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                      child: pw.Text(
                          money
                              ? 'R ${entry.value.toStringAsFixed(2)}'
                              : '${entry.value}',
                          style: const pw.TextStyle(fontSize: 9))),
                ]),
              ))
          .toList());
}

Future<Uint8List> _document(String title, String subtitle,
    List<pw.Widget> content, DateTime generated) async {
  final pdf = pw.Document(title: title, author: 'Artic Sentinel');
  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(38),
    maxPages: 200,
    header: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 12),
        decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _teal, width: 2))),
        child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Artic Sentinel',
                  style: pw.TextStyle(
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                      color: _navy)),
              pw.Text('Maintenance intelligence',
                  style: const pw.TextStyle(fontSize: 9, color: _muted))
            ])),
    footer: (ctx) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10),
        child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                  'Generated ${DateFormat('dd MMM yyyy HH:mm').format(generated.toLocal())} | Times local',
                  style: const pw.TextStyle(fontSize: 8, color: _muted)),
              pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}',
                  style: const pw.TextStyle(fontSize: 8, color: _muted))
            ])),
    build: (_) => [
      pw.SizedBox(height: 18),
      pw.Text(title,
          style: pw.TextStyle(
              fontSize: 25, fontWeight: pw.FontWeight.bold, color: _navy)),
      _note(subtitle),
      ...content
    ],
  ));
  return pdf.save();
}

pw.Widget _activityChart(Map<String, int> dates) {
  if (dates.isEmpty) return _note('No scheduled dates recorded.');
  final entries = dates.entries.toList();
  final max = entries.fold<int>(1, (m, e) => math.max(m, e.value));
  final step = 465 / entries.length;
  final ticks = math.min(3, max);
  final axisMax = (max / ticks).ceil() * ticks;
  final svg = StringBuffer(
      '<svg xmlns="http://www.w3.org/2000/svg" width="520" height="175" viewBox="0 0 520 175">');
  for (var i = 0; i <= ticks; i++) {
    final y = 130 - 120 * i / ticks;
    svg.write(
        '<line x1="35" y1="$y" x2="500" y2="$y" stroke="#dce4e9" stroke-width="0.5"/><text x="27" y="${y + 3}" text-anchor="end" font-size="8" fill="#627583">${(axisMax * i / ticks).toInt().toString()}</text>');
  }
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i], h = 120 * e.value / axisMax, x = 35 + i * step;
    if (h > 0) {
      svg.write(
          '<rect x="${x + step * .18}" y="${130 - h}" width="${step * .64}" height="$h" fill="#138575"/>');
    }
    if (i % math.max(1, (entries.length / 6).ceil()) == 0 ||
        i == entries.length - 1) {
      svg.write(
          '<text x="${x + step / 2}" y="148" text-anchor="middle" font-size="8" fill="#627583">${e.key.substring(5)}</text>');
    }
  }
  svg.write('</svg>');
  return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
    pw.SvgImage(svg: svg.toString(), width: 520, height: 175),
    _note('Scheduled date (month-day) | Activity count'),
  ]);
}

pw.Widget _metrics(Map<String, String> values) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 8),
    child: pw.Row(
        children: values.entries
            .map((e) => pw.Expanded(
                child: pw.Container(
                    margin: const pw.EdgeInsets.only(right: 7),
                    padding: const pw.EdgeInsets.all(10),
                    color: _pale,
                    child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(e.value,
                              style: pw.TextStyle(
                                  fontSize: 22,
                                  fontWeight: pw.FontWeight.bold,
                                  color: _navy)),
                          pw.SizedBox(height: 8),
                          pw.Text(e.key,
                              style: const pw.TextStyle(
                                  fontSize: 9, color: _muted)),
                        ]))))
            .toList()));

Future<Uint8List> buildMonthlyMaintenancePdf(
    {required int year,
    required int month,
    required List<dynamic> records,
    DateTime? generatedAt}) {
  final generated = generatedAt ?? DateTime.now();
  final rows = records.whereType<Map>().toList();
  final s = maintenanceInsights(rows, generated);
  final dates = <String, int>{};
  for (final row in rows) {
    final d = _dateValue(row['scheduled_date'])?.toLocal();
    if (d != null) {
      final key = DateFormat('yyyy-MM-dd').format(d);
      dates[key] = (dates[key] ?? 0) + 1;
    }
  }
  final sortedDates = dates.keys.toList()..sort();
  final chart = s['equipmentChart'] as Map<String, num>;
  final maxEquipment =
      chart.values.fold<double>(0, (a, b) => math.max(a, b.toDouble()));
  final attention = s['attention'] as List<Map>;
  return _document(
      'Monthly maintenance review',
      DateFormat('MMMM yyyy').format(DateTime(year, month)),
      [
        _note('Status snapshot: ${_date(generated)}. Times are local.'),
        _heading('Service overview'),
        _metrics({
          'Activities': '${s['count']}',
          'Completed': '${s['completed']}',
          'Open': '${s['open']}',
          'Past scheduled': '${s['overdue']}'
        }),
        _note(rows.isEmpty
            ? 'No maintenance activities were returned for this month. Choose another month or schedule maintenance to start a service history.'
            : '${s['urgentOpen']} open high/critical/emergency jobs; ${s['unassigned']} open jobs without an assigned owner. ${s['cancelled']} cancelled; ${s['unknownStatus']} with unknown status.'),
        _note(
            'Open and past-scheduled counts use the export snapshot above, not month-end status. Only known open statuses are included. ${s['unscheduledOpen']} open jobs have no valid scheduled date.'),
        if (rows.isNotEmpty) ...[
          _heading('Work by status'),
          _bars(maintenanceCounts(rows, 'status')),
          _heading('Open work past its scheduled time'),
          _bars(s['ages'] as Map<String, int>,
              color: PdfColor.fromInt(0xffb05b1b)),
          _note(
              'Age measures elapsed time since the scheduled timestamp. It is not downtime, a missed SLA or proof that work was not performed.'),
          pw.NewPage(),
          _heading('Cost and documentation'),
          _table([
            'Recorded actual cost',
            'Cost coverage',
            'Checklist items complete'
          ], [
            [
              _money(s['cost']),
              '${s['costCount']} / ${s['count']} activities',
              s['checklistCount'] > 0
                  ? '${s['checklistComplete']} / ${s['checklistCount']}'
                  : 'No items supplied'
            ]
          ]),
          _note(
              'Estimated cost supplied on ${s['estimatedCount']} activities. Checklist data supplied on ${s['checklistRecordCount']} of ${s['count']}; ${s['criticalPending']} critical items remain unchecked in supplied lists. Missing data is not treated as zero.'),
          _heading('Comparable cost variance'),
          _bars(
              s['pairedCount'] > 0
                  ? {
                      'Matched estimates': s['pairedEstimated'] as num,
                      'Matched actuals': s['pairedActual'] as num
                    }
                  : {},
              money: true),
          _note(s['pairedCount'] > 0
              ? '${s['pairedCount']} activities have both costs recorded. Variance: ${_money(s['pairedActual'] - s['pairedEstimated'])}${s['pairedEstimated'] == 0 ? '; percentage unavailable for zero estimate.' : ' (${((s['pairedActual'] - s['pairedEstimated']) / (s['pairedEstimated'] as num).abs() * 100).toStringAsFixed(1)}%).'}'
              : 'No activities have both estimated and actual cost. A comparable variance cannot yet be calculated.'),
          _heading('Work by priority'),
          _bars(maintenanceCounts(rows, 'priority')),
          pw.NewPage(),
          _heading('Equipment workload'),
          ...chart.entries
              .map((e) => _bars({e.key: e.value}, scaleMax: maxEquipment)),
          _note(
              'Activities per equipment item; top eight shown individually. Workload counts do not measure reliability or failure rates.'),
          _heading('Scheduled activity'),
          _activityChart({for (final d in sortedDates) d: dates[d]!}),
          _note(
              'Counts by scheduled date; missing dates excluded. This is not a completion timeline.'),
          pw.NewPage(),
          _heading('Attention register'),
          _note(
              'Open work, unknown statuses, recorded follow-ups and unchecked critical checklist items. Past-scheduled work is listed first, then priority; these are review prompts, not automatic equipment actions.'),
          _table(
              [
                'Record / equipment',
                'Scheduled / priority',
                'Owner',
                'Attention'
              ],
              attention
                  .map((r) => [
                        '#${_text(r['id'])}\n${_nested(r, 'device', 'name')}',
                        '${_date(r['scheduled_date'])}\n${_text(r['priority'])}',
                        _nested(r, 'assigned_to', 'full_name'),
                        maintenanceAttentionReason(r, generated)
                      ])
                  .toList()),
          pw.NewPage(),
          _heading('Complete activity register'),
          _table(
              [
                'Scheduled',
                'Equipment / record',
                'Work type',
                'Owner',
                'Status',
                'Actual cost (ZAR)'
              ],
              rows
                  .map((r) => [
                        _date(r['scheduled_date']),
                        '${_nested(r, 'device', 'name')}\n#${_text(r['id'])}',
                        _nested(r, 'maintenance_type', 'name'),
                        _nested(
                            r,
                            r['performed_by'] != null
                                ? 'performed_by'
                                : 'assigned_to',
                            'full_name'),
                        _text(r['status_display'] ?? r['status']),
                        _money(r['actual_cost'])
                      ])
                  .toList()),
        ],
        _note(
            'Coverage: ${rows.length} returned activities. The report describes this dataset; it does not establish complete company-wide history, asset uptime or certification.'),
      ],
      generated);
}

Future<Uint8List> buildMaintenanceActivityPdf(
    {required Map<String, dynamic> record,
    required List<dynamic> observations,
    DateTime? generatedAt}) {
  final generated = generatedAt ?? DateTime.now();
  final items = _items(record),
      findings = observations.whereType<Map>().toList();
  final completed = items.where((i) => i['is_completed'] == true).length;
  final critical = findings
      .where((o) => maintenanceSeverity(o).toLowerCase() == 'critical')
      .length;
  final estimated = maintenanceNumber(record['estimated_cost']),
      actual = maintenanceNumber(record['actual_cost']);
  final notes = <String, dynamic>{
    'Work description': record['work_description'] ?? record['description'],
    'Work performed': record['work_performed'],
    'Issues found': record['issues_found'],
    'Resolution': record['resolution_notes'],
    'Outcome': record['outcome'],
    'Recommendations': record['recommendations'],
    'Notes': record['notes'],
    'Parts used': record['parts_used'],
    'Materials used': record['materials_used'],
    'Safety precautions': record['safety_precautions'],
    'Compliance notes': record['compliance_notes'],
    'External contractor': record['external_contractor'],
    'Contractor contact': record['contractor_contact']
  };
  String count(dynamic v) => v is List ? '${v.length}' : 'Not supplied';
  final evidenceRows = findings.where((o) => o['images'] is List).toList();
  return _document(
      'Maintenance activity',
      '${_nested(record, 'device', 'name')} | Record ${_text(record['id'])}',
      [
        _note('Status snapshot: ${_date(generated)}. Times are local.'),
        _heading('Service summary'),
        _metrics({
          'Checklist complete':
              items.isEmpty ? 'N/A' : '$completed/${items.length}',
          'Observations': '${findings.length}',
          'Critical findings': '$critical'
        }),
        _note(
            'Status: ${_text(record['status_display'] ?? record['status'])}. Priority: ${_text(record['priority'])}.'),
        if (_isOpen(record) ||
            !_knownStatus(record) ||
            record['outcome'] == 'needs_follow_up' ||
            items.any(
                (i) => i['is_critical'] == true && i['is_completed'] != true))
          _note(maintenanceAttentionReason(record, generated)),
        _heading('Work order'),
        _table([
          'Field',
          'Recorded value'
        ], [
          ['Equipment ID', _nested(record, 'device', 'device_id')],
          ['Location', _nested(record, 'device', 'location')],
          ['Type', _nested(record, 'maintenance_type', 'name')],
          ['Assigned to', _nested(record, 'assigned_to', 'full_name')],
          ['Performed by', _nested(record, 'performed_by', 'full_name')],
          ['Scheduled', _date(record['scheduled_date'])],
          ['Started', _date(record['actual_start_date'])],
          ['Completed', _date(record['actual_end_date'])],
          ['Duration (hours)', _text(record['actual_duration_hours'])],
          [
            'Next maintenance',
            _date(record['next_maintenance_date'] ??
                record['next_scheduled_date'])
          ],
        ]),
        pw.NewPage(),
        _heading('Cost comparison (ZAR)'),
        _bars({
          if (estimated != null) 'Estimated': estimated,
          if (actual != null) 'Actual': actual
        }, money: true),
        _note(estimated == null || actual == null
            ? 'Variance unavailable until estimated and actual costs are recorded.'
            : 'Variance: ${_money(actual - estimated)}${estimated == 0 ? ' (percentage unavailable for a zero estimate)' : ' (${((actual - estimated) / estimated.abs() * 100).toStringAsFixed(1)}%)'}.'),
        _heading('Checklist completion'),
        _bars(items.isEmpty
            ? {}
            : {'Completed': completed, 'Pending': items.length - completed}),
        _table(
            ['Checklist item', 'Status / importance', 'Notes'],
            items
                .map((i) => [
                      _text(i['description'] ??
                          i['item_description'] ??
                          i['item']),
                      '${i['is_completed'] == true ? 'Completed' : 'Pending'}${i['is_critical'] == true ? ' / Critical' : ''}',
                      _text(i['notes'])
                    ])
                .toList()),
        _heading('Findings'),
        _bars(
            maintenanceCounts(
                findings.map((o) => {'level': maintenanceSeverity(o)}).toList(),
                'level'),
            color: PdfColor.fromInt(0xffb05b1b)),
        _table(
            ['Category / recorded', 'Classification', 'Observation'],
            findings
                .map((o) => [
                      '${_text(o['category'])}\n${_date(o['created_at'])}',
                      maintenanceSeverity(o),
                      maintenanceFinding(o)
                    ])
                .toList()),
        _heading('Evidence inventory'),
        _table([
          'Evidence',
          'Available in record'
        ], [
          ['Before photos', '${count(record['before_photos'])}'],
          ['After photos', '${count(record['after_photos'])}'],
          [
            'Observation attachments',
            '${evidenceRows.fold<int>(0, (n, o) => n + (o['images'] as List).length)} attachments; lists supplied for ${evidenceRows.length}/${findings.length} observations'
          ]
        ]),
        _note(
            'Attachment counts describe the returned record. Images remain in the maintenance record; their presence does not verify the work.'),
        for (final e in notes.entries)
          if (e.value != null && e.value.toString().trim().isNotEmpty) ...[
            _heading(e.key),
            pw.Text(_text(e.value),
                style: const pw.TextStyle(fontSize: 10, lineSpacing: 3))
          ],
        _note(
            'Recorded maintenance information only. This report does not certify equipment safety or compliance.'),
      ],
      generated);
}
