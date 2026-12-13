/// PDF/CSV export for the gas dashboard. Delivery mirrors the app's own
/// reports screen: browser download on web (universal_html anchor), share
/// sheet via `printing` for PDF on mobile, saved file + snackbar for CSV.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:universal_html/html.dart' as html;

import 'gas_core.dart';
import 'gas_theme.dart';

enum GasReportFormat { pdf, csv }

class GasReportInput {
  const GasReportInput({
    required this.deviceName,
    required this.deviceId,
    required this.spec,
    required this.points,
    required this.rangeDays,
    required this.pricePerKg,
    required this.levelPct,
    required this.netKg,
    this.readings = const [],
  });

  final String deviceName;
  final String deviceId;
  final GasSpec spec;

  /// Daily points for the chosen range.
  final List<DayPoint> points;
  final int rangeDays;
  final double pricePerKg;
  final double levelPct;
  final double netKg;

  /// Actual selected readings, used only for the remaining-weight chart.
  final List<GasReading> readings;
}

/// Builds and delivers the report. [context] is only used for the mobile
/// "saved to …" snackbar; safe to omit on web.
Future<void> downloadGasReport({
  required GasReportInput input,
  required GasReportFormat format,
  BuildContext? context,
}) async {
  final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
  final safeId = input.deviceId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  final name =
      'gas-report-$safeId-$stamp.${format == GasReportFormat.pdf ? 'pdf' : 'csv'}';

  if (format == GasReportFormat.pdf) {
    final bytes = await buildGasReportPdf(input);
    if (kIsWeb) {
      _downloadBytes(bytes, name, 'application/pdf');
    } else {
      await Printing.sharePdf(bytes: bytes, filename: name);
    }
    return;
  }

  final csv = _buildCsv(input);
  if (kIsWeb) {
    _downloadBytes(utf8.encode(csv), name, 'text/csv');
    return;
  }

  // Mobile/desktop: save to the user's downloads (or documents) and tell
  // them where it went.
  Directory? dir;
  if (Platform.isAndroid) {
    dir = await getExternalStorageDirectory();
  } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    dir = await getDownloadsDirectory();
  }
  dir ??= await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$name');
  await file.writeAsString(csv);
  if (context != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('CSV saved to ${file.path}'),
        backgroundColor: GasPalette.good,
      ),
    );
  }
}

void _downloadBytes(List<int> bytes, String name, String mime) {
  final blob = html.Blob([bytes], mime);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement()
    ..href = url
    ..download = name
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  html.document.body?.children.remove(anchor);
  html.Url.revokeObjectUrl(url);
}

String _buildCsv(GasReportInput input) {
  final df = DateFormat('yyyy-MM-dd');
  final rows = <List<dynamic>>[
    ['Gas Cylinder Report', input.deviceName, input.deviceId],
    [
      'Range',
      '${input.rangeDays} days',
      'Price/kg',
      money(input.pricePerKg),
    ],
    [
      'Level now',
      '${input.levelPct.toStringAsFixed(0)}%',
      'Gas now',
      kg1(input.netKg),
    ],
    [],
    ['Date', 'Usage (kg)', 'Cost ($kCurrency)'],
    for (final p in input.points)
      [df.format(p.day), p.kg.toStringAsFixed(2), p.cost.toStringAsFixed(2)],
  ];
  return const ListToCsvConverter().convert(rows);
}

const _reportNavy = PdfColor.fromInt(0xFF222B45);
const _reportMuted = PdfColor.fromInt(0xFF607181);

/// Analytics derived only from supplied daily estimates. A recorded day is not
/// a guarantee of continuous telemetry; today is always excluded from the prior
/// recorded-day average. Missing days never become zeroes.
class GasReportAnalysis {
  GasReportAnalysis(GasReportInput input, DateTime generated)
      : days = math.max(1, input.rangeDays),
        end = generated,
        start = DateTime(generated.year, generated.month, generated.day)
            .subtract(Duration(days: math.max(1, input.rangeDays) - 1)) {
    points = input.points
        .where((p) =>
            p.kg.isFinite &&
            p.cost.isFinite &&
            !p.day.isBefore(start) &&
            !p.day.isAfter(end))
        .toList()
      ..sort((a, b) => a.day.compareTo(b.day));
    totalKg = points.fold<double>(0, (sum, p) => sum + p.kg);
    totalCost = points.fold<double>(0, (sum, p) => sum + p.cost);
    final recorded = points.map((p) => _dayNumber(p.day)).toSet();
    recordedDays = recorded.length;
    final prior =
        points.where((p) => _dayNumber(p.day) < _dayNumber(end)).toList();
    priorDayCount = prior.map((p) => _dayNumber(p.day)).toSet().length;
    average = recordedDays > 0 ? totalKg / recordedDays : null;
    priorAverage = priorDayCount > 0
        ? prior.fold<double>(0, (sum, p) => sum + p.kg) / priorDayCount
        : null;
    coverage = List.generate(days, (i) {
      final at = DateTime(start.year, start.month, start.day + i);
      return (
        at,
        recorded.contains(_dayNumber(at)),
        _dayNumber(at) == _dayNumber(end)
      );
    });
    var running = 0.0;
    cumulative = [];
    var segment = <(DateTime, double)>[];
    runningTotals = [];
    for (final p in points) {
      running += p.kg;
      runningTotals.add(running);
      if (segment.isNotEmpty &&
          _dayNumber(p.day) - _dayNumber(segment.last.$1) > 1) {
        cumulative.add(segment);
        segment = [];
      }
      segment.add((p.day, running));
    }
    if (segment.isNotEmpty) cumulative.add(segment);
    topDays = points.where((p) => p.kg > 0).toList()
      ..sort((a, b) {
        final order = b.kg.compareTo(a.kg);
        return order == 0 ? a.day.compareTo(b.day) : order;
      });
    topDays = topDays.take(3).toList();
  }
  final int days;
  final DateTime start, end;
  late final List<DayPoint> points;
  late final double totalKg, totalCost;
  late final int recordedDays, priorDayCount;
  late final double? average, priorAverage;
  late final List<(DateTime, bool, bool)> coverage;
  late final List<List<(DateTime, double)>> cumulative;
  late final List<double> runningTotals;
  late List<DayPoint> topDays;
  int get missingDays => days - recordedDays;
  double get coveragePercent => recordedDays / days * 100;
}

int _dayNumber(DateTime at) =>
    DateTime.utc(at.year, at.month, at.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// Pure PDF builder, separate from platform download/share delivery.
Future<Uint8List> buildGasReportPdf(GasReportInput input,
        {DateTime? now}) =>
    buildGasCylindersPdf([input], now: now);

/// One PDF for several cylinders: a comparison page (when there is more than
/// one) followed by each cylinder's own report pages.
Future<Uint8List> buildGasCylindersPdf(List<GasReportInput> inputs,
    {DateTime? now}) async {
  final generated = now ?? DateTime.now();
  final doc = pw.Document(
      title: inputs.length == 1
          ? 'Gas monitoring report - ${inputs.first.deviceName}'
          : 'Gas cylinders report',
      author: 'Artic Sentinel');
  if (inputs.length > 1) doc.addPage(_gasSummaryPage(inputs, generated));
  for (final input in inputs) {
    doc.addPage(_gasCylinderPage(input, generated));
  }
  return doc.save();
}

pw.Widget _gasFooter(pw.Context ctx) => pw.Container(
    padding: const pw.EdgeInsets.only(top: 10),
    decoration: const pw.BoxDecoration(
        border: pw.Border(
            top: pw.BorderSide(color: PdfColor.fromInt(0xFFDBE3E8), width: .5))),
    child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Artic Sentinel | Gas monitoring',
              style: const pw.TextStyle(fontSize: 8, color: _reportMuted)),
          pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: _reportMuted))
        ]));

/// Comparison of every cylinder in the report for the same period.
pw.MultiPage _gasSummaryPage(List<GasReportInput> inputs, DateTime generated) {
  final df = DateFormat('dd MMM yyyy');
  final rows = [for (final i in inputs) (i, GasReportAnalysis(i, generated))];
  final start = rows.first.$2.start;
  final totalKg = rows.fold<double>(0, (a, r) => a + r.$2.totalKg);
  final totalCost = rows.fold<double>(0, (a, r) => a + r.$2.totalCost);
  final most = [...rows]..sort((a, b) => b.$2.totalKg.compareTo(a.$2.totalKg));
  pw.Widget text(String t,
          {double size = 10, bool bold = false, PdfColor? color}) =>
      pw.Text(t,
          style: pw.TextStyle(
              fontSize: size,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color ?? _reportNavy));
  pw.Widget metric(String label, String value) => pw.Expanded(
      child: pw.Container(
          margin: const pw.EdgeInsets.only(right: 8),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFF4F7F9),
              borderRadius: pw.BorderRadius.circular(5)),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                text(label, size: 8, color: _reportMuted),
                pw.SizedBox(height: 8),
                text(value, size: 14, bold: true),
              ])));
  final maxKg = rows.fold<double>(0.001, (a, r) => math.max(a, r.$2.totalKg));
  return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      footer: _gasFooter,
      build: (ctx) => [
            pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(14),
                color: _reportNavy,
                child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      text('Artic Sentinel',
                          size: 10, bold: true, color: PdfColors.white),
                      pw.SizedBox(height: 10),
                      text('Gas cylinders report',
                          size: 21, bold: true, color: PdfColors.white),
                      pw.SizedBox(height: 8),
                      text('${inputs.length} cylinders',
                          size: 10, color: PdfColors.white),
                      pw.SizedBox(height: 8),
                      text('${df.format(start)} - ${df.format(generated)}',
                          size: 9, color: PdfColors.white),
                    ])),
            pw.SizedBox(height: 18),
            pw.Row(children: [
              metric('Gas used', '${totalKg.toStringAsFixed(2)} kg'),
              metric('Gas cost', 'R${totalCost.toStringAsFixed(2)}'),
              metric('Most used',
                  totalKg > 0 ? most.first.$1.deviceName : 'No use measured'),
            ]),
            pw.SizedBox(height: 10),
            text(
                'Gas used is measured from scale readings: weight drops added up per day, '
                'not counting refills or gaps over 48 hours. Days without readings are not counted as zero use.',
                size: 8,
                color: _reportMuted),
            pw.SizedBox(height: 18),
            text('Gas used by cylinder', size: 12, bold: true),
            pw.SizedBox(height: 10),
            for (final r in rows)
              pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 6),
                  child: pw.Row(children: [
                    pw.SizedBox(
                        width: 130,
                        child: text(r.$1.deviceName, size: 9)),
                    pw.Container(
                        width: math.max(1, 260 * r.$2.totalKg / maxKg),
                        height: 12,
                        color: const PdfColor.fromInt(0xFF2A78D6)),
                    pw.SizedBox(width: 8),
                    text('${r.$2.totalKg.toStringAsFixed(2)} kg',
                        size: 9, bold: true),
                  ])),
            pw.SizedBox(height: 18),
            pw.TableHelper.fromTextArray(
                headers: [
                  'Cylinder',
                  'Gas used (kg)',
                  'Cost (R)',
                  'Days with use',
                  'Remaining (kg)',
                  'Level (%)'
                ],
                data: [
                  for (final r in rows)
                    [
                      r.$1.deviceName,
                      r.$2.totalKg.toStringAsFixed(2),
                      r.$2.totalCost.toStringAsFixed(2),
                      '${r.$2.recordedDays} of ${r.$2.days}',
                      r.$1.netKg.toStringAsFixed(1),
                      r.$1.levelPct.round().toString(),
                    ]
                ],
                headerStyle: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: _reportNavy),
                cellStyle: const pw.TextStyle(fontSize: 8),
                oddRowDecoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFF6F8FA))),
          ]);
}

/// One cylinder's report pages.
pw.MultiPage _gasCylinderPage(GasReportInput input, DateTime generated) {
  final analysis = GasReportAnalysis(input, generated);
  final start = analysis.start;
  final points = analysis.points;
  final readings = input.readings
      .where((r) =>
          r.weightKg.isFinite &&
          !r.at.isBefore(start) &&
          !r.at.isAfter(generated))
      .toList()
    ..sort((a, b) => a.at.compareTo(b.at));
  final totalKg = analysis.totalKg;
  final totalCost = analysis.totalCost;
  DayPoint? peak;
  for (final p in points) {
    if (peak == null || p.kg > peak.kg) peak = p;
  }
  final segments = <List<(DateTime, double)>>[];
  var segment = <(DateTime, double)>[];
  GasReading? previous;
  var refills = 0;
  var longGaps = 0;
  for (final r in readings) {
    if (previous != null) {
      final gap = r.at.difference(previous.at) > const Duration(hours: 48);
      final refill = r.weightKg - previous.weightKg > kGasRefillRiseKg;
      if (gap || refill) {
        if (segment.isNotEmpty) segments.add(segment);
        segment = [];
        if (gap) longGaps++;
        if (refill && !gap) refills++;
      }
    }
    segment.add(
        (r.at, netGasKg(currentKg: r.weightKg, tareKg: input.spec.tareKg)));
    previous = r;
  }
  if (segment.isNotEmpty) segments.add(segment);
  final df = DateFormat('dd MMM yyyy');
  String fixed(double n, [String suffix = '']) =>
      n.isFinite ? '${n.toStringAsFixed(2)}$suffix' : 'Unavailable';
  pw.Widget text(String t,
          {double size = 10,
          bool bold = false,
          PdfColor color = _reportNavy}) =>
      pw.Text(t,
          style: pw.TextStyle(
              fontSize: size,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color));
  pw.Widget heading(String title, String subtitle) =>
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        text(title, size: 14, bold: true),
        pw.SizedBox(height: 4),
        text(subtitle, size: 8, color: _reportMuted),
        pw.SizedBox(height: 12),
      ]);
  pw.Widget metric(String label, String value, String note) => pw.Expanded(
      child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          height: 76,
          decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFF4F7F9),
              borderRadius: pw.BorderRadius.circular(5)),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                text(label, size: 8, color: _reportMuted),
                pw.SizedBox(height: 10),
                text(value, size: 14, bold: true),
                pw.Spacer(),
                text(note, size: 7, color: _reportMuted)
              ])));
  pw.Widget chart(List<List<(DateTime, double)>> values, {bool bars = false}) {
    const width = 440.0, height = 104.0;
    final flat = values.expand((s) => s).toList();
    final maxValue = flat.fold<double>(1, (a, p) => math.max(a, p.$2));
    final span = math.max(const Duration(days: 1).inMilliseconds,
        generated.difference(start).inMilliseconds);
    double x(DateTime t) => (t.difference(start).inMilliseconds / span * width)
        .clamp(0, width)
        .toDouble();
    double y(double n) => height - n / maxValue * height;
    final svg = StringBuffer(
        '<svg xmlns="http://www.w3.org/2000/svg" width="440" height="108" viewBox="0 0 440 108">');
    for (var i = 0; i <= 4; i++) {
      final yy = i * height / 4;
      svg.write('<path d="M0 $yy H440" stroke="#E2E8ED" stroke-width="0.5"/>');
    }
    for (final s in values) {
      if (bars) {
        final bw = math.max(
            1, math.min(16, width / math.max(input.rangeDays, 1) * .7));
        for (final p in s) {
          final bx = math.min(x(p.$1), width - bw);
          if (p.$2 == 0) {
            svg.write(
                '<circle cx="${bx + bw / 2}" cy="$height" r="1.5" fill="#138575"/>');
          } else {
            svg.write(
                '<rect x="$bx" y="${y(p.$2)}" width="$bw" height="${height - y(p.$2)}" fill="#138575"/>');
          }
        }
      } else {
        if (s.length > 1) {
          svg.write(
              '<polyline points="${s.map((p) => '${x(p.$1)},${y(p.$2)}').join(' ')}" fill="none" stroke="#138575" stroke-width="1.6"/>');
        }
        if (s.length < 30) {
          for (final p in s) {
            svg.write(
                '<circle cx="${x(p.$1)}" cy="${y(p.$2)}" r="1.7" fill="#138575"/>');
          }
        }
      }
    }
    svg.write('</svg>');
    return pw.Column(children: [
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(
            width: 28,
            height: 108,
            child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (var i = 4; i >= 0; i--)
                    text(
                        (maxValue * i / 4)
                            .toStringAsFixed(maxValue < 10 ? 1 : 0),
                        size: 7,
                        color: _reportMuted)
                ])),
        pw.Expanded(
            child: pw.Stack(children: [
          pw.SvgImage(svg: svg.toString(), height: 108, width: 440),
          if (flat.isEmpty)
            pw.Positioned(
                top: 45,
                left: 68,
                child: text('No readings available for this period',
                    size: 10, color: _reportMuted))
        ]))
      ]),
      pw.SizedBox(height: 6),
      pw.Padding(
          padding: const pw.EdgeInsets.only(left: 28),
          child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                text(df.format(start), size: 8, color: _reportMuted),
                text(df.format(generated), size: 8, color: _reportMuted)
              ])),
    ]);
  }

  return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      footer: _gasFooter,
      build: (ctx) => [
            pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(14),
                color: _reportNavy,
                child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      text('Artic Sentinel',
                          size: 10, bold: true, color: PdfColors.white),
                      pw.SizedBox(height: 10),
                      text('Gas monitoring report',
                          size: 21, bold: true, color: PdfColors.white),
                      pw.SizedBox(height: 8),
                      text('${input.deviceName} / ${input.deviceId}',
                          size: 10, color: PdfColors.white),
                      pw.SizedBox(height: 8),
                      text('${df.format(start)} - ${df.format(generated)}',
                          size: 9, color: PdfColors.white),
                    ])),
            pw.SizedBox(height: 18),
            pw.Row(children: [
              metric(
                  'Consumption',
                  points.isEmpty ? 'Unavailable' : fixed(totalKg, ' kg'),
                  'Selected period'),
              pw.SizedBox(width: 8),
              metric(
                  'Estimated cost',
                  points.isEmpty ? 'Unavailable' : 'R${fixed(totalCost)}',
                  'At R${fixed(input.pricePerKg)}/kg'),
              pw.SizedBox(width: 8),
              metric(
                  'Gas remaining',
                  readings.isEmpty
                      ? 'Unavailable'
                      : fixed(
                          netGasKg(
                              currentKg: readings.last.weightKg,
                              tareKg: input.spec.tareKg),
                          ' kg'),
                  'Last selected reading'),
              pw.SizedBox(width: 8),
              metric(
                  'Recorded-day avg.',
                  analysis.average == null
                      ? 'Unavailable'
                      : fixed(analysis.average!, ' kg'),
                  analysis.recordedDays > 0
                      ? 'Total / ${analysis.recordedDays} recorded days'
                      : 'No recorded days')
            ]),
            pw.SizedBox(height: 12),
            text(
                'Estimates available: ${analysis.recordedDays} of ${analysis.days} days. Today is a partial day.',
                size: 8,
                color: _reportMuted),
            pw.SizedBox(height: 5),
            text(
                readings.isEmpty
                    ? 'No latest reading available.'
                    : 'Last selected reading: ${DateFormat('dd MMM yyyy HH:mm').format(readings.last.at)}',
                size: 8,
                color: _reportMuted),
            pw.SizedBox(height: 22),
            heading('Daily gas consumption',
                'kg per day. Missing dates are not treated as zero consumption.'),
            chart([points.map((p) => (p.day, p.kg)).toList()], bars: true),
            pw.SizedBox(height: 24),
            heading('Gas remaining over time',
                'Net kg, excluding tare. Lines break at refills and gaps longer than 48 hours.'),
            chart(segments),
            pw.SizedBox(height: 24),
            heading('Reading this report',
                'Estimates use the same consumption series as the dashboard.'),
            text(
                'Small weight fluctuations cancel within each daily segment. Refills restart the baseline; long offline gaps remain unmeasured. Temperature drift and calibration can affect the estimate. Costs use the configured price and are not invoices.',
                size: 9,
                color: _reportMuted),
            pw.SizedBox(height: 8),
            if (peak != null)
              text(
                  'Peak day: ${df.format(peak.day)} / ${fixed(peak.kg, ' kg')}    Possible refill rises: $refills',
                  size: 9,
                  bold: true),
            if (points.isNotEmpty) ...[
              pw.NewPage(),
              heading('Consumption analysis',
                  '${input.deviceName} / ${input.deviceId} / ${df.format(start)} - ${df.format(generated)}'),
              pw.SizedBox(height: 12),
              pw.Row(children: [
                metric(
                    'Prior recorded-day average',
                    analysis.priorAverage == null
                        ? 'Unavailable'
                        : fixed(analysis.priorAverage!, ' kg'),
                    '${analysis.priorDayCount} recorded days, excluding today'),
                pw.SizedBox(width: 8),
                metric(
                    'Days with estimates',
                    '${analysis.recordedDays} / ${analysis.days}',
                    '${analysis.coveragePercent.toStringAsFixed(0)}% of selected dates'),
                pw.SizedBox(width: 8),
                metric('Days without estimates', '${analysis.missingDays}',
                    'No usage inferred for missing days'),
              ]),
              pw.SizedBox(height: 24),
              heading('Daily estimate availability',
                  'Availability describes daily estimates, not continuous sensor uptime.'),
              pw.SvgImage(
                  svg:
                      '<svg xmlns="http://www.w3.org/2000/svg" width="515" height="17" viewBox="0 0 515 17">${analysis.coverage.asMap().entries.map((e) {
                    final w = 515 / analysis.days;
                    final c = e.value.$2
                        ? (e.value.$3 ? '#C9892A' : '#138575')
                        : '#E6EBEF';
                    return '<rect x="${e.key * w}" y="0" width="${math.max(.2, w - math.min(2, w * .15))}" height="17" fill="$c"/>';
                  }).join()}</svg>',
                  height: 17),
              pw.SizedBox(height: 8),
              pw.Row(children: [
                text('Recorded day',
                    size: 8, color: const PdfColor.fromInt(0xFF138575)),
                pw.SizedBox(width: 28),
                text('Today: partial day',
                    size: 8, color: const PdfColor.fromInt(0xFF9F6715)),
                pw.SizedBox(width: 28),
                text('No estimate', size: 8, color: _reportMuted),
              ]),
              pw.SizedBox(height: 26),
              heading('Cumulative recorded consumption',
                  'kg from available daily estimates. Breaks mark dates without estimates.'),
              chart(analysis.cumulative),
              pw.SizedBox(height: 26),
              heading('Highest recorded days',
                  'A partial day can appear here; no unmeasured consumption is added.'),
              pw.TableHelper.fromTextArray(
                border: null,
                headers: [
                  'Date',
                  'Usage (kg)',
                  'Cost (R)',
                  'Share of recorded use'
                ],
                data: analysis.topDays.isEmpty
                    ? [
                        ['All recorded days show zero use', '0.00', '0.00', '-']
                      ]
                    : [
                        for (final p in analysis.topDays)
                          [
                            '${df.format(p.day)}${_dayNumber(p.day) == _dayNumber(generated) ? ' (partial)' : ''}',
                            fixed(p.kg),
                            fixed(p.cost),
                            '${(p.kg / totalKg * 100).toStringAsFixed(1)}%'
                          ]
                      ],
                headerStyle: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: _reportNavy),
                cellStyle: const pw.TextStyle(fontSize: 8, color: _reportNavy),
                cellPadding: const pw.EdgeInsets.all(7),
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.centerRight,
                  2: pw.Alignment.centerRight,
                  3: pw.Alignment.centerRight
                },
                oddRowDecoration:
                    const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF6F8FA)),
              ),
              pw.SizedBox(height: 20),
              text(
                  'Data quality: ${readings.length} weight readings in the selected period; $longGaps gaps longer than 48 hours; $refills possible refill rises above 1.5 kg. A rise is not a confirmed cylinder replacement.',
                  size: 9,
                  color: _reportMuted),
              pw.SizedBox(height: 12),
              text(
                  'Averages divide only by dates with an estimate. The prior recorded-day average excludes today, but a recorded day can still have gaps. Cumulative usage is the sum of recorded estimates, not a prediction of total use during missing periods.',
                  size: 9,
                  color: _reportMuted),
            ],
            if (points.isNotEmpty) ...[
              pw.NewPage(),
              heading('Daily consumption ledger',
                  '${input.deviceName} / ${input.deviceId}'),
              text(
                  'Cylinder capacity: ${fixed(input.spec.capacityKg, ' kg')} | Tare: ${fixed(input.spec.tareKg, ' kg')} | Price: R${fixed(input.pricePerKg)}/kg',
                  size: 9,
                  color: _reportMuted),
              pw.SizedBox(height: 6),
              text(
                  "Generated ${DateFormat('dd MMM yyyy HH:mm').format(generated)}. Local dates. * Today is partial; running totals exclude missing dates.",
                  size: 8,
                  color: _reportMuted),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                  border: pw.TableBorder.all(
                      color: const PdfColor.fromInt(0xFFE2E8ED), width: .4),
                  headers: [
                    'Date',
                    'Consumption (kg)',
                    'Estimated cost (R)',
                    'Running total (kg)'
                  ],
                  data: points.isEmpty
                      ? [
                          ['No measured daily consumption', '-', '-', '-']
                        ]
                      : [
                          for (final entry in points.asMap().entries)
                            [
                              '${df.format(entry.value.day)}${_dayNumber(entry.value.day) == _dayNumber(generated) ? ' *' : ''}',
                              entry.value.kg.toStringAsFixed(2),
                              entry.value.cost.toStringAsFixed(2),
                              analysis.runningTotals[entry.key]
                                  .toStringAsFixed(2)
                            ],
                          [
                            'Total',
                            totalKg.toStringAsFixed(2),
                            totalCost.toStringAsFixed(2),
                            totalKg.toStringAsFixed(2)
                          ]
                        ],
                  headerStyle: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white),
                  headerDecoration: const pw.BoxDecoration(color: _reportNavy),
                  cellStyle:
                      const pw.TextStyle(fontSize: 9, color: _reportNavy),
                  cellPadding: const pw.EdgeInsets.all(8),
                  cellAlignments: {
                    0: pw.Alignment.centerLeft,
                    1: pw.Alignment.centerRight,
                    2: pw.Alignment.centerRight,
                    3: pw.Alignment.centerRight
                  },
                  oddRowDecoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF6F8FA))),
            ] else
              text(
                  'No daily estimates were returned. Try a longer period and check that the scale is reporting.',
                  size: 9,
                  color: _reportMuted),
          ]);
}

// ---------------------------------------------------------------------------
// Saved gas reports. The web and mobile apps save the same data with a gas
// report so either can re-open it:
//   {device_id, device_name, tare_kg, capacity_kg, price_per_kg,
//    readings: [[iso_time, net_kg], ...]}
// ---------------------------------------------------------------------------

/// The saved data for one cylinder: readings from a day before the period
/// (the first day's usage needs a baseline) up to [now].
Map<String, dynamic> gasReportPayload({
  required String deviceId,
  required String deviceName,
  required GasSpec spec,
  required double pricePerKg,
  required List<GasReading> readings,
  required int rangeDays,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  final since = DateTime(at.year, at.month, at.day)
      .subtract(Duration(days: math.max(1, rangeDays)));
  return {
    'device_id': deviceId,
    'device_name': deviceName,
    'tare_kg': spec.tareKg,
    'capacity_kg': spec.capacityKg,
    'price_per_kg': pricePerKg,
    'readings': [
      for (final r in readings)
        if (!r.at.isBefore(since) && !r.at.isAfter(at))
          [
            r.at.toUtc().toIso8601String(),
            double.parse(netGasKg(currentKg: r.weightKg, tareKg: spec.tareKg)
                .toStringAsFixed(3)),
          ]
    ],
  };
}

/// Rebuilds a report input from saved data (made on mobile or web), for the
/// period ending at [end] and [rangeDays] long.
GasReportInput gasInputFromPayload(Map<String, dynamic> p,
    {required int rangeDays, required DateTime end}) {
  final tare = (p['tare_kg'] as num?)?.toDouble() ?? 0;
  final capacity = (p['capacity_kg'] as num?)?.toDouble() ?? 0;
  final price = (p['price_per_kg'] as num?)?.toDouble() ?? 0;
  final spec =
      GasSpec(gasKg: capacity.round(), tareKg: tare, fullKg: tare + capacity);
  final readings = <GasReading>[
    for (final r in (p['readings'] as List? ?? const []))
      if (r is List && r.length >= 2 && r[1] is num)
        if (DateTime.tryParse(r[0].toString()) case final at?)
          GasReading(
              at: at.toLocal(), weightKg: (r[1] as num).toDouble() + tare),
  ]..sort((a, b) => a.at.compareTo(b.at));
  final upToEnd = readings.where((r) => !r.at.isAfter(end)).toList();
  final last = upToEnd.isEmpty ? null : upToEnd.last;
  return GasReportInput(
    deviceName: (p['device_name'] ?? p['device_id'] ?? 'Gas cylinder').toString(),
    deviceId: (p['device_id'] ?? 'unknown').toString(),
    spec: spec,
    points: dailyUsageForRange(upToEnd,
        pricePerKg: price, rangeDays: rangeDays, now: end),
    readings: upToEnd,
    rangeDays: rangeDays,
    pricePerKg: price,
    levelPct: last == null
        ? 0
        : levelPercent(
            currentKg: last.weightKg, tareKg: tare, fullKg: tare + capacity),
    netKg: last == null ? 0 : netGasKg(currentKg: last.weightKg, tareKg: tare),
  );
}

/// Saves (web) or shares (mobile) a finished PDF.
Future<void> deliverGasPdf(Uint8List bytes, String name) async {
  if (kIsWeb) {
    _downloadBytes(bytes, name, 'application/pdf');
  } else {
    await Printing.sharePdf(bytes: bytes, filename: name);
  }
}
