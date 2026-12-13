import '../ice_output/ice_output_card.dart';
import '../widgets/app_tone.dart';
import '../device_journal/bottle_scan_history.dart';
import '../services/offline_read_client.dart';
import '../widgets/offline_snapshot_banner.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/mobile_screen.dart';
import '../gasmon/gas_widgets.dart';
import '../widgets/mobile_forms.dart';
import 'dart:async';
import 'dart:convert';

import 'package:artic_sentinel/models/dashboard.dart';
import 'package:artic_sentinel/screens/settings/settings.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeAgo;

import '../constants/Constants.dart';
import '../constants/models/device.dart';
import '../gasmon/gas_core.dart' show isGasCylinderType;
import '../gasmon/gas_dashboard_card.dart';
import '../gasmon/gas_cylinders_panel.dart';
import '../gasmon/gas_theme.dart';
import '../models/device.dart' as app;
import '../custom_widgets/customCard.dart';
import '../models/animal_breed.dart';
import '../models/average_temperature.dart';
import '../models/daily_summar_records.dart';
import '../models/notification.dart';
import '../services/dashboard_services.dart';
import '../services/myNotifier.dart';
import '../widgets/ai_chat_panel.dart';
import 'device_perfomance_tracking.dart';
import 'device_management.dart';
import 'geo_fencing.dart';
import 'health_wellness.dart';
import 'help.dart';
import 'alert.dart';

class TopNavbar {
  int id;
  String string_id;
  String name;

  TopNavbar(this.id, this.string_id, this.name);
}

Map<MarkerId, Marker> markers = <MarkerId, Marker>{};
final Completer<GoogleMapController> _map_controller =
    Completer<GoogleMapController>();
bool _isInfoWindowVisible = false;

class SideBarItems {
  int id;
  String item_id;
  String itemName;
  IconData itemIcon;

  SideBarItems(this.id, this.item_id, this.itemName, this.itemIcon);
}

List<String> bottomTitles = [];
int marker_id = 1;
late CameraPosition initialCameraPosition = CameraPosition(
  target: LatLng(-25.974365171190335, 28.095606369504797),
  zoom: 10,
);

List<LatestDeviceData> latestDeviceDataList = [];
List<DailyAggregate> dailyAggregatesList = [];
List<HourlyAggregate> hourlyAggregatesList = [];
List<AlertData> alertsList = [];
bool isLoading = true;

// Device Selection
String? selectedDeviceId;
List<DeviceModel> availableDevices = [];

// Tab Controller for metrics
late TabController _metricsTabController;
late TabController _chartTabController;

DashboardData? dashboardData;
List<DeviceAlert> activeAlerts = [];
// Performance metrics
PerformanceMetrics? currentPerformanceMetrics;
List<TemperatureRange> temperatureRanges = [];

// Enhanced summary cards
List<EnhancedSummaryCard> enhancedSummaryCards = [];
Widget _buildPressureMetricRow(String title, double? current, double? min,
    double? avg, double? max, String unit) {
  return Container(
    padding: EdgeInsets.all(Constants.spacingMd),
    decoration: BoxDecoration(
      color: Tone.bg(Colors.white),
      borderRadius: BorderRadius.circular(Constants.spacingSm),
      border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
      boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style:
                GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
        SizedBox(height: Constants.spacingSm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildMetricValue(
                "Current",
                "${current?.toStringAsFixed(0) ?? '--'} $unit",
                Constants.ctaColorLight),
            _buildMetricValue("Min", "${min?.toStringAsFixed(0) ?? '--'} $unit",
                Constants.ctaColorLight.withOpacity(Constants.opacityMedium)),
            _buildMetricValue("Avg", "${avg?.toStringAsFixed(0) ?? '--'} $unit",
                Constants.ctaColorGrey),
            _buildMetricValue("Max", "${max?.toStringAsFixed(0) ?? '--'} $unit",
                Constants.criticalColor),
          ],
        ),
      ],
    ),
  );
}

Widget _buildCompressorMetricCard(String title, String value, IconData icon) {
  return Container(
    padding: EdgeInsets.all(Constants.spacingMd),
    decoration: BoxDecoration(
      color: Tone.bg(Colors.white),
      borderRadius: BorderRadius.circular(Constants.spacingSm),
      border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
      boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
    ),
    child: Column(
      children: [
        Icon(icon, color: Constants.compressorOnColor, size: 20),
        SizedBox(height: Constants.spacingSm),
        Text(value,
            style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight)),
        Text(title,
            style:
                GoogleFonts.inter(fontSize: 11, color: Constants.ctaTextColor)),
      ],
    ),
  );
}

Widget _buildEfficiencyCard(
    String title, String value, String subtitle, IconData icon, Color color) {
  return Container(
    padding: EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Tone.bg(Colors.white),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
      boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
    ),
    child: Column(
      children: [
        Icon(icon, color: color, size: 32),
        SizedBox(height: 12),
        Text(value,
            style: GoogleFonts.inter(
                fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(title,
            style:
                GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500)),
        Text(subtitle,
            style: GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey.shade600)),
            textAlign: TextAlign.center),
      ],
    ),
  );
}

Widget _buildMetricValue(String label, String value, Color color) {
  return Column(
    children: [
      Text(value,
          style: GoogleFonts.inter(
              fontSize: 12, fontWeight: FontWeight.bold, color: color)),
      Text(label,
          style: GoogleFonts.inter(fontSize: 9, color: Constants.ctaTextColor)),
    ],
  );
}

Color _getTemperatureStatusColor(String? status) {
  switch (status) {
    case 'normal':
      return Constants.ctaColorLight;
    case 'warning':
      return Constants.ctaColorLight.withOpacity(Constants.opacityMedium);
    case 'critical':
      return Constants.criticalColor;
    default:
      return Tone.auto(Colors.grey);
  }
}

Color _getPressureStatusColor(String? status) {
  switch (status) {
    case 'normal':
      return Constants.ctaColorLight;
    case 'warning':
      return Constants.ctaColorLight;
    case 'critical':
      return Tone.auto(Colors.red);
    default:
      return Tone.auto(Colors.grey);
  }
}

IconData _getPressureStatusIcon(String? status) {
  switch (status) {
    case 'normal':
      return Icons.check_circle;
    case 'warning':
      return Icons.warning;
    case 'critical':
      return Icons.error;
    default:
      return Icons.help;
  }
}

Widget _buildChartsTabView() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text("Analytics Charts",
          style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600)),
      SizedBox(height: 16),
      Container(
        decoration: BoxDecoration(
          color: Tone.bg(Colors.white),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Tone.bg(Colors.grey).withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 5)
          ],
        ),
        child: Column(
          children: [
            TabBar(
              controller: _chartTabController,
              tabs: [
                Tab(text: "Hourly Trends"),
                Tab(text: "Daily Summary"),
                Tab(text: "Performance"),
              ],
              labelColor: Constants.ctaColorLight,
              unselectedLabelColor: Tone.fg(Colors.grey),
              indicatorColor: Constants.ctaColorLight,
            ),
            Container(
              height: 350,
              child: TabBarView(
                controller: _chartTabController,
                children: [
                  _buildHourlyTrendsChart(),
                  _buildDailySummaryChart(),
                  _buildPerformanceChart(),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

Widget _buildHourlyTrendsChart() {
  if (hourlyAggregatesList.isEmpty) {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.show_chart, size: 48, color: Tone.fg(Colors.grey.shade300)),
      SizedBox(height: 8),
      Text("No hourly data available", style: GoogleFonts.inter(color: Tone.fg(Colors.grey[500]))),
    ]));
  }

  final n = hourlyAggregatesList.length;
  final labelInterval = n > 12 ? (n / 6).ceilToDouble() : (n > 6 ? 2.0 : 1.0);
  final tempMax = hourlyAggregatesList.map((e) => e.avgTempAir ?? 0.0).reduce((a, b) => a > b ? a : b);
  final yMax = (tempMax * 1.2).clamp(10.0, double.infinity);

  return Padding(
    padding: EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Temperature & Pressure Trends (Today)",
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500)),
        SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _buildLegendItem("Temperature (°C)", Tone.auto(Colors.blue.shade500)),
          SizedBox(width: 20),
          _buildLegendItem("Pressure/10 (psi)", Tone.auto(Colors.orange.shade500)),
        ]),
        SizedBox(height: 8),
        Expanded(
          child: LineChart(
            LineChartData(
              minY: 0, maxY: yMax,
              gridData: FlGridData(
                show: true, drawVerticalLine: false,
                horizontalInterval: yMax / 4,
                getDrawingHorizontalLine: (v) => FlLine(color: Tone.bg(Colors.grey.shade100), strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, reservedSize: 40,
                  getTitlesWidget: (v, m) => Text('${v.toInt()}', style: GoogleFonts.inter(fontSize: 9, color: Tone.fg(Colors.grey[500]))),
                )),
                bottomTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, reservedSize: 24,
                  interval: labelInterval,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index >= 0 && index < hourlyAggregatesList.length && hourlyAggregatesList[index].hourBucket != null) {
                      final hour = DateTime.parse(hourlyAggregatesList[index].hourBucket!).toLocal();
                      return Padding(padding: EdgeInsets.only(top: 4),
                          child: Text(DateFormat('HH:mm').format(hour),
                              style: GoogleFonts.inter(fontSize: 9, color: Tone.fg(Colors.grey[500]))));
                    }
                    return const SizedBox();
                  },
                )),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => Tone.auto(Colors.blueGrey.shade800),
                  getTooltipItems: (spots) => spots.map((spot) {
                    final entry = hourlyAggregatesList[spot.x.toInt()];
                    final hour = entry.hourBucket != null
                        ? DateFormat('HH:mm').format(DateTime.parse(entry.hourBucket!).toLocal())
                        : '--';
                    final isTemp = spot.barIndex == 0;
                    return LineTooltipItem(
                      isTemp ? '$hour\n' : '',
                      GoogleFonts.inter(color: Tone.fg(Colors.white60), fontSize: 10),
                      children: [TextSpan(
                        text: isTemp
                            ? '${spot.y.toStringAsFixed(1)}°C temp'
                            : '${(spot.y * 10).toStringAsFixed(1)} psi pressure',
                        style: TextStyle(
                            color: isTemp ? Tone.fg(Colors.blue.shade200) : Tone.fg(Colors.orange.shade200),
                            fontWeight: FontWeight.w600, fontSize: 11),
                      )],
                    );
                  }).toList(),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: hourlyAggregatesList.asMap().entries.map((e) =>
                      FlSpot(e.key.toDouble(), e.value.avgTempAir ?? 0)).toList(),
                  isCurved: true, color: Tone.auto(Colors.blue.shade500), barWidth: 2.5,
                  dotData: FlDotData(show: false),
                  shadow: Shadow(color: Tone.auto(Colors.blue).withValues(alpha: 0.2), blurRadius: 6),
                  belowBarData: BarAreaData(show: true, gradient: LinearGradient(
                    colors: [Tone.auto(Colors.blue).withValues(alpha: 0.15), Tone.auto(Colors.blue).withValues(alpha: 0.01)],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  )),
                ),
                LineChartBarData(
                  spots: hourlyAggregatesList.asMap().entries.map((e) =>
                      FlSpot(e.key.toDouble(), (e.value.avgLowSidePressure ?? 0) / 10)).toList(),
                  isCurved: true, color: Tone.auto(Colors.orange.shade500), barWidth: 2.5,
                  dotData: FlDotData(show: false),
                  shadow: Shadow(color: Tone.auto(Colors.orange).withValues(alpha: 0.2), blurRadius: 6),
                  belowBarData: BarAreaData(show: true, gradient: LinearGradient(
                    colors: [Tone.auto(Colors.orange).withValues(alpha: 0.10), Tone.auto(Colors.orange).withValues(alpha: 0.01)],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  )),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _buildDailySummaryChart() {
  if (dailyAggregatesList.isEmpty) {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.bar_chart_outlined, size: 48, color: Tone.fg(Colors.grey.shade300)),
      SizedBox(height: 8),
      Text("No daily data available", style: GoogleFonts.inter(color: Tone.fg(Colors.grey[500]))),
    ]));
  }

  final maxY = (dailyAggregatesList.map((e) => e.maxTempAir ?? 0).reduce((a, b) => a > b ? a : b) + 5).toDouble();
  final minY = (dailyAggregatesList.map((e) => e.minTempAir ?? 0).reduce((a, b) => a < b ? a : b) - 5).toDouble();

  return Padding(
    padding: EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("7-Day Temperature Range (Min–Max)",
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500)),
        SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _buildLegendItem("Temp Range (Min–Max)", Constants.ctaColorLight),
        ]),
        SizedBox(height: 8),
        Expanded(
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY, minY: minY,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => Tone.auto(Colors.blueGrey.shade800),
                  getTooltipItem: (group, gi, rod, ri) {
                    final d = dailyAggregatesList[gi];
                    final date = d.dayBucket != null
                        ? DateFormat('MMM dd').format(DateTime.parse(d.dayBucket!))
                        : '--';
                    return BarTooltipItem(
                      '$date\n',
                      GoogleFonts.inter(color: Tone.fg(Colors.white60), fontSize: 10),
                      children: [
                        TextSpan(text: 'Max: ${(d.maxTempAir ?? 0).toStringAsFixed(1)}°C\n',
                            style: TextStyle(color: Tone.fg(Colors.red.shade300), fontWeight: FontWeight.w600, fontSize: 11)),
                        TextSpan(text: 'Min: ${(d.minTempAir ?? 0).toStringAsFixed(1)}°C',
                            style: TextStyle(color: Tone.fg(Colors.blue.shade300), fontSize: 10)),
                      ],
                    );
                  },
                ),
              ),
              gridData: FlGridData(
                show: true, drawVerticalLine: false,
                horizontalInterval: (maxY - minY) / 4,
                getDrawingHorizontalLine: (v) => FlLine(color: Tone.bg(Colors.grey.shade100), strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, reservedSize: 40,
                  getTitlesWidget: (v, m) => Text('${v.toInt()}°', style: GoogleFonts.inter(fontSize: 9, color: Tone.fg(Colors.grey[500]))),
                )),
                bottomTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, reservedSize: 24,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index >= 0 && index < dailyAggregatesList.length && dailyAggregatesList[index].dayBucket != null) {
                      final date = DateTime.parse(dailyAggregatesList[index].dayBucket!);
                      return Padding(padding: EdgeInsets.only(top: 4),
                          child: Text(DateFormat('MM/dd').format(date),
                              style: GoogleFonts.inter(fontSize: 9, color: Tone.fg(Colors.grey[500]))));
                    }
                    return const SizedBox();
                  },
                )),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              barGroups: dailyAggregatesList.asMap().entries.map((entry) {
                final data = entry.value;
                return BarChartGroupData(
                  x: entry.key,
                  barRods: [
                    BarChartRodData(
                      toY: data.maxTempAir ?? 0,
                      fromY: data.minTempAir ?? 0,
                      gradient: LinearGradient(
                        colors: [Tone.auto(Colors.red.shade300), Constants.ctaColorLight, Tone.auto(Colors.blue.shade300)],
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      ),
                      width: 20,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _buildPerformanceChart() {
  final dailyData = dailyAggregatesList
      .where((d) => d.deviceId == selectedDeviceId)
      .firstOrNull;

  if (dailyData == null) {
    return Center(
        child: Text("No performance data available",
            style: GoogleFonts.inter(color: Tone.fg(Colors.grey))));
  }

  return Padding(
    padding: EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Compressor Runtime & Efficiency",
            style:
                GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500)),
        SizedBox(height: 16),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: PieChart(
                  PieChartData(
                    sections: [
                      PieChartSectionData(
                        value: dailyData.compressorRuntimePercentage ?? 0,
                        color: Constants.ctaColorLight,
                        title:
                            '${(dailyData.compressorRuntimePercentage ?? 0).toStringAsFixed(1)}%',
                        radius: 50,
                        titleStyle: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.white)),
                      ),
                      PieChartSectionData(
                        value: 100 -
                            (dailyData.compressorRuntimePercentage ?? 0),
                        color: Tone.auto(Colors.grey.shade300),
                        title: 'Idle',
                        radius: 50,
                        titleStyle: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.grey.shade600)),
                      ),
                    ],
                    centerSpaceRadius: 40,
                  ),
                ),
              ),
              SizedBox(width: 20),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPerformanceMetricRow("Runtime Today",
                        "${dailyData.compressorRuntimePercentage?.toStringAsFixed(1) ?? '--'}%"),
                    _buildPerformanceMetricRow("Cycles",
                        "${dailyData.compressorOnCount ?? '--'}"),
                    _buildPerformanceMetricRow("Door Opens",
                        "${dailyData.doorOpenCount ?? '--'}"),
                    _buildPerformanceMetricRow("Ice Events",
                        "${dailyData.iceEvents ?? '--'}"),
                    _buildPerformanceMetricRow("Total Readings",
                        "${dailyData.totalReadings ?? '--'}"),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildPerformanceMetricRow(String label, String value) {
  return Padding(
    padding: EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style:
                GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.grey.shade600))),
        Text(value,
            style:
                GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    ),
  );
}

Widget _buildLegendItem(String label, Color color) {
  return Row(
    children: [
      Container(width: 16, height: 3, color: color),
      SizedBox(width: 4),
      Text(label, style: GoogleFonts.inter(fontSize: 10)),
    ],
  );
}

/// Website-style panel surface (white card, hairline border, soft shadow).
BoxDecoration _webPanelBox() => BoxDecoration(
      color: Tone.bg(Colors.white),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: GasPalette.border),
      boxShadow: [
        BoxShadow(
            color: Tone.bg(Color(0x05133648)), blurRadius: 3, offset: Offset(0, 2)),
      ],
    );

Widget _buildAlertsSection(BuildContext context) {
  if (isPhoneLayout(context)) {
    return GPanel(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Recent warnings', style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w600, color: GasPalette.ink))),
          Text('${alertsList.length}', style: TextStyle(
              fontSize: 13, color: GasPalette.ink2)),
        ]),
        if (alertsList.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 16, bottom: 4),
            child: Row(children: [
              Icon(Icons.check_circle_outline, size: 20, color: GasPalette.good),
              SizedBox(width: 10),
              Expanded(child: Text('No recent warnings', style: TextStyle(
                  fontSize: 13, color: GasPalette.ink2))),
            ]),
          )
        else
          for (final alert in alertsList.take(5)) ...[
            const Divider(height: 24),
            Wrap(spacing: 8, runSpacing: 4, children: [
              Text(alert.severity ?? 'Unknown', style: TextStyle(
                  fontSize: 12, color: _getAlertSeverityColor(alert.severity),
                  fontWeight: FontWeight.w600)),
              Text(timeAgo.format(DateTime.parse(alert.timestamp!)),
                  style: TextStyle(fontSize: 12, color: GasPalette.ink2)),
            ]),
            const SizedBox(height: 6),
            Text(alert.alertType ?? 'System alert', style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: GasPalette.ink)),
            const SizedBox(height: 4),
            Text(alert.message ?? 'No message available', style: TextStyle(
                fontSize: 13, height: 1.4, color: GasPalette.ink2)),
            if (alert.details != null) ...[
              const SizedBox(height: 4),
              Text(alert.details!, style: TextStyle(
                  fontSize: 12, height: 1.4, color: GasPalette.ink2)),
            ],
            if (alert.recommendedAction != null) ...[
              const SizedBox(height: 8),
              Text(alert.recommendedAction!, style: TextStyle(
                  fontSize: 12, height: 1.4, color: GasPalette.ink)),
            ],
          ],
      ]),
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Operations",
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: GasPalette.series)),
                SizedBox(height: 2),
                Text("Latest warnings",
                    style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: GasPalette.ink)),
              ],
            ),
          ),
          Text("${alertsList.length} total",
              style: GoogleFonts.inter(fontSize: 12, color: GasPalette.ink2)),
        ],
      ),
      SizedBox(height: 16),
      Container(
        decoration: _webPanelBox(),
        child: alertsList.isEmpty
            ? Container(
                height: 120,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle,
                          color: GasPalette.good, size: 48),
                      SizedBox(height: 8),
                      Text("No active alerts",
                          style: GoogleFonts.inter(
                              fontSize: 16,
                              color: GasPalette.ink,
                              fontWeight: FontWeight.w600)),
                      Text("All systems operating normally",
                          style: GoogleFonts.inter(
                              fontSize: 12, color: Tone.fg(Colors.grey.shade600))),
                    ],
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.only(top: 16.0, bottom: 16),
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  itemCount: alertsList.take(5).length, // Show max 5 alerts
                  itemBuilder: (context, index) {
                    final alert = alertsList[index];
                    return Container(
                      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Tone.bg(Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                              color: Tone.bg(Colors.grey).withOpacity(0.15),
                              spreadRadius: 1,
                              blurRadius: 5)
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Constants.ctaColorLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  alert.severity?.toUpperCase() ?? 'UNKNOWN',
                                  style: GoogleFonts.inter(
                                      fontSize: 10,
                                      color: Tone.fg(Colors.white),
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  alert.alertType ?? 'System Alert',
                                  style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500),
                                ),
                              ),
                              Text(
                                timeAgo
                                    .format(DateTime.parse(alert.timestamp!)),
                                style: GoogleFonts.inter(
                                    fontSize: 12, color: Tone.fg(Colors.grey.shade600)),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text(
                            alert.message ?? 'No message available',
                            style: GoogleFonts.inter(
                                fontSize: 13, color: Tone.fg(Colors.grey.shade800)),
                          ),
                          if (alert.details != null) ...[
                            SizedBox(height: 4),
                            Text(
                              alert.details!,
                              style: GoogleFonts.inter(
                                  fontSize: 11, color: Tone.fg(Colors.grey.shade600)),
                            ),
                          ],
                          if (alert.recommendedAction != null) ...[
                            SizedBox(height: 8),
                            Container(
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Tone.bg(Colors.blue).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.lightbulb,
                                      size: 16, color: Tone.fg(Colors.blue)),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      alert.recommendedAction!,
                                      style: GoogleFonts.inter(
                                          fontSize: 11,
                                          color: Constants.ctaColorLight),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    ],
  );
}

Color _getAlertSeverityColor(String? severity) {
  switch (severity?.toLowerCase()) {
    case 'critical':
      return Tone.auto(Colors.red);
    case 'high':
      return Tone.auto(Colors.grey);
    case 'medium':
      return Tone.auto(Colors.grey);
    case 'low':
      return Tone.auto(Colors.grey);
    default:
      return Tone.auto(Colors.grey);
  }
}

Widget _buildDeviceMapSection(BuildContext context) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (!isPhoneLayout(context)) Text("Coverage",
          style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: GasPalette.series)),
      if (!isPhoneLayout(context)) const SizedBox(height: 2),
      Text("Device locations",
          style: GoogleFonts.inter(
              fontSize: isPhoneLayout(context) ? 15 : 18,
              fontWeight: FontWeight.w700,
              color: GasPalette.ink)),
      SizedBox(height: 14),
      Container(
        height: isPhoneLayout(context) ? 260 : 400,
        padding: EdgeInsets.all(6),
        decoration: _webPanelBox(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: GoogleMap(
            mapType: MapType.normal,
            initialCameraPosition: initialCameraPosition,
            markers: markers.values.toSet(),
            onMapCreated: (GoogleMapController controller) {
              // The map remounts when the dashboard is reopened (sign out and
              // back in); completing the shared Completer twice throws.
              if (!_map_controller.isCompleted) {
                _map_controller.complete(controller);
              }
            },
          ),
        ),
      ),
    ],
  );
}

Widget _buildSidebarMenu() {
  // Simplified sidebar - you can expand this based on your existing sidebar items
  return Container();
}

Color _getStatusColor2(bool is_online) {
  switch (is_online) {
    case true:
      return Tone.auto(Colors.green);
    case false:
      return Tone.auto(Colors.grey);
  }
}

// Helper method to get status color
Color _getStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'active':
      return Constants.ctaColorLight;
    case 'inactive':
      return Tone.auto(Colors.grey);
    case 'faulty':
      return Tone.auto(Colors.red);
    case 'maintenance':
      return Constants.ctaColorLight;
    case 'detached':
      return Tone.auto(Colors.red.shade300);
    case 'new':
      return Tone.auto(Colors.blue);
    default:
      return Tone.auto(Colors.grey);
  }
}

class ArticDashboardTab extends StatefulWidget {
  const ArticDashboardTab({super.key});

  @override
  State<ArticDashboardTab> createState() => _ArticDashboardTabState();
}

class _ArticDashboardTabState extends State<ArticDashboardTab>
    with TickerProviderStateMixin {
  late int _businessId;
  final _offline = OfflineReadClient();
  int _loadGeneration = 0;
  bool _hasInventory = false;
  String? _loadError;
  List<LatestDeviceData> latestDeviceDataList = [];
  List<DailyAggregate> dailyAggregatesList = [];
  List<HourlyAggregate> hourlyAggregatesList = [];
  List<AlertData> alertsList = [];
  DashboardData? dashboardData;
  List<DeviceAlert> activeAlerts = [];
  List<EnhancedSummaryCard> enhancedSummaryCards = [];

  bool isLoading = true;
  bool isInitialLoad = true;
  bool isRefreshing = false;

  // Device Selection
  String? selectedDeviceId;
  List<DeviceModel3> availableDevices = [];

  // Device Filter
  String? deviceTypeFilter;
  String? onlineStatusFilter;
  List<DeviceModel3> totalDetached = [];
  List<DeviceModel3> totalActive = [];
  List<DeviceModel3> totalInactive = [];
  List<DeviceModel3> totalNew = [];
  List<DeviceModel3> totalFaulty = [];
  List<DeviceModel3> totalDevice = [];

  // Tab Controller for metrics
  late TabController _metricsTabController;
  late TabController _chartTabController;

  // Auto-refresh timer
  Timer? _refreshTimer;
  DateTime? lastRefreshTime;

  // Performance metrics
  PerformanceMetrics? currentPerformanceMetrics;
  List<TemperatureRange> temperatureRanges = [];
  PressureMetrics? pressureMetrics;
  CompressorMetrics? compressorMetrics;

  List<TopNavbar> navBarList = [
    TopNavbar(1, "home", "HOME"),
    TopNavbar(3, "about_us", "About Us"),
    TopNavbar(4, "contact", "Contact"),
    TopNavbar(5, "services", "Services"),
    TopNavbar(6, "resources", "Resources")
  ];

  List<SideBarItems> sideBarList = [
    SideBarItems(1, "dashboard", "Dashboard", Iconsax.home),
    SideBarItems(
        2, "activity_tracking", "Activity Tracking", FontAwesomeIcons.list),
    SideBarItems(
        3, "geo_fencing", "Geo Fencing", FontAwesomeIcons.locationCrosshairs),
    SideBarItems(5, "device_management", "Device Management",
        FontAwesomeIcons.cameraRetro),
    SideBarItems(8, "notification", "Notification", FontAwesomeIcons.bell),
    SideBarItems(9, "settings", "Settings", CupertinoIcons.gear),
    SideBarItems(10, "help", "Help", FontAwesomeIcons.question),
  ];

  List<DailySummaryRecords> dailySummaryList = [];
  List<DailySummaryRecords2> dailySummaryList2 = [];
  List<NotificationModel> recentNotificationList = [];
  List<AverageTemperature> aveTemperatureList = [];
  List<AnimalBreed> animalBreedList = [
    AnimalBreed(01, "Chiller", 78, 21),
    AnimalBreed(02, "Freezer", 31, 45),
  ];

  Map<String, dynamic> distance = {
    "distance_travelled": 43,
    "distance_expected": 60
  };
  Map<String, dynamic> battery = {
    "average_battery": 69,
    "actual_percentage": 100
  };

  int sideColorIndex = 0;
  String itemIdIndex = "dashboard";

  Map<MarkerId, Marker> markers = <MarkerId, Marker>{};
  final Completer<GoogleMapController> _map_controller =
      Completer<GoogleMapController>();
  bool _isInfoWindowVisible = false;

  static const CameraPosition _kGooglePlex = CameraPosition(
    target: LatLng(-25.974365171190335, 28.095606369504797),
    zoom: 10,
  );
  MapType mapType = MapType.normal;

  /// Get custom label for a zone/compressor key, falling back to default name.
  String _getLabel(LatestDeviceData? device, String key, String fallback) {
    return device?.customLabels?[key] ?? fallback;
  }

  /// Show rename dialog for a zone/compressor label.
  Future<void> _showRenameLabelDialog(String labelKey, String currentName, String deviceId) async {
    final controller = TextEditingController(text: currentName);
    final result = await showMobileDialog<String>(
      context: context,
      builder: (ctx) => MobileAlertDialog(
        title: Text('Rename', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: mobileInputDecoration(context, InputDecoration(
            hintText: 'Enter new name',
            border: OutlineInputBorder(),
          )),
          onSubmitted: (val) => Navigator.of(ctx).pop(val.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text('Save'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty && result != currentName) {
      await _updateDeviceLabel(deviceId, {labelKey: result});
    }
  }

  /// Call API to update device labels, then refresh dashboard data.
  Future<void> _updateDeviceLabel(String deviceId, Map<String, String> labels) async {
    try {
      final response = await http.post(
        Uri.parse('${Constants.articBaseUrl2}api/devices/update-labels/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'device_id': deviceId,
          'business_id': Constants.myBusiness.businessUid,
          'labels': labels,
        }),
      );
      if (response.statusCode == 200) {
        // Re-fetch device data to pick up updated labels
        await fetchLatestDeviceData();
        if (mounted) setState(() {});
      }
    } catch (e) {
      debugPrint('Error updating label: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _businessId = Constants.myBusiness.businessUid;
    print('Dashboard Home initState called');
    _metricsTabController = TabController(length: 4, vsync: this);
    _chartTabController = TabController(length: 3, vsync: this);
    _loadAllData();
    // Start auto-refresh after a slight delay to ensure initial load completes
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _startAutoRefresh();
      }
    });
  }

  LatestDeviceData? get _selectedReading {
    final device = availableDevices.where((device) => device.deviceId == selectedDeviceId).firstOrNull;
    final reading = latestDeviceDataList.where((reading) => reading.deviceId == selectedDeviceId).firstOrNull;
    if (device == null || reading == null || isGasCylinderType(device.deviceType)) return null;
    final List<Object?> values = switch (device.deviceType) {
      'device1' => [reading.temperature, reading.temperatureAir, reading.temperatureCoil, reading.temperatureDrain,
        reading.door, reading.iceBuiltUp, reading.comp, reading.compressorLow, reading.compressorHigh,
        reading.compAmpPh1, reading.compAmpPh2, reading.compAmpPh3],
      'device2' => [reading.temp1, reading.temp2, reading.temp3, reading.temp4, reading.temp5, reading.temp6, reading.temp7, reading.temp8],
      'device3' => [reading.hsTemp, reading.lsTemp, reading.iceTemp, reading.airTemp, reading.harvsw, reading.wtrlvl, reading.amps],
      'device4' => [for (var compressor = 1; compressor <= 8; compressor++)
        for (var phase = 1; phase <= 3; phase++) _getCompPhase(reading, compressor, phase)],
      'device5' => [reading.relay1, reading.relay2, reading.relay3, reading.relay4, reading.relay5, reading.relay6,
        reading.relay7, reading.relay8, reading.relay9, reading.relay10, reading.relay11, reading.relay12,
        reading.relay13, reading.relay14, reading.relay15, reading.relay16],
      'device6' => [reading.prs1, reading.prs2, reading.prs3, reading.prs4, reading.prs5, reading.prs6, reading.prs7, reading.prs8],
      'device7' => [reading.tray1wt, reading.tray2wt, reading.tray3wt, reading.tray4wt, reading.bottleTemp, reading.codeScan],
      _ => [],
    };
    return values.any((value) => value != null) ? reading : null;
  }

  bool _acceptLoad(int generation, int businessId) =>
      mounted && generation == _loadGeneration && businessId == _businessId && businessId == Constants.myBusiness.businessUid;

  void _clearMetrics() {
    currentPerformanceMetrics = null;
    temperatureRanges = [];
    pressureMetrics = null;
    compressorMetrics = null;
    enhancedSummaryCards = [];
    dailySummaryList = [];
    dailySummaryList2 = [];
  }

  @override
  void didUpdateWidget(covariant ArticDashboardTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_businessId != Constants.myBusiness.businessUid) {
      _businessId = Constants.myBusiness.businessUid;
      _offline.resetStatus();
      _loadGeneration++;
      _hasInventory = false;
      _loadError = null;
      latestDeviceDataList = [];
      dailyAggregatesList = [];
      hourlyAggregatesList = [];
      alertsList = [];
      dashboardData = null;
      activeAlerts = [];
      availableDevices = [];
      selectedDeviceId = null;
      deviceTypeFilter = null;
      onlineStatusFilter = null;
      lastRefreshTime = null;
      _clearMetrics();
      _loadAllData();
    }
  }

  void _clearDeviceFilters() {
    setState(() {
      deviceTypeFilter = null;
      onlineStatusFilter = null;
      selectedDeviceId = availableDevices.firstOrNull?.deviceId;
      _processDashboardData();
    });
    _refreshDataForSelectedDevice();
  }

  Widget _buildReadingState() {
    if (availableDevices.isEmpty) {
      return AppEmptyState(kind: AppEmptyStateKind.devices,
        title: 'No devices yet', message: 'Add equipment to this account to see its readings here.');
    }
    if (_getFilteredDevices().isEmpty) {
      return AppEmptyState(kind: AppEmptyStateKind.results,
        title: 'No matching devices', message: 'Try clearing the device filters to see all your equipment.',
        actionLabel: 'Clear filters', onAction: _clearDeviceFilters);
    }
    if (selectedDeviceId == null) {
      return const AppEmptyState(kind: AppEmptyStateKind.readings,
        title: 'Choose a device', message: 'Select equipment above to see its own readings.');
    }
    return AppEmptyState(kind: _loadError != null ? AppEmptyStateKind.offline : AppEmptyStateKind.readings,
      title: _loadError != null ? 'Readings could not be loaded' : 'No readings yet',
      message: _loadError != null ? 'Check your connection and try again.' : 'This device has not reported any readings yet. Its readings will appear after it connects.',
      actionLabel: 'Retry', onAction: () => _loadAllData(showLoading: false));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _offline.close();
    _metricsTabController.dispose();
    _chartTabController.dispose();
    super.dispose();
  }

  void _startAutoRefresh() {
    print('Starting auto-refresh timer for Dashboard Home...');
    // Cancel any existing timer first
    _refreshTimer?.cancel();

    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      print('Auto-refresh triggered for Dashboard Home at ${DateTime.now()}');
      if (mounted && context.mounted) {
        print('Widget is mounted, refreshing dashboard home data...');
        _loadAllData(
            showLoading: false); // Background refresh without loading indicator
      } else {
        print('Widget not mounted, cancelling timer');
        timer.cancel();
      }
    });
    print('Auto-refresh timer started successfully for Dashboard Home');
  }

  // [Include all the existing API methods here - fetchLatestDeviceData, fetchDashboardData, etc.]

  void _processDashboardData() {
    if (selectedDeviceId == null || _selectedGasDevice != null || _selectedReading == null) {
      _clearMetrics();
      return;
    }
    _updateDailySummaryFromLatestData();
    // Build all metrics using the fetched data
    _buildPerformanceMetrics();
    _buildDesktopDoorMetrics();
    _buildTemperatureRanges();
    _buildPressureMetrics();
    _buildCompressorMetrics();
    _buildEnhancedSummaryCards();

    // Process alerts
    //_processActiveAlerts();
  }

  void _buildPerformanceMetrics() {
    // Check if we have any data at all
    if (latestDeviceDataList.isEmpty) {
      currentPerformanceMetrics = PerformanceMetrics(
        performanceScore: 0,
        systemStatus: 'No Data Available',
        efficiencyRatio: 0.0,
        uptimePercentage: 0.0,
        totalAlerts: 0,
        criticalAlerts: 0,
      );
      return;
    }

    // Use selected device instead of first device
    final latestData = _selectedReading;
    if (latestData == null) {
      currentPerformanceMetrics = null;
      return;
    }
    // Filter daily aggregates by selected device ID and get today's data
    final dailyData = dailyAggregatesList
        .where((d) => d.deviceId == selectedDeviceId)
        .firstOrNull;

    currentPerformanceMetrics = PerformanceMetrics(
      performanceScore: latestData.performanceScore ?? 0,
      systemStatus: latestData.systemStatus ?? 'Unknown',
      efficiencyRatio: latestData.efficiencyRatio ?? 0.0,
      uptimePercentage: dailyData?.compressorRuntimePercentage ?? 0.0,
      totalAlerts: dashboardData?.alerts.length ?? 0,
      criticalAlerts: alertsList
          .where((alert) =>
              alert.severity == 'critical' || alert.severity == 'high')
          .length,
    );
  }

  void _buildTemperatureRanges() {
    // Check if we have required data
    if (latestDeviceDataList.isEmpty ||
        selectedDeviceId == null ||
        selectedDeviceId!.isEmpty) {
      temperatureRanges = [
        TemperatureRange(
          sensor: 'Air Temperature',
          current: null,
          min: null,
          max: null,
          avg: null,
          status: 'No Data',
        ),
        TemperatureRange(
          sensor: 'Coil Temperature',
          current: null,
          min: null,
          max: null,
          avg: null,
          status: 'No Data',
        ),
        TemperatureRange(
          sensor: 'Drain Temperature',
          current: null,
          min: null,
          max: null,
          avg: null,
          status: 'No Data',
        ),
      ];
      return;
    }

    // Filter daily aggregates by selected device ID
    final dailyData = dailyAggregatesList
        .where((d) => d.deviceId == selectedDeviceId)
        .firstOrNull;
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    // Debug logging
    print('_buildTemperatureRanges called:');
    print('  dailyAggregatesList.length: ${dailyAggregatesList.length}');
    print('  selectedDeviceId: $selectedDeviceId');
    print('  Matching daily aggregates: ${dailyAggregatesList.where((d) => d.deviceId == selectedDeviceId).length}');
    if (dailyData != null) {
      print('  dailyData found:');
      print(
          '    Air - min: ${dailyData.minTempAir}, max: ${dailyData.maxTempAir}, avg: ${dailyData.avgTempAir}');
      print(
          '    Coil - min: ${dailyData.minTempCoil}, max: ${dailyData.maxTempCoil}, avg: ${dailyData.avgTempCoil}');
      print(
          '    Drain - min: ${dailyData.minTempDrain}, max: ${dailyData.maxTempDrain}, avg: ${dailyData.avgTempDrain}');
    } else {
      print('  dailyData is null!');
    }

    if (selectedDevice == null) {
      temperatureRanges = [
        TemperatureRange(
          sensor: 'Air Temperature',
          current: null,
          min: null,
          max: null,
          avg: null,
          status: 'Device Not Found',
        ),
        TemperatureRange(
          sensor: 'Coil Temperature',
          current: null,
          min: null,
          max: null,
          avg: null,
          status: 'Device Not Found',
        ),
        TemperatureRange(
          sensor: 'Drain Temperature',
          current: null,
          min: null,
          max: null,
          avg: null,
          status: 'Device Not Found',
        ),
      ];
      return;
    }

    // Build temperature ranges based on device type
    final deviceType = selectedDevice.resolvedDeviceType;

    if (deviceType == 'device2') {
      // Device2: multi-sensor (temp1-temp8)
      temperatureRanges = [
        TemperatureRange(
          sensor: 'Sensor 1',
          current: selectedDevice.temp1,
          min: dailyData?.minTempAir,
          max: dailyData?.maxTempAir,
          avg: dailyData?.avgTempAir,
          status: _getTemperatureStatus(selectedDevice.temp1, -25, 50),
        ),
        TemperatureRange(
          sensor: 'Sensor 2',
          current: selectedDevice.temp2,
          min: dailyData?.minTempCoil,
          max: dailyData?.maxTempCoil,
          avg: dailyData?.avgTempCoil,
          status: _getTemperatureStatus(selectedDevice.temp2, -25, 50),
        ),
        TemperatureRange(
          sensor: 'Sensor 3',
          current: selectedDevice.temp3,
          min: dailyData?.minTempDrain,
          max: dailyData?.maxTempDrain,
          avg: dailyData?.avgTempDrain,
          status: _getTemperatureStatus(selectedDevice.temp3, -25, 50),
        ),
      ];
    } else if (deviceType == 'device3') {
      // Device3: ice machine
      temperatureRanges = [
        TemperatureRange(
          sensor: 'Air Temperature',
          current: selectedDevice.airTemp,
          min: dailyData?.minTempAir,
          max: dailyData?.maxTempAir,
          avg: dailyData?.avgTempAir,
          status: _getTemperatureStatus(selectedDevice.airTemp, -25, 50),
        ),
        TemperatureRange(
          sensor: 'Hot Side',
          current: selectedDevice.hsTemp,
          min: dailyData?.minTempCoil,
          max: dailyData?.maxTempCoil,
          avg: dailyData?.avgTempCoil,
          status: _getTemperatureStatus(selectedDevice.hsTemp, -25, 70),
        ),
        TemperatureRange(
          sensor: 'Ice Temperature',
          current: selectedDevice.iceTemp,
          min: dailyData?.minTempDrain,
          max: dailyData?.maxTempDrain,
          avg: dailyData?.avgTempDrain,
          status: _getTemperatureStatus(selectedDevice.iceTemp, -25, 50),
        ),
      ];
    } else if (deviceType == 'device4') {
      // Device4: multi-compressor amp - all 8 compressors with min/max/avg/timestamps
      List<double?> avgMins = [selectedDevice.comp1AvgMin, selectedDevice.comp2AvgMin, selectedDevice.comp3AvgMin, selectedDevice.comp4AvgMin, selectedDevice.comp5AvgMin, selectedDevice.comp6AvgMin, selectedDevice.comp7AvgMin, selectedDevice.comp8AvgMin];
      List<double?> avgMaxs = [selectedDevice.comp1AvgMax, selectedDevice.comp2AvgMax, selectedDevice.comp3AvgMax, selectedDevice.comp4AvgMax, selectedDevice.comp5AvgMax, selectedDevice.comp6AvgMax, selectedDevice.comp7AvgMax, selectedDevice.comp8AvgMax];
      List<double?> avgAvgs = [selectedDevice.comp1AvgAvg, selectedDevice.comp2AvgAvg, selectedDevice.comp3AvgAvg, selectedDevice.comp4AvgAvg, selectedDevice.comp5AvgAvg, selectedDevice.comp6AvgAvg, selectedDevice.comp7AvgAvg, selectedDevice.comp8AvgAvg];
      List<String?> minTimes = [selectedDevice.comp1AvgMinTime, selectedDevice.comp2AvgMinTime, selectedDevice.comp3AvgMinTime, selectedDevice.comp4AvgMinTime, selectedDevice.comp5AvgMinTime, selectedDevice.comp6AvgMinTime, selectedDevice.comp7AvgMinTime, selectedDevice.comp8AvgMinTime];
      List<String?> maxTimes = [selectedDevice.comp1AvgMaxTime, selectedDevice.comp2AvgMaxTime, selectedDevice.comp3AvgMaxTime, selectedDevice.comp4AvgMaxTime, selectedDevice.comp5AvgMaxTime, selectedDevice.comp6AvgMaxTime, selectedDevice.comp7AvgMaxTime, selectedDevice.comp8AvgMaxTime];
      List<List<double?>> phases = [];
      for (int c = 1; c <= 8; c++) {
        phases.add([_getCompPhase(selectedDevice, c, 1), _getCompPhase(selectedDevice, c, 2), _getCompPhase(selectedDevice, c, 3)]);
      }
      temperatureRanges = List.generate(8, (i) {
        final avg = _compressorAvg(phases[i][0], phases[i][1], phases[i][2]);
        final isOn = avg != null && avg > 0.5;
        return TemperatureRange(
          sensor: '${_getLabel(selectedDevice, "comp_${i + 1}", "Compressor ${i + 1}")} Avg',
          current: avg,
          min: avgMins[i],
          max: avgMaxs[i],
          avg: avgAvgs[i],
          unit: 'A',
          status: isOn ? 'ON' : (avg != null ? 'OFF' : 'No Data'),
          minTimestamp: minTimes[i] != null ? DateTime.tryParse(minTimes[i]!) : null,
          maxTimestamp: maxTimes[i] != null ? DateTime.tryParse(maxTimes[i]!) : null,
        );
      });
    } else if (deviceType == 'device5') {
      // Device5: relay controller - show all 16 relays with duty cycle
      List<double?> pcts = [
        selectedDevice.relay1OnPct, selectedDevice.relay2OnPct, selectedDevice.relay3OnPct, selectedDevice.relay4OnPct,
        selectedDevice.relay5OnPct, selectedDevice.relay6OnPct, selectedDevice.relay7OnPct, selectedDevice.relay8OnPct,
        selectedDevice.relay9OnPct, selectedDevice.relay10OnPct, selectedDevice.relay11OnPct, selectedDevice.relay12OnPct,
        selectedDevice.relay13OnPct, selectedDevice.relay14OnPct, selectedDevice.relay15OnPct, selectedDevice.relay16OnPct,
      ];
      List<bool?> states = [
        selectedDevice.relay1, selectedDevice.relay2, selectedDevice.relay3, selectedDevice.relay4,
        selectedDevice.relay5, selectedDevice.relay6, selectedDevice.relay7, selectedDevice.relay8,
        selectedDevice.relay9, selectedDevice.relay10, selectedDevice.relay11, selectedDevice.relay12,
        selectedDevice.relay13, selectedDevice.relay14, selectedDevice.relay15, selectedDevice.relay16,
      ];
      temperatureRanges = List.generate(16, (i) {
        return TemperatureRange(
          sensor: 'Relay ${i + 1}',
          current: pcts[i],
          min: null,
          max: null,
          avg: null,
          unit: '%',
          status: states[i] == true ? 'Active' : 'Inactive',
        );
      });
    } else if (deviceType == 'device7') {
      // Device7: Bottle Vetting – tray weights + temperature
      temperatureRanges = [
        TemperatureRange(
          sensor: 'Tray 1 Weight',
          current: selectedDevice.tray1wt,
          min: null, max: null, avg: null,
          unit: 'kg',
          status: selectedDevice.tray1wt != null ? 'Active' : 'No Data',
        ),
        TemperatureRange(
          sensor: 'Tray 2 Weight',
          current: selectedDevice.tray2wt,
          min: null, max: null, avg: null,
          unit: 'kg',
          status: selectedDevice.tray2wt != null ? 'Active' : 'No Data',
        ),
        TemperatureRange(
          sensor: 'Tray 3 Weight',
          current: selectedDevice.tray3wt,
          min: null, max: null, avg: null,
          unit: 'kg',
          status: selectedDevice.tray3wt != null ? 'Active' : 'No Data',
        ),
        TemperatureRange(
          sensor: 'Tray 4 Weight',
          current: selectedDevice.tray4wt,
          min: null, max: null, avg: null,
          unit: 'kg',
          status: selectedDevice.tray4wt != null ? 'Active' : 'No Data',
        ),
        TemperatureRange(
          sensor: 'Fridge Temp',
          current: selectedDevice.bottleTemp,
          min: null, max: null, avg: null,
          unit: '°C',
          status: selectedDevice.bottleTemp != null ? 'Active' : 'No Data',
        ),
      ];
    } else if (deviceType == 'device6') {
      // Device6: pressure monitoring - all 8 sensors with min/max/timestamps/averages
      List<double?> vals = [selectedDevice.prs1, selectedDevice.prs2, selectedDevice.prs3, selectedDevice.prs4, selectedDevice.prs5, selectedDevice.prs6, selectedDevice.prs7, selectedDevice.prs8];
      List<double?> mins = [selectedDevice.prs1Min, selectedDevice.prs2Min, selectedDevice.prs3Min, selectedDevice.prs4Min, selectedDevice.prs5Min, selectedDevice.prs6Min, selectedDevice.prs7Min, selectedDevice.prs8Min];
      List<double?> maxs = [selectedDevice.prs1Max, selectedDevice.prs2Max, selectedDevice.prs3Max, selectedDevice.prs4Max, selectedDevice.prs5Max, selectedDevice.prs6Max, selectedDevice.prs7Max, selectedDevice.prs8Max];
      List<double?> avgs = [selectedDevice.prs1Avg, selectedDevice.prs2Avg, selectedDevice.prs3Avg, selectedDevice.prs4Avg, selectedDevice.prs5Avg, selectedDevice.prs6Avg, selectedDevice.prs7Avg, selectedDevice.prs8Avg];
      List<String?> minTs = [selectedDevice.prs1MinTime, selectedDevice.prs2MinTime, selectedDevice.prs3MinTime, selectedDevice.prs4MinTime, selectedDevice.prs5MinTime, selectedDevice.prs6MinTime, selectedDevice.prs7MinTime, selectedDevice.prs8MinTime];
      List<String?> maxTs = [selectedDevice.prs1MaxTime, selectedDevice.prs2MaxTime, selectedDevice.prs3MaxTime, selectedDevice.prs4MaxTime, selectedDevice.prs5MaxTime, selectedDevice.prs6MaxTime, selectedDevice.prs7MaxTime, selectedDevice.prs8MaxTime];
      temperatureRanges = List.generate(8, (i) {
        return TemperatureRange(
          sensor: 'Pressure ${i + 1}',
          current: vals[i],
          min: mins[i],
          max: maxs[i],
          avg: avgs[i],
          unit: 'psi',
          status: vals[i] != null ? 'Active' : 'No Data',
          minTimestamp: minTs[i] != null ? DateTime.tryParse(minTs[i]!) : null,
          maxTimestamp: maxTs[i] != null ? DateTime.tryParse(maxTs[i]!) : null,
        );
      });
    } else {
      // Device1: refrigeration (default)
      temperatureRanges = [
        TemperatureRange(
          sensor: 'Air Temperature',
          current: selectedDevice.temperatureAir,
          min: dailyData?.minTempAir,
          max: dailyData?.maxTempAir,
          avg: dailyData?.avgTempAir,
          status: _getTemperatureStatus(selectedDevice.temperatureAir, -25, 5),
          minTimestamp: dailyData?.minTempAirTimestamp,
          maxTimestamp: dailyData?.maxTempAirTimestamp,
        ),
        TemperatureRange(
          sensor: 'Coil Temperature',
          current: selectedDevice.temperatureCoil,
          min: dailyData?.minTempCoil,
          max: dailyData?.maxTempCoil,
          avg: dailyData?.avgTempCoil,
          status: _getTemperatureStatus(selectedDevice.temperatureCoil, -30, 10),
          minTimestamp: dailyData?.minTempCoilTimestamp,
          maxTimestamp: dailyData?.maxTempCoilTimestamp,
        ),
        TemperatureRange(
          sensor: 'Drain Temperature',
          current: selectedDevice.temperatureDrain,
          min: dailyData?.minTempDrain,
          max: dailyData?.maxTempDrain,
          avg: dailyData?.avgTempDrain,
          status: _getTemperatureStatus(selectedDevice.temperatureDrain, -20, 15),
          minTimestamp: dailyData?.minTempDrainTimestamp,
          maxTimestamp: dailyData?.maxTempDrainTimestamp,
        ),
      ];
    }
  }

  void _buildPressureMetrics() {
    // Check if we have required data
    if (latestDeviceDataList.isEmpty ||
        selectedDeviceId == null ||
        selectedDeviceId!.isEmpty) {
      pressureMetrics = PressureMetrics(
        lowSideCurrent: null,
        lowSideMin: null,
        lowSideMax: null,
        lowSideAvg: null,
        highSideCurrent: null,
        highSideMin: null,
        highSideMax: null,
        highSideAvg: null,
        status: 'No Data Available',
      );
      return;
    }

    // Find the daily data for the selected device
    final dailyData = dailyAggregatesList
        .where((data) => data.deviceId == selectedDeviceId)
        .firstOrNull;

    // Find the latest data for the selected device
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      pressureMetrics = PressureMetrics(
        lowSideCurrent: null,
        lowSideMin: null,
        lowSideMax: null,
        lowSideAvg: null,
        highSideCurrent: null,
        highSideMin: null,
        highSideMax: null,
        highSideAvg: null,
        status: 'Device Not Found',
      );
      return;
    }

    // --- FIX STARTS HERE: This is the missing part ---
    // Populate the pressureMetrics object with the fetched data
    pressureMetrics = PressureMetrics(
      // Low Side Pressure Data
      lowSideCurrent: selectedDevice.compressorLow,
      lowSideMin: dailyData?.minLowSidePressure,
      lowSideMax: dailyData?.maxLowSidePressure,
      lowSideAvg: dailyData?.avgLowSidePressure,
      lowSideMinTimestamp: dailyData?.minLowSidePressureTimestamp,
      lowSideMaxTimestamp: dailyData?.maxLowSidePressureTimestamp,

      // High Side Pressure Data
      highSideCurrent: selectedDevice.compressorHigh,
      highSideMin: dailyData?.minHighSidePressure,
      highSideMax: dailyData?.maxHighSidePressure,
      highSideAvg: dailyData?.avgHighSidePressure,
      highSideMinTimestamp: dailyData?.minHighSidePressureTimestamp,
      highSideMaxTimestamp: dailyData?.maxHighSidePressureTimestamp,

      // Overall Status
      status: _getPressureStatus(
          selectedDevice.compressorLow, selectedDevice.compressorHigh),
    );
    // --- FIX ENDS HERE ---
  }

  void _buildCompressorMetrics() {
    // Check if we have required data
    if (latestDeviceDataList.isEmpty ||
        selectedDeviceId == null ||
        selectedDeviceId!.isEmpty) {
      compressorMetrics = CompressorMetrics(
        avgAmp: null,
        maxAmp: null,
        ph1Amp: null,
        ph2Amp: null,
        ph3Amp: null,
        imbalance: null,
        runtimePercentage: null,
        onCount: null,
        status: 'No Data Available',
      );
      return;
    }

    final dailyData = dailyAggregatesList
        .where((d) => d.deviceId == selectedDeviceId)
        .firstOrNull;

    // Find the selected device safely
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      compressorMetrics = CompressorMetrics(
        avgAmp: null,
        maxAmp: null,
        ph1Amp: null,
        ph2Amp: null,
        ph3Amp: null,
        imbalance: null,
        runtimePercentage: null,
        onCount: null,
        status: 'Device Not Found',
      );
      return;
    }

    compressorMetrics = CompressorMetrics(
      avgAmp: selectedDevice.avgCompAmp ?? dailyData?.avgCompAmp,
      maxAmp: selectedDevice.maxCompAmp ?? dailyData?.maxCompAmp,
      ph1Amp: selectedDevice.compAmpPh1,
      ph2Amp: selectedDevice.compAmpPh2,
      ph3Amp: selectedDevice.compAmpPh3,
      imbalance: selectedDevice.ampImbalance,
      runtimePercentage: dailyData?.compressorRuntimePercentage,
      onCount: dailyData?.compressorOnCount,
      status: _getCompressorStatus(
          selectedDevice.avgCompAmp, selectedDevice.ampImbalance),
    );
  }

  void _buildEnhancedSummaryCards() {
    // Check if we have required data
    if (latestDeviceDataList.isEmpty ||
        selectedDeviceId == null ||
        selectedDeviceId!.isEmpty) {
      enhancedSummaryCards = [
        EnhancedSummaryCard(
          title: 'Performance Score',
          value: '--',
          unit: '/100',
          subtitle: 'No Data Available',
          trend: 'Unknown',
          trendDirection: 'stable',
          cardColor: Tone.bg(Colors.grey[200]),
          accentColor: Tone.auto(Colors.grey),
          icon: FontAwesomeIcons.chartLine,
          alerts: null,
        ),
        EnhancedSummaryCard(
          title: 'Air Temperature',
          value: '--',
          unit: '°C',
          subtitle: 'No data available',
          trend: 'Unknown',
          trendDirection: 'stable',
          cardColor: Tone.bg(Colors.grey[200]),
          accentColor: Tone.auto(Colors.grey),
          icon: FontAwesomeIcons.snowflake,
        ),
        // Add more empty cards as needed...
      ];
      return;
    }

    // Find the selected device safely
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      enhancedSummaryCards = [
        EnhancedSummaryCard(
          title: 'Device Not Found',
          value: '--',
          unit: '',
          subtitle: 'Selected device not available',
          trend: 'Unknown',
          trendDirection: 'stable',
          cardColor: Tone.bg(Colors.red[100]),
          accentColor: Tone.auto(Colors.red),
          icon: FontAwesomeIcons.exclamationTriangle,
          alerts: null,
        ),
      ];
      return;
    }

    final dailyData = dailyAggregatesList
        .where((d) => d.deviceId == selectedDeviceId)
        .firstOrNull;

    // Get device type and build appropriate cards
    final deviceType = selectedDevice.resolvedDeviceType;

    if (deviceType == 'device2') {
      // Device 2: Multi-zone temperature monitoring
      enhancedSummaryCards = _buildDevice2SummaryCards(selectedDevice);
    } else if (deviceType == 'device3') {
      // Device 3: Ice machine monitoring
      enhancedSummaryCards = _buildDevice3SummaryCards(selectedDevice);
    } else if (deviceType == 'device4') {
      // Device 4: Multi-compressor amp monitoring
      enhancedSummaryCards = _buildDevice4SummaryCards(selectedDevice);
    } else if (deviceType == 'device5') {
      // Device 5: Relay controller
      enhancedSummaryCards = _buildDevice5SummaryCards(selectedDevice);
    } else if (deviceType == 'device6') {
      // Device 6: Pressure monitoring
      enhancedSummaryCards = _buildDevice6SummaryCards(selectedDevice);
    } else if (deviceType == 'device7') {
      // Device 7: Bottle Vetting System
      enhancedSummaryCards = _buildDevice7SummaryCards(selectedDevice);
    } else {
      // Device 1: Refrigeration unit (default)
      enhancedSummaryCards = _buildDevice1SummaryCards(selectedDevice, dailyData);
    }
  }

  // Device 1 Summary Cards (Refrigeration units)
  List<EnhancedSummaryCard> _buildDevice1SummaryCards(LatestDeviceData selectedDevice, DailyAggregate? dailyData) {
    return [
      EnhancedSummaryCard(
        title: 'Door Analysis',
        value: selectedDevice.door == false ? "Door Closed" : "Door Opened",
        unit: "",
        subtitle: selectedDevice.door == false
            ? "The door is currently closed"
            : "The door is currently opened",
        trend: '',
        trendDirection: '',
        cardColor:
            _getPerformanceCardColor(selectedDevice.performanceScore ?? 0),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.chartLine,
        alerts: [],
      ),
      EnhancedSummaryCard(
        title: 'Air Temperature',
        value: '${selectedDevice.temperatureAir?.toStringAsFixed(1) ?? '--'}',
        unit: '°C',
        subtitle:
            'Range: ${dailyData?.minTempAir?.toStringAsFixed(1) ?? '--'} to ${dailyData?.maxTempAir?.toStringAsFixed(1) ?? '--'}°C',
        trend:
            _getTempTrend(selectedDevice.temperatureAir, dailyData?.avgTempAir),
        trendDirection: _getTempTrendDirection(
            selectedDevice.temperatureAir, dailyData?.avgTempAir),
        cardColor: const Color(0XFFF4F4F4),
        accentColor: _getTemperatureColor(selectedDevice.temperatureAir),
        icon: FontAwesomeIcons.snowflake,
      ),
      EnhancedSummaryCard(
        title: 'System Efficiency',
        value: '${selectedDevice.efficiencyRatio?.toStringAsFixed(2) ?? '--'}',
        unit: 'kW/°C',
        subtitle: 'Energy consumption ratio',
        trend: 'Optimized',
        trendDirection: 'stable',
        cardColor: const Color(0XccF4F4F4),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.leaf,
      ),
      EnhancedSummaryCard(
        title: 'Runtime Today',
        value:
            '${dailyData?.compressorRuntimePercentage?.toStringAsFixed(1) ?? '--'}',
        unit: '%',
        subtitle: '${dailyData?.compressorOnCount ?? 0} cycles',
        trend: 'Normal range',
        trendDirection: 'stable',
        cardColor: const Color(0Xcc3C514933),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.clock,
      ),
      EnhancedSummaryCard(
        title: 'Pressure Status',
        value: '${selectedDevice.compressorHigh?.toStringAsFixed(0) ?? '--'}',
        unit: 'psi',
        subtitle:
            'Low: ${selectedDevice.compressorLow?.toStringAsFixed(0) ?? '--'} psi',
        trend: pressureMetrics?.status ?? 'Unknown',
        trendDirection:
            _getPressureTrendDirection(selectedDevice.compressorHigh),
        cardColor: const Color(0XccF4F4F4),
        accentColor: _getPressureColor(selectedDevice.compressorHigh),
        icon: FontAwesomeIcons.gaugeHigh,
      ),
    ];
  }

  // Device 2 Summary Cards (Multi-zone temperature monitoring)
  List<EnhancedSummaryCard> _buildDevice2SummaryCards(LatestDeviceData selectedDevice) {
    final avgTemp = selectedDevice.device2AvgTemp;
    final temps = [
      selectedDevice.temp1, selectedDevice.temp2, selectedDevice.temp3, selectedDevice.temp4,
      selectedDevice.temp5, selectedDevice.temp6, selectedDevice.temp7, selectedDevice.temp8,
    ].whereType<double>().toList();

    final minTemp = temps.isNotEmpty ? temps.reduce((a, b) => a < b ? a : b) : null;
    final maxTemp = temps.isNotEmpty ? temps.reduce((a, b) => a > b ? a : b) : null;
    final activeZones = temps.length;

    return [
      EnhancedSummaryCard(
        title: 'Average Temperature',
        value: '${avgTemp?.toStringAsFixed(1) ?? '--'}',
        unit: '°C',
        subtitle: 'Across $activeZones active zones',
        trend: avgTemp != null && avgTemp < 5 ? 'Normal' : 'Check zones',
        trendDirection: avgTemp != null && avgTemp < 5 ? 'stable' : 'up',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: _getTemperatureColor(avgTemp),
        icon: FontAwesomeIcons.thermometerHalf,
        alerts: [],
      ),
      EnhancedSummaryCard(
        title: 'Min Temperature',
        value: '${minTemp?.toStringAsFixed(1) ?? '--'}',
        unit: '°C',
        subtitle: 'Lowest zone reading',
        trend: 'Coldest zone',
        trendDirection: 'down',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: Tone.auto(Colors.blue),
        icon: FontAwesomeIcons.snowflake,
      ),
      EnhancedSummaryCard(
        title: 'Max Temperature',
        value: '${maxTemp?.toStringAsFixed(1) ?? '--'}',
        unit: '°C',
        subtitle: 'Highest zone reading',
        trend: maxTemp != null && maxTemp > 5 ? 'Above threshold' : 'Normal',
        trendDirection: maxTemp != null && maxTemp > 5 ? 'up' : 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: maxTemp != null && maxTemp > 5 ? Tone.auto(Colors.red) : Constants.ctaColorLight,
        icon: FontAwesomeIcons.temperatureHigh,
      ),
      EnhancedSummaryCard(
        title: 'Active Zones',
        value: '$activeZones',
        unit: '/8',
        subtitle: 'Temperature sensors online',
        trend: activeZones == 8 ? 'All zones active' : '${8 - activeZones} zones offline',
        trendDirection: activeZones == 8 ? 'stable' : 'down',
        cardColor: const Color(0XccF4F4F4),
        accentColor: activeZones == 8 ? Constants.ctaColorLight : Tone.auto(Colors.orange),
        icon: FontAwesomeIcons.chartArea,
      ),
      EnhancedSummaryCard(
        title: 'Temperature Spread',
        value: minTemp != null && maxTemp != null ? '${(maxTemp - minTemp).toStringAsFixed(1)}' : '--',
        unit: '°C',
        subtitle: 'Difference between zones',
        trend: minTemp != null && maxTemp != null && (maxTemp - minTemp) < 5 ? 'Balanced' : 'Check distribution',
        trendDirection: 'stable',
        cardColor: const Color(0XccF4F4F4),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.balanceScale,
      ),
    ];
  }

  // Device 3 Summary Cards (Ice machine monitoring)
  List<EnhancedSummaryCard> _buildDevice3SummaryCards(LatestDeviceData selectedDevice) {
    return [
      EnhancedSummaryCard(
        title: 'Ice Temperature',
        value: '${selectedDevice.iceTemp?.toStringAsFixed(1) ?? '--'}',
        unit: '°C',
        subtitle: 'Current ice bin temperature',
        trend: selectedDevice.iceTemp == null ? 'No valid reading' : selectedDevice.iceTemp != null && selectedDevice.iceTemp! < -5 ? 'Optimal' : 'Check cooling',
        trendDirection: selectedDevice.iceTemp != null && selectedDevice.iceTemp! < -5 ? 'stable' : 'up',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: _getTemperatureColor(selectedDevice.iceTemp),
        icon: FontAwesomeIcons.icicles,
        alerts: [],
      ),
      EnhancedSummaryCard(
        title: 'High Side Temp',
        value: '${selectedDevice.hsTemp?.toStringAsFixed(1) ?? '--'}',
        unit: '°C',
        subtitle: 'Compressor discharge',
        trend: selectedDevice.hsTemp == null ? 'No valid reading' : selectedDevice.hsTemp != null && selectedDevice.hsTemp! < 60 ? 'Normal' : 'High',
        trendDirection: selectedDevice.hsTemp != null && selectedDevice.hsTemp! < 60 ? 'stable' : 'up',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: selectedDevice.hsTemp != null && selectedDevice.hsTemp! > 60 ? Tone.auto(Colors.red) : Constants.ctaColorLight,
        icon: FontAwesomeIcons.temperatureHigh,
      ),
      EnhancedSummaryCard(
        title: 'Low Side Temp',
        value: '${selectedDevice.lsTemp?.toStringAsFixed(1) ?? '--'}',
        unit: '°C',
        subtitle: 'Evaporator temperature',
        trend: selectedDevice.lsTemp == null ? 'No valid reading' : selectedDevice.lsTemp != null && selectedDevice.lsTemp! < 0 ? 'Normal' : 'Check',
        trendDirection: 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: Tone.auto(Colors.blue),
        icon: FontAwesomeIcons.temperatureLow,
      ),
      EnhancedSummaryCard(
        title: 'Harvest Switch',
        value: selectedDevice.harvsw == true ? 'Active' : 'Inactive',
        unit: '',
        subtitle: selectedDevice.harvsw == true ? 'Ice harvesting in progress' : 'Ice forming',
        trend: selectedDevice.harvsw == true ? 'Harvesting' : 'Building',
        trendDirection: 'stable',
        cardColor: const Color(0XccF4F4F4),
        accentColor: selectedDevice.harvsw == true ? Tone.auto(Colors.orange) : Constants.ctaColorLight,
        icon: FontAwesomeIcons.cogs,
      ),
      EnhancedSummaryCard(
        title: 'Water Level',
        value: '${selectedDevice.wtrlvl?.toStringAsFixed(0) ?? '--'}',
        unit: '%',
        subtitle: 'Water reservoir level',
        trend: selectedDevice.wtrlvl != null && selectedDevice.wtrlvl! > 20 ? 'Adequate' : 'Low - refill soon',
        trendDirection: selectedDevice.wtrlvl != null && selectedDevice.wtrlvl! > 20 ? 'stable' : 'down',
        cardColor: const Color(0XccF4F4F4),
        accentColor: selectedDevice.wtrlvl != null && selectedDevice.wtrlvl! > 20 ? Constants.ctaColorLight : Tone.auto(Colors.orange),
        icon: FontAwesomeIcons.water,
      ),
      EnhancedSummaryCard(
        title: 'Amps',
        value: '${selectedDevice.amps?.toStringAsFixed(1) ?? '--'}',
        unit: 'A',
        subtitle: 'Compressor current draw',
        trend: selectedDevice.amps == null ? 'No valid reading' : selectedDevice.amps != null && selectedDevice.amps! < 10 ? 'Normal' : 'High',
        trendDirection: selectedDevice.amps != null && selectedDevice.amps! < 10 ? 'stable' : 'up',
        cardColor: const Color(0XccF4F4F4),
        accentColor: selectedDevice.amps != null && selectedDevice.amps! < 10 ? Constants.ctaColorLight : Tone.auto(Colors.orange),
        icon: FontAwesomeIcons.bolt,
      ),
      EnhancedSummaryCard(
        title: 'Power Usage',
        value: '${selectedDevice.powerKw?.toStringAsFixed(2) ?? '--'}',
        unit: 'kW',
        subtitle: selectedDevice.dailyCostEstimate != null
            ? 'R${selectedDevice.dailyCostEstimate!.toStringAsFixed(2)}/day est.'
            : 'Cost unavailable',
        trend: selectedDevice.powerKw == null ? 'No valid reading' : selectedDevice.powerKw != null && selectedDevice.powerKw! < 2.0 ? 'Normal' : 'High',
        trendDirection: selectedDevice.powerKw != null && selectedDevice.powerKw! < 2.0 ? 'stable' : 'up',
        cardColor: const Color(0XccF4F4F4),
        accentColor: selectedDevice.powerKw != null && selectedDevice.powerKw! < 2.0 ? Constants.ctaColorLight : Tone.auto(Colors.orange),
        icon: FontAwesomeIcons.plug,
      ),
    ];
  }

  // Helper to compute compressor phase average
  double? _compressorAvg(double? ph1, double? ph2, double? ph3) {
    final valid = [ph1, ph2, ph3].whereType<double>().toList();
    if (valid.isEmpty) return null;
    return valid.reduce((a, b) => a + b) / valid.length;
  }

  // Device 4 Summary Cards (Multi-Compressor Amp Monitoring)
  List<EnhancedSummaryCard> _buildDevice4SummaryCards(LatestDeviceData selectedDevice) {
    final compAvgs = <double>[];
    for (int c = 1; c <= 8; c++) {
      final ph1 = _getCompPhase(selectedDevice, c, 1);
      final ph2 = _getCompPhase(selectedDevice, c, 2);
      final ph3 = _getCompPhase(selectedDevice, c, 3);
      final avg = _compressorAvg(ph1, ph2, ph3);
      if (avg != null) compAvgs.add(avg);
    }
    final overallAvg = compAvgs.isNotEmpty ? compAvgs.reduce((a, b) => a + b) / compAvgs.length : null;
    final maxAmp = compAvgs.isNotEmpty ? compAvgs.reduce((a, b) => a > b ? a : b) : null;
    final activeCount = compAvgs.where((v) => v > 0.5).length;

    return [
      EnhancedSummaryCard(
        title: 'Overall Avg Amp',
        value: overallAvg?.toStringAsFixed(1) ?? '--',
        unit: 'A',
        subtitle: '${activeCount}/8 compressors active',
        trend: activeCount == 8 ? 'All Running' : '$activeCount Active',
        trendDirection: 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.bolt,
        alerts: [],
      ),
      EnhancedSummaryCard(
        title: 'Peak Amp',
        value: maxAmp?.toStringAsFixed(1) ?? '--',
        unit: 'A',
        subtitle: 'Highest compressor average',
        trend: maxAmp != null && maxAmp > 20 ? 'High Load' : 'Normal',
        trendDirection: maxAmp != null && maxAmp > 20 ? 'up' : 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: maxAmp != null && maxAmp > 20 ? Tone.auto(Colors.orange) : Constants.ctaColorLight,
        icon: FontAwesomeIcons.chartBar,
      ),
      EnhancedSummaryCard(
        title: 'Active Compressors',
        value: '$activeCount',
        unit: '/8',
        subtitle: 'Compressors drawing current',
        trend: activeCount == 8 ? 'Full capacity' : '${8 - activeCount} idle',
        trendDirection: 'stable',
        cardColor: const Color(0XccF4F4F4),
        accentColor: activeCount == 8 ? Constants.ctaColorLight : Tone.auto(Colors.orange),
        icon: FontAwesomeIcons.cogs,
      ),
      EnhancedSummaryCard(
        title: 'Total Power',
        value: selectedDevice.totalPowerKw?.toStringAsFixed(1) ?? '--',
        unit: 'kW',
        subtitle: selectedDevice.dailyCostEstimateD4 != null ? 'Est. R${selectedDevice.dailyCostEstimateD4!.toStringAsFixed(0)}/day' : '',
        trend: selectedDevice.totalPowerKw != null && selectedDevice.totalPowerKw! > 0 ? 'Drawing power' : 'No load',
        trendDirection: 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.plug,
      ),
      () {
        final imbalances = <double>[
          if (selectedDevice.comp1PhaseImbalancePct != null) selectedDevice.comp1PhaseImbalancePct!,
          if (selectedDevice.comp2PhaseImbalancePct != null) selectedDevice.comp2PhaseImbalancePct!,
          if (selectedDevice.comp3PhaseImbalancePct != null) selectedDevice.comp3PhaseImbalancePct!,
          if (selectedDevice.comp4PhaseImbalancePct != null) selectedDevice.comp4PhaseImbalancePct!,
          if (selectedDevice.comp5PhaseImbalancePct != null) selectedDevice.comp5PhaseImbalancePct!,
          if (selectedDevice.comp6PhaseImbalancePct != null) selectedDevice.comp6PhaseImbalancePct!,
          if (selectedDevice.comp7PhaseImbalancePct != null) selectedDevice.comp7PhaseImbalancePct!,
          if (selectedDevice.comp8PhaseImbalancePct != null) selectedDevice.comp8PhaseImbalancePct!,
        ];
        final worst = imbalances.isNotEmpty ? imbalances.reduce((a, b) => a > b ? a : b) : null;
        return EnhancedSummaryCard(
          title: 'Phase Balance',
          value: worst?.toStringAsFixed(1) ?? '--',
          unit: '%',
          subtitle: 'Worst phase imbalance',
          trend: worst != null && worst > 10 ? 'Warning' : 'Balanced',
          trendDirection: worst != null && worst > 10 ? 'up' : 'stable',
          cardColor: const Color(0XccF4F4F4),
          accentColor: worst != null && worst > 10 ? Tone.auto(Colors.orange) : Constants.ctaColorLight,
          icon: FontAwesomeIcons.balanceScale,
        );
      }(),
    ];
  }

  // Helper to get compressor phase value from LatestDeviceData
  double? _getCompPhase(LatestDeviceData d, int comp, int phase) {
    switch (comp * 10 + phase) {
      case 11: return d.comp1ph1;
      case 12: return d.comp1ph2;
      case 13: return d.comp1ph3;
      case 21: return d.comp2ph1;
      case 22: return d.comp2ph2;
      case 23: return d.comp2ph3;
      case 31: return d.comp3ph1;
      case 32: return d.comp3ph2;
      case 33: return d.comp3ph3;
      case 41: return d.comp4ph1;
      case 42: return d.comp4ph2;
      case 43: return d.comp4ph3;
      case 51: return d.comp5ph1;
      case 52: return d.comp5ph2;
      case 53: return d.comp5ph3;
      case 61: return d.comp6ph1;
      case 62: return d.comp6ph2;
      case 63: return d.comp6ph3;
      case 71: return d.comp7ph1;
      case 72: return d.comp7ph2;
      case 73: return d.comp7ph3;
      case 81: return d.comp8ph1;
      case 82: return d.comp8ph2;
      case 83: return d.comp8ph3;
      default: return null;
    }
  }

  // Device 5 Summary Cards (Relay Controller)
  List<EnhancedSummaryCard> _buildDevice5SummaryCards(LatestDeviceData selectedDevice) {
    final relays = <bool?>[
      selectedDevice.relay1, selectedDevice.relay2, selectedDevice.relay3, selectedDevice.relay4,
      selectedDevice.relay5, selectedDevice.relay6, selectedDevice.relay7, selectedDevice.relay8,
      selectedDevice.relay9, selectedDevice.relay10, selectedDevice.relay11, selectedDevice.relay12,
      selectedDevice.relay13, selectedDevice.relay14, selectedDevice.relay15, selectedDevice.relay16,
    ];
    final onCount = relays.where((r) => r == true).length;
    final offCount = relays.where((r) => r == false).length;

    return [
      EnhancedSummaryCard(
        title: 'Relays ON',
        value: '$onCount',
        unit: '/16',
        subtitle: 'Currently energized relays',
        trend: onCount > 0 ? 'Active' : 'All OFF',
        trendDirection: 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: onCount > 0 ? Constants.ctaColorLight : Tone.auto(Colors.grey),
        icon: FontAwesomeIcons.toggleOn,
        alerts: [],
      ),
      EnhancedSummaryCard(
        title: 'Relays OFF',
        value: '$offCount',
        unit: '/16',
        subtitle: 'Currently de-energized relays',
        trend: offCount == 16 ? 'All Idle' : '$offCount Idle',
        trendDirection: 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: Tone.auto(Colors.grey),
        icon: FontAwesomeIcons.toggleOff,
      ),
      EnhancedSummaryCard(
        title: 'Duty Overview',
        value: '${(onCount / 16 * 100).toStringAsFixed(0)}',
        unit: '%',
        subtitle: 'Relay utilization rate',
        trend: onCount > 8 ? 'High Load' : 'Normal',
        trendDirection: onCount > 12 ? 'up' : 'stable',
        cardColor: const Color(0XccF4F4F4),
        accentColor: onCount > 12 ? Tone.auto(Colors.orange) : Constants.ctaColorLight,
        icon: FontAwesomeIcons.chartPie,
      ),
      () {
        // Most Active Relay - find relay with highest duty cycle
        final dutyCycles = [
          selectedDevice.relay1OnPct, selectedDevice.relay2OnPct, selectedDevice.relay3OnPct, selectedDevice.relay4OnPct,
          selectedDevice.relay5OnPct, selectedDevice.relay6OnPct, selectedDevice.relay7OnPct, selectedDevice.relay8OnPct,
          selectedDevice.relay9OnPct, selectedDevice.relay10OnPct, selectedDevice.relay11OnPct, selectedDevice.relay12OnPct,
          selectedDevice.relay13OnPct, selectedDevice.relay14OnPct, selectedDevice.relay15OnPct, selectedDevice.relay16OnPct,
        ];
        double maxDuty = 0;
        int maxIdx = 0;
        for (int i = 0; i < dutyCycles.length; i++) {
          if ((dutyCycles[i] ?? 0) > maxDuty) {
            maxDuty = dutyCycles[i]!;
            maxIdx = i + 1;
          }
        }
        return EnhancedSummaryCard(
          title: 'Most Active Relay',
          value: maxDuty > 0 ? 'Relay $maxIdx' : '--',
          unit: '',
          subtitle: maxDuty > 0 ? '${maxDuty.toStringAsFixed(1)}% duty cycle' : 'No activity',
          trend: maxDuty > 80 ? 'Heavy use' : 'Normal',
          trendDirection: maxDuty > 80 ? 'up' : 'stable',
          cardColor: const Color(0XFFF4F4F4),
          accentColor: maxDuty > 80 ? Tone.auto(Colors.orange) : Constants.ctaColorLight,
          icon: FontAwesomeIcons.star,
        );
      }(),
      () {
        // Avg Duty Cycle across all relays
        final dutyCycles = [
          selectedDevice.relay1OnPct, selectedDevice.relay2OnPct, selectedDevice.relay3OnPct, selectedDevice.relay4OnPct,
          selectedDevice.relay5OnPct, selectedDevice.relay6OnPct, selectedDevice.relay7OnPct, selectedDevice.relay8OnPct,
          selectedDevice.relay9OnPct, selectedDevice.relay10OnPct, selectedDevice.relay11OnPct, selectedDevice.relay12OnPct,
          selectedDevice.relay13OnPct, selectedDevice.relay14OnPct, selectedDevice.relay15OnPct, selectedDevice.relay16OnPct,
        ].whereType<double>().toList();
        final avgDuty = dutyCycles.isNotEmpty ? dutyCycles.reduce((a, b) => a + b) / dutyCycles.length : null;
        return EnhancedSummaryCard(
          title: 'Avg Duty Cycle',
          value: avgDuty?.toStringAsFixed(1) ?? '--',
          unit: '%',
          subtitle: 'Average relay utilization',
          trend: avgDuty != null && avgDuty > 50 ? 'High' : 'Normal',
          trendDirection: avgDuty != null && avgDuty > 50 ? 'up' : 'stable',
          cardColor: const Color(0XccF4F4F4),
          accentColor: avgDuty != null && avgDuty > 50 ? Tone.auto(Colors.orange) : Constants.ctaColorLight,
          icon: FontAwesomeIcons.percentage,
        );
      }(),
    ];
  }

  // Device 6 Summary Cards (Pressure Monitoring)
  List<EnhancedSummaryCard> _buildDevice6SummaryCards(LatestDeviceData selectedDevice) {
    final pressures = [
      selectedDevice.prs1, selectedDevice.prs2, selectedDevice.prs3, selectedDevice.prs4,
      selectedDevice.prs5, selectedDevice.prs6, selectedDevice.prs7, selectedDevice.prs8,
    ].whereType<double>().toList();
    final avgPrs = pressures.isNotEmpty ? pressures.reduce((a, b) => a + b) / pressures.length : null;
    final maxPrs = pressures.isNotEmpty ? pressures.reduce((a, b) => a > b ? a : b) : null;
    final minPrs = pressures.isNotEmpty ? pressures.reduce((a, b) => a < b ? a : b) : null;

    return [
      EnhancedSummaryCard(
        title: 'Avg Pressure',
        value: avgPrs?.toStringAsFixed(2) ?? '--',
        unit: 'psi',
        subtitle: '${pressures.length}/8 sensors active',
        trend: avgPrs != null ? 'Monitoring' : 'No Data',
        trendDirection: 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.tachometerAlt,
        alerts: [],
      ),
      EnhancedSummaryCard(
        title: 'Peak Pressure',
        value: maxPrs?.toStringAsFixed(2) ?? '--',
        unit: 'psi',
        subtitle: 'Highest sensor reading',
        trend: maxPrs != null && maxPrs > 5 ? 'High' : 'Normal',
        trendDirection: maxPrs != null && maxPrs > 5 ? 'up' : 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: maxPrs != null && maxPrs > 5 ? Tone.auto(Colors.orange) : Constants.ctaColorLight,
        icon: FontAwesomeIcons.arrowUp,
      ),
      EnhancedSummaryCard(
        title: 'Min Pressure',
        value: minPrs?.toStringAsFixed(2) ?? '--',
        unit: 'psi',
        subtitle: 'Lowest sensor reading',
        trend: minPrs != null && minPrs < 1 ? 'Low' : 'Normal',
        trendDirection: minPrs != null && minPrs < 1 ? 'down' : 'stable',
        cardColor: const Color(0XccF4F4F4),
        accentColor: minPrs != null && minPrs < 1 ? Tone.auto(Colors.red) : Constants.ctaColorLight,
        icon: FontAwesomeIcons.arrowDown,
      ),
      () {
        // Pressure Spread: max - min across all sensors
        final spread = (maxPrs != null && minPrs != null) ? (maxPrs - minPrs) : null;
        return EnhancedSummaryCard(
          title: 'Pressure Spread',
          value: spread?.toStringAsFixed(2) ?? '--',
          unit: 'psi',
          subtitle: 'Max - Min range across sensors',
          trend: spread != null && spread > 2 ? 'Wide range' : 'Stable',
          trendDirection: spread != null && spread > 2 ? 'up' : 'stable',
          cardColor: const Color(0XFFF4F4F4),
          accentColor: spread != null && spread > 2 ? Tone.auto(Colors.orange) : Constants.ctaColorLight,
          icon: FontAwesomeIcons.rulerHorizontal,
        );
      }(),
    ];
  }

  // Device 7 Summary Cards (Bottle Vetting System)
  List<EnhancedSummaryCard> _buildDevice7SummaryCards(LatestDeviceData d) {
    final rate = d.verificationRate ?? 0.0;
    final scansIn = d.scansInToday ?? 0;
    final scansOut = d.scansOutToday ?? 0;
    final activeScans = d.activeScansToday ?? (scansIn - scansOut).clamp(0, double.maxFinite).toInt();
    final totalBottles = d.totalBottlesToday ?? 0;
    return [
      EnhancedSummaryCard(
        title: 'Today\'s Scans',
        value: '$activeScans',
        unit: 'active',
        subtitle: '$scansIn scans in · $scansOut scans out',
        trend: activeScans > 0 ? 'Active' : 'No Activity',
        trendDirection: 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.qrcode,
        alerts: [],
      ),
      EnhancedSummaryCard(
        title: 'Auth Rate',
        value: '${rate.toStringAsFixed(1)}',
        unit: '%',
        subtitle: rate >= 90 ? 'Excellent – minimal counterfeit risk'
            : rate >= 70 ? 'Warning – check suspect bottles'
            : 'Critical – high counterfeit risk',
        trend: rate >= 90 ? 'Good' : rate >= 70 ? 'Warning' : 'Critical',
        trendDirection: rate >= 90 ? 'stable' : 'down',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: rate >= 90 ? Tone.auto(Colors.green) : rate >= 70 ? Tone.auto(Colors.orange) : Tone.auto(Colors.red),
        icon: FontAwesomeIcons.shieldAlt,
        alerts: rate < 70 ? ['High counterfeit risk detected'] : [],
      ),
      EnhancedSummaryCard(
        title: 'Total Bottles',
        value: '$totalBottles',
        unit: '',
        subtitle: totalBottles > 0 ? 'Unique bottles scanned today' : 'No bottles scanned',
        trend: totalBottles > 0 ? 'Active' : 'No Activity',
        trendDirection: 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: Constants.ctaColorLight,
        icon: FontAwesomeIcons.wineBottle,
        alerts: [],
      ),
      EnhancedSummaryCard(
        title: 'Fridge Temperature',
        value: d.bottleTemp?.toStringAsFixed(1) ?? '--',
        unit: '°C',
        subtitle: d.bottleTemp != null
            ? (d.bottleTemp! <= 4 ? 'Optimal cold chain' : d.bottleTemp! <= 8 ? 'Slightly warm' : 'Temperature alert')
            : 'No reading',
        trend: d.bottleTemp != null && d.bottleTemp! <= 4 ? 'Normal' : 'Check',
        trendDirection: d.bottleTemp != null && d.bottleTemp! > 8 ? 'up' : 'stable',
        cardColor: const Color(0XFFF4F4F4),
        accentColor: d.bottleTemp != null && d.bottleTemp! <= 4 ? Tone.auto(Colors.blue)
            : d.bottleTemp != null && d.bottleTemp! <= 8 ? Tone.auto(Colors.orange)
            : Tone.auto(Colors.red),
        icon: FontAwesomeIcons.thermometerHalf,
        alerts: d.bottleTemp != null && d.bottleTemp! > 8 ? ['Temperature above safe limit'] : [],
      ),
    ];
  }

// Detailed Temperature Metrics with timestamps
  String _getAnalyticsTitle() {
    final deviceType = _getSelectedDeviceType();
    switch (deviceType) {
      case 'device4': return 'Compressor Amp Analysis';
      case 'device5': return 'Relay Status & Duty Cycle';
      case 'device6': return 'Pressure Sensor Analysis';
      case 'device7': return 'Bottle Scan & Weight Analysis';
      default: return 'Temperature Analytics';
    }
  }

  String _getDetailedAnalysisTitle() {
    final deviceType = _getSelectedDeviceType();
    switch (deviceType) {
      case 'device4': return 'Detailed Compressor Amp Analysis';
      case 'device5': return 'Detailed Relay Analysis';
      case 'device6': return 'Detailed Pressure Analysis';
      case 'device7': return 'Bottle Vetting – Tray & Scan Details';
      default: return 'Detailed Temperature Analysis';
    }
  }

  Widget _buildDetailedTemperatureMetrics() {
    if (temperatureRanges == null || temperatureRanges!.isEmpty) {
      return _buildEmptyDetailedTemperatureView();
    }

    final isMobile = _isMobile(context);

    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: isMobile ? 8 : 16),
          Text(
            _getDetailedAnalysisTitle(),
            style: GoogleFonts.inter(
              fontSize: isMobile ? 16 : 20,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.grey.shade800),
            ),
          ),
          SizedBox(height: isMobile ? 12 : 16),
          (temperatureRanges == null || temperatureRanges!.isEmpty)
              ? _buildEmptyAnalyticsView()
              : Container(
                  margin: EdgeInsets.all(0),
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Tone.bg(Colors.grey.shade300),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getAnalyticsTitle(),
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 14 : 18,
                            fontWeight: FontWeight.w600,
                            color: Tone.fg(Colors.grey.shade800),
                          ),
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        isMobile
                            ? Column(
                                children: [
                                  _buildTemperatureSpreadCard(),
                                  SizedBox(height: 12),
                                  _buildTemperatureStabilityCard(),
                                  SizedBox(height: 12),
                                  _buildTemperatureAlertsCard(),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(
                                      child: _buildTemperatureSpreadCard()),
                                  SizedBox(width: 12),
                                  Expanded(
                                      child: _buildTemperatureStabilityCard()),
                                  SizedBox(width: 12),
                                  Expanded(
                                      child: _buildTemperatureAlertsCard()),
                                ],
                              ),
                      ]),
                ),
          SizedBox(height: isMobile ? 12 : 16),
          // Dynamic grid layout for temperature/sensor cards (handles 3, 8, or 16 cards)
          temperatureRanges!.length <= 3
              ? (isMobile
                  ? Column(
                      children: [
                        for (int i = 0; i < temperatureRanges!.length; i++) ...[
                          if (i > 0) SizedBox(height: 12),
                          _buildDetailedTemperatureCard(temperatureRanges![i]),
                        ],
                      ],
                    )
                  : Row(
                      children: [
                        for (int i = 0; i < temperatureRanges!.length; i++) ...[
                          if (i > 0) SizedBox(width: 16),
                          Expanded(child: _buildDetailedTemperatureCard(temperatureRanges![i])),
                        ],
                      ],
                    ))
              : _readingGrid(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  crossAxisCount: isMobile ? 1 : (temperatureRanges!.length > 8 ? 4 : 3),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: isMobile ? 2.0 : 0.85,
                  children: temperatureRanges!.map((r) => _buildDetailedTemperatureCard(r)).toList(),
                )
        ],
      ),
    );
  }

// Detailed Pressure Metrics with timestamps
  Widget _buildDetailedPressureMetrics() {
    if (pressureMetrics == null) {
      return _buildEmptyDetailedPressureView();
    }

    final isMobile = _isMobile(context);

    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: isMobile ? 8 : 16),
          Text(
            'Detailed Pressure Analysis',
            style: GoogleFonts.inter(
              fontSize: isMobile ? 16 : 20,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.grey.shade800),
            ),
          ),
          SizedBox(height: isMobile ? 12 : 16),
          (pressureMetrics == null)
              ? _buildEmptyAnalyticsView()
              : Container(
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Tone.bg(Colors.grey.shade200),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pressure Analytics',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 14 : 18,
                          fontWeight: FontWeight.w600,
                          color: Tone.fg(Colors.grey.shade800),
                        ),
                      ),
                      SizedBox(height: isMobile ? 12 : 16),
                      isMobile
                          ? Column(
                              children: [
                                _buildPressureRatioCard(),
                                SizedBox(height: 12),
                                _buildPressureStabilityCard(),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(child: _buildPressureRatioCard()),
                                SizedBox(width: 12),
                                Expanded(child: _buildPressureStabilityCard()),
                              ],
                            ),
                    ],
                  ),
                ),
          SizedBox(height: isMobile ? 12 : 16),
          isMobile
              ? Column(
                  children: [
                    _buildDetailedPressureCard(
                      'Low Side Pressure',
                      pressureMetrics!.lowSideCurrent,
                      pressureMetrics!.lowSideMin,
                      pressureMetrics!.lowSideMax,
                      pressureMetrics!.lowSideMinTimestamp,
                      pressureMetrics!.lowSideMaxTimestamp,
                      Constants.ctaColorLight,
                      Icons.compress,
                    ),
                    SizedBox(height: 12),
                    _buildDetailedPressureCard(
                      'High Side Pressure',
                      pressureMetrics!.highSideCurrent,
                      pressureMetrics!.highSideMin,
                      pressureMetrics!.highSideMax,
                      pressureMetrics!.highSideMinTimestamp,
                      pressureMetrics!.highSideMaxTimestamp,
                      Constants.ctaColorLight,
                      Icons.expand,
                    ),
                  ],
                )
              : Row(
                  children: [
                    // Low Side Pressure
                    Expanded(
                      child: _buildDetailedPressureCard(
                        'Low Side Pressure',
                        pressureMetrics!.lowSideCurrent,
                        pressureMetrics!.lowSideMin,
                        pressureMetrics!.lowSideMax,
                        pressureMetrics!.lowSideMinTimestamp,
                        pressureMetrics!.lowSideMaxTimestamp,
                        Constants.ctaColorLight,
                        Icons.compress,
                      ),
                    ),
                    SizedBox(width: 16),
                    // High Side Pressure
                    Expanded(
                      child: _buildDetailedPressureCard(
                        'High Side Pressure',
                        pressureMetrics!.highSideCurrent,
                        pressureMetrics!.highSideMin,
                        pressureMetrics!.highSideMax,
                        pressureMetrics!.highSideMinTimestamp,
                        pressureMetrics!.highSideMaxTimestamp,
                        Tone.auto(Colors.red),
                        Icons.unfold_more,
                      ),
                    ),
                  ],
                ),

          SizedBox(height: 16),

          // System Status
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _getPressureStatusColor(pressureMetrics!.status)
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _getPressureStatusColor(pressureMetrics!.status)
                    .withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _getPressureStatusIcon(pressureMetrics!.status),
                  color: _getPressureStatusColor(pressureMetrics!.status),
                  size: 24,
                ),
                SizedBox(width: 12),
                Flexible(child: Text(
                  'System Status: ${pressureMetrics!.status?.toUpperCase() ?? 'UNKNOWN'}',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _getPressureStatusColor(pressureMetrics!.status),
                  ),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedCompressorMetrics() {
    if (compressorMetrics == null) {
      return _buildEmptyDetailedCompressorView();
    }

    final isMobile = _isMobile(context);

    // Get real-time compressor status
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detailed Compressor Analysis',
            style: GoogleFonts.inter(
              fontSize: isMobile ? 16 : 20,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.grey.shade800),
            ),
          ),
          SizedBox(height: isMobile ? 12 : 16),
          (compressorMetrics == null)
              ? _buildEmptyAnalyticsView()
              : Container(
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Tone.bg(Colors.grey.shade200),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      isMobile
                          ? Column(
                              children: [
                                _buildCompressorEfficiencyCard(),
                                SizedBox(height: 12),
                                _buildCompressorLoadCard(),
                                SizedBox(height: 12),
                                _buildCompressorHealthCard(),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                    child: _buildCompressorEfficiencyCard()),
                                SizedBox(width: 12),
                                Expanded(child: _buildCompressorLoadCard()),
                                SizedBox(width: 12),
                                Expanded(child: _buildCompressorHealthCard()),
                              ],
                            ),
                    ],
                  ),
                ),

          // Real-time Status Card
          _buildCompressorStatusCard(selectedDevice),

          SizedBox(height: isMobile ? 12 : 16),
          Container(child: _buildLastOffCard(selectedDevice)),
          SizedBox(height: isMobile ? 12 : 16),
          isMobile
              ? Column(
                  children: [
                    _buildPhaseAmperageCard(selectedDevice),
                    SizedBox(height: 12),
                    _buildRuntimeDetailsCard(),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: _buildPhaseAmperageCard(selectedDevice)),
                    SizedBox(width: 12),
                    Expanded(child: _buildRuntimeDetailsCard()),
                  ],
                ),

          SizedBox(height: isMobile ? 12 : 16),
        ],
      ),
    );
  }

  IconData _getUnitIcon(String? unit) {
    switch (unit) {
      case 'A': return FontAwesomeIcons.bolt;
      case 'psi': return FontAwesomeIcons.tachometerAlt;
      case '%': return FontAwesomeIcons.chartPie;
      default: return Icons.thermostat;
    }
  }

  Widget _buildDetailedTemperatureCard(TemperatureRange range) {
    final unitStr = range.unit ?? '°C';
    final unitSuffix = unitStr == '°C' ? '°C' : ' $unitStr';
    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: range.sensor,
        value: "${range.current?.toStringAsFixed(1) ?? '--'}$unitSuffix",
        icon: _getUnitIcon(range.unit), color: _getTemperatureStatusColor(range.status),
        details: [range.status?.toUpperCase() ?? 'UNKNOWN',
          "Lowest: ${range.min?.toStringAsFixed(1) ?? '--'}$unitSuffix · ${range.minTimestamp != null ? _formatDateTime(range.minTimestamp!) : 'No data'}",
          "Highest: ${range.max?.toStringAsFixed(1) ?? '--'}$unitSuffix · ${range.maxTimestamp != null ? _formatDateTime(range.maxTimestamp!) : 'No data'}",
          "Average: ${range.avg?.toStringAsFixed(1) ?? '--'}$unitSuffix",
        ]);
    }
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.grey.shade300),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                _getUnitIcon(range.unit),
                color: _getTemperatureStatusColor(range.status),
                size: 24,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  range.sensor ?? 'Unknown Sensor',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(Colors.grey.shade800),
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _getTemperatureStatusColor(range.status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  range.status?.toUpperCase() ?? 'UNKNOWN',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: Tone.fg(Colors.white),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16),

          // Current value (Large display)
          Center(
            child: Column(
              children: [
                Text(
                  'Current',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Tone.fg(Colors.grey.shade600),
                  ),
                ),
                Text(
                  '${range.current?.toStringAsFixed(1) ?? '--'}$unitSuffix',
                  style: GoogleFonts.inter(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: _getTemperatureStatusColor(range.status),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          // Min/Max with timestamps
          Row(
            children: [
              Expanded(
                child: _buildTemperatureExtremeCard(
                  'Lowest',
                  range.min,
                  range.minTimestamp,
                  Constants.ctaColorLight,
                  Icons.trending_down,
                  unit: unitSuffix,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildTemperatureExtremeCard(
                  'Highest',
                  range.max,
                  range.maxTimestamp,
                  Constants.ctaColorLight,
                  Icons.trending_up,
                  unit: unitSuffix,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),

          // Average
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.grey.shade50),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.analytics_outlined,
                    size: 16, color: Tone.fg(Colors.grey.shade600)),
                SizedBox(width: 8),
                Text(
                  'Average: ${range.avg?.toStringAsFixed(1) ?? '--'}$unitSuffix',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Tone.fg(Colors.grey.shade700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemperatureExtremeCard(String label, double? value,
      DateTime? timestamp, Color color, IconData icon, {String? unit}) {
    final unitStr = unit ?? '°C';
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            '${value?.toStringAsFixed(1) ?? '--'}$unitStr',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            timestamp != null ? _formatDateTime(timestamp) : 'No data',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Tone.fg(Colors.grey.shade600),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedPressureCard(
      String title,
      double? current,
      double? min,
      double? max,
      DateTime? minTimestamp,
      DateTime? maxTimestamp,
      Color color,
      IconData icon) {
    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: title,
        value: "${current?.toStringAsFixed(1) ?? '--'} psi", icon: icon, color: color,
        details: [
          "Lowest: ${min?.toStringAsFixed(1) ?? '--'} psi · ${minTimestamp != null ? _formatDateTime(minTimestamp) : 'No data'}",
          "Highest: ${max?.toStringAsFixed(1) ?? '--'} psi · ${maxTimestamp != null ? _formatDateTime(maxTimestamp) : 'No data'}",
        ]);
    }
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.grey.shade200),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              SizedBox(width: 8),
              Flexible(child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey.shade800),
                ),
              )),
            ],
          ),
          SizedBox(height: 16),

          // Current Pressure (Large display)
          Center(
            child: Column(
              children: [
                Text(
                  'Current',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Tone.fg(Colors.grey.shade600),
                  ),
                ),
                Text(
                  '${current?.toStringAsFixed(1) ?? '--'} psi',
                  style: GoogleFonts.inter(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          // Min/Max with timestamps
          Row(
            children: [
              Expanded(
                child: _buildPressureExtremeCard(
                  'Lowest',
                  min,
                  minTimestamp,
                  Constants.ctaColorLight,
                  Icons.trending_down,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildPressureExtremeCard(
                  'Highest',
                  max,
                  maxTimestamp,
                  Tone.auto(Colors.red),
                  Icons.trending_up,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPressureExtremeCard(String label, double? value,
      DateTime? timestamp, Color color, IconData icon) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            '${value?.toStringAsFixed(1) ?? '--'} psi',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            timestamp != null ? _formatDateTime(timestamp) : 'No data',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Tone.fg(Colors.grey.shade600),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCompressorStatusCard(LatestDeviceData? device) {
    bool isCompressorOn = device?.compressorStatus == 'ON' ||
        (device?.avgCompAmp ?? 0) > 1.0; // Threshold for "on"

    return Container(
      padding: EdgeInsets.all(Constants.spacingMd),
      decoration: BoxDecoration(
        color: isCompressorOn
            ? Constants.compressorOnColor.withOpacity(Constants.opacityLight)
            : Constants.compressorOffColor.withOpacity(Constants.opacityLight),
        borderRadius: BorderRadius.circular(Constants.spacingSm),
        border: Border.all(
          color: isCompressorOn
              ? Constants.compressorOnColor
              : Constants.compressorOffColor,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(Constants.spacingSm),
                decoration: BoxDecoration(
                  color: isCompressorOn
                      ? Constants.compressorOnColor
                      : Constants.compressorOffColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCompressorOn ? Icons.power : Icons.power_off,
                  color: Tone.fg(Colors.white),
                  size: 20,
                ),
              ),
              SizedBox(width: Constants.spacingMd),
              Flexible(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Compressor Status',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Constants.ctaTextColor,
                    ),
                  ),
                  Text(
                    isCompressorOn ? 'RUNNING' : 'STOPPED',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isCompressorOn
                          ? Constants.compressorOnColor
                          : Constants.compressorOffColor,
                    ),
                  ),
                ],
              )),
            ],
          ),
          if (isCompressorOn) ...[
            SizedBox(height: Constants.spacingSm),
            Text(
              'Current Draw: ${device?.avgCompAmp?.toStringAsFixed(1) ?? '--'} A',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Constants.compressorOnColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhaseAmperageCard(LatestDeviceData? device) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.grey.shade200),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phase Amperage (Live)',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.grey.shade800),
            ),
          ),
          SizedBox(height: 16),
          MobileFormRow(
            children: [
              Expanded(
                child: _buildPhaseCard(
                  'Phase 1',
                  device?.compAmpPh1,
                  Tone.auto(Colors.red),
                  Icons.electrical_services,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildPhaseCard(
                  'Phase 2',
                  device?.compAmpPh2,
                  Constants.ctaColorLight,
                  Icons.electrical_services,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildPhaseCard(
                  'Phase 3',
                  device?.compAmpPh3,
                  Constants.ctaColorLight,
                  Icons.electrical_services,
                ),
              ),
            ],
          ),
          if (device?.ampImbalance != null && device!.ampImbalance! > 0) ...[
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: device.ampImbalance! > 5
                    ? Constants.ctaColorLight.withOpacity(0.09)
                    : Tone.bg(Colors.green.shade50),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: device.ampImbalance! > 5
                      ? Constants.ctaColorLight.withOpacity(0.15)
                      : Tone.bg(Colors.green.shade300),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    device.ampImbalance! > 5
                        ? Icons.warning
                        : Icons.check_circle,
                    color: device.ampImbalance! > 5
                        ? Constants.ctaColorLight
                        : Tone.fg(Colors.green),
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Phase Imbalance: ${device.ampImbalance!.toStringAsFixed(1)} A',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: device.ampImbalance! > 5
                          ? Constants.ctaColorLight
                          : Tone.fg(Colors.green.shade700),
                    ),
                  ),
                  Spacer(),
                  Text(
                    device.ampImbalance! > 5 ? 'HIGH' : 'NORMAL',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: device.ampImbalance! > 5
                          ? Constants.ctaColorLight
                          : Tone.fg(Colors.green.shade700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhaseCard(
      String phase, double? amperage, Color color, IconData icon) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(height: 8),
          Text(
            phase,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            '${amperage?.toStringAsFixed(1) ?? '--'} A',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

// Enhanced Door Analysis Widget
  Widget _buildDoorAnalysisCard() {
    if (latestDeviceDataList.isEmpty ||
        selectedDeviceId == null ||
        selectedDeviceId!.isEmpty) {
      return _buildEmptyDoorAnalysisView();
    }

    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    final dailyData = dailyAggregatesList
        .where((data) => data.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      return _buildEmptyDoorAnalysisView();
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: EdgeInsets.all(20),
      decoration: mobileFlatDecoration(context, BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Tone.auto(Colors.white),
            Tone.auto(Colors.grey.shade50),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.grey.shade200),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: _getDoorStatusColor(
                  selectedDevice.door, dailyData?.doorStabilityStatus)
              .withOpacity(0.3),
          width: 2,
        ),
      )),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with current status
          _buildDoorAnalysisHeader(selectedDevice, dailyData),

          SizedBox(height: 20),

          // Metrics grid - responsive layout
          LayoutBuilder(
            builder: (context, constraints) {
              // Use row layout for desktop (width > 600), column for mobile
              bool isDesktop = constraints.maxWidth > 600;

              if (isDesktop) {
                return _buildDesktopDoorMetrics();
              } else {
                return _buildMobileDoorMetrics(selectedDevice, dailyData);
              }
            },
          ),

          SizedBox(height: 16),

          // Status indicator bar
          _buildDoorStatusIndicator(dailyData?.doorStabilityStatus),
        ],
      ),
    );
  }

  Widget _buildDoorAnalysisHeader(
      LatestDeviceData selectedDevice, DailyAggregate? dailyData) {
    final isOpen = selectedDevice.door == true;
    final statusColor = _getDoorStatusColor(
        selectedDevice.door, dailyData?.doorStabilityStatus);

    return Row(
      children: [
        // Door icon with status
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            isOpen ? FontAwesomeIcons.doorOpen : FontAwesomeIcons.doorClosed,
            color: statusColor,
            size: 24,
          ),
        ),

        SizedBox(width: 16),

        // Title and current status
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Door Analysis',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey.shade800),
                ),
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    isOpen ? 'Currently Open' : 'Currently Closed',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Quick stability status badge
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _getStabilityStatusColor(dailyData?.doorStabilityStatus),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _getStabilityStatusText(dailyData?.doorStabilityStatus),
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopDoorMetrics() {
    final dailyData = dailyAggregatesList
        .where((d) => d.deviceId == selectedDeviceId)
        .firstOrNull;
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;
    return Row(
      children: [
        // Open count
        Expanded(
          child: _buildCompactMetricCard(
            'Door Opens',
            '${dailyData?.doorOpenCount ?? 0}',
            'times today',
            FontAwesomeIcons.doorOpen,
            Constants.ctaColorLight,
          ),
        ),

        SizedBox(width: 12),

        // Closed count
        Expanded(
          child: _buildCompactMetricCard(
            'Door Closes',
            '${dailyData?.doorClosedCount ?? 0}',
            'times today',
            FontAwesomeIcons.doorClosed,
            Tone.auto(Colors.blueGrey),
          ),
        ),

        SizedBox(width: 12),

        // Total open time
        Expanded(
          child: _buildCompactMetricCard(
            'Open Duration',
            _formatDoorOpenTime(dailyData?.totalDoorOpenMinutes),
            _getDoorTimeUnit(dailyData?.totalDoorOpenMinutes),
            FontAwesomeIcons.clock,
            Tone.auto(Colors.orange),
          ),
        ),

        SizedBox(width: 12),

        // Average per opening
        Expanded(
          child: _buildCompactMetricCard(
            'Avg per Open',
            _formatAverageOpenTime(
                dailyData?.totalDoorOpenMinutes, dailyData?.doorOpenCount),
            'minutes',
            FontAwesomeIcons.chartLine,
            Tone.auto(Colors.purple),
          ),
        ),

        SizedBox(width: 12),

        // Stability score
        Expanded(
          child: _buildCompactMetricCard(
            'Stability',
            _getStabilityScore(dailyData?.doorStabilityStatus),
            '/100',
            FontAwesomeIcons.shield,
            _getStabilityStatusColor(dailyData?.doorStabilityStatus),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileDoorMetrics(
      LatestDeviceData selectedDevice, DailyAggregate? dailyData) {
    return Column(
      children: [
        // First row - Door events
        Row(
          children: [
            Expanded(
              child: _buildCompactMetricCard(
                'Door Opens',
                '${dailyData?.doorOpenCount ?? 0}',
                'times today',
                FontAwesomeIcons.doorOpen,
                Constants.ctaColorLight,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildCompactMetricCard(
                'Door Closes',
                '${dailyData?.doorClosedCount ?? 0}',
                'times today',
                FontAwesomeIcons.doorClosed,
                Tone.auto(Colors.blueGrey),
              ),
            ),
          ],
        ),

        SizedBox(height: 12),

        // Second row - Duration metrics
        Row(
          children: [
            Expanded(
              child: _buildCompactMetricCard(
                'Open Duration',
                _formatDoorOpenTime(dailyData?.totalDoorOpenMinutes),
                _getDoorTimeUnit(dailyData?.totalDoorOpenMinutes),
                FontAwesomeIcons.clock,
                Tone.auto(Colors.orange),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildCompactMetricCard(
                'Avg/Opening',
                _formatAverageOpenTime(
                    dailyData?.totalDoorOpenMinutes, dailyData?.doorOpenCount),
                'minutes',
                FontAwesomeIcons.chartLine,
                Tone.auto(Colors.purple),
              ),
            ),
          ],
        ),

        SizedBox(height: 12),

        // Third row - Stability
        Row(
          children: [
            Expanded(
              child: _buildCompactMetricCard(
                'Stability Score',
                _getStabilityScore(dailyData?.doorStabilityStatus),
                '/100',
                FontAwesomeIcons.shield,
                _getStabilityStatusColor(dailyData?.doorStabilityStatus),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompactMetricCard(
      String title, String value, String unit, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(Constants.spacingMd),
      decoration: BoxDecoration(
        color: color.withOpacity(Constants.opacityLight),
        borderRadius: BorderRadius.circular(Constants.spacingSm),
        border: Border.all(
          color: color.withOpacity(Constants.opacityMedium),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              SizedBox(width: Constants.spacingSm),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Constants.ctaTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: Constants.spacingSm),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Constants.ctaTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoorStatusIndicator(String? stabilityStatus) {
    final status = stabilityStatus ?? 'Unknown';
    final color = _getStabilityStatusColor(status);
    final description = _getStabilityDescription(status);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Tone.bg(const Color(0xFFF1F5F9)),
          width: 1,
        ),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_getStabilityIcon(status), color: color, size: 20),
              SizedBox(width: 8),
              Text(
                'Status: ${status.toUpperCase()}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Text(
            description,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Tone.fg(Colors.grey.shade600),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDoorAnalysisView() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.grey.shade50),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Tone.bg(Colors.grey.shade300)),
      ),
      child: Column(
        children: [
          Icon(
            FontAwesomeIcons.doorClosed,
            size: 48,
            color: Tone.fg(Colors.grey.shade400),
          ),
          SizedBox(height: 16),
          Text(
            'Door Analysis Unavailable',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.grey.shade600),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'No device data available for door analysis',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Tone.fg(Colors.grey.shade500),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

// Helper methods
  Color _getDoorStatusColor(bool? isOpen, String? stabilityStatus) {
    if (stabilityStatus?.contains('Alert') == true) return Tone.auto(Colors.red);
    if (stabilityStatus?.contains('High Traffic') == true)
      return Constants.ctaColorLight;
    return isOpen == true ? Constants.ctaColorLight : Tone.auto(Colors.green);
  }

  Color _getStabilityStatusColor(String? status) {
    if (status == null) return Tone.auto(Colors.grey);
    if (status.contains('Alert')) return Tone.auto(Colors.red);
    if (status.contains('High Traffic')) return Constants.ctaColorLight;
    if (status.contains('Stable')) return Tone.auto(Colors.green);
    return Tone.auto(Colors.grey);
  }

  IconData _getStabilityIcon(String? status) {
    if (status == null) return FontAwesomeIcons.question;
    if (status.contains('Alert')) return FontAwesomeIcons.exclamationTriangle;
    if (status.contains('High Traffic')) return FontAwesomeIcons.usersCog;
    if (status.contains('Stable')) return FontAwesomeIcons.checkCircle;
    return FontAwesomeIcons.question;
  }

  String _getStabilityStatusText(String? status) {
    if (status == null) return 'Unknown';
    if (status.contains('Alert')) return 'Alert';
    if (status.contains('High Traffic')) return 'High Traffic';
    if (status.contains('Stable')) return 'Stable';
    return 'Unknown';
  }

  String _getStabilityScore(String? status) {
    if (status == null) return '--';
    if (status.contains('Alert')) return '25';
    if (status.contains('High Traffic')) return '65';
    if (status.contains('Stable')) return '95';
    return '50';
  }

  String _getStabilityDescription(String? status) {
    if (status == null) return 'Door stability status unknown';
    if (status.contains('Alert: Left Open')) {
      return 'Door has been left open for extended periods';
    }
    if (status.contains('High Traffic')) {
      return 'Frequent door openings detected';
    }
    if (status.contains('Stable')) {
      return 'Normal door usage patterns observed';
    }
    return 'Door stability status unknown';
  }

  String _formatDoorOpenTime(double? minutes) {
    if (minutes == null || minutes == 0) return '0';

    if (minutes >= 60) {
      final hours = minutes / 60;
      return hours >= 10 ? hours.toStringAsFixed(0) : hours.toStringAsFixed(1);
    }

    return minutes >= 10
        ? minutes.toStringAsFixed(0)
        : minutes.toStringAsFixed(1);
  }

  String _getDoorTimeUnit(double? minutes) {
    if (minutes == null || minutes == 0) return 'minutes';
    return minutes >= 60 ? 'hours' : 'minutes';
  }

  String _formatAverageOpenTime(double? totalMinutes, int? openCount) {
    if (totalMinutes == null || openCount == null || openCount == 0) {
      return '0';
    }

    final avgMinutes = totalMinutes / openCount;
    return avgMinutes >= 10
        ? avgMinutes.toStringAsFixed(0)
        : avgMinutes.toStringAsFixed(1);
  }

  Widget _buildRuntimeDetailsCard() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.grey.shade200),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Runtime Details (Today)',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.grey.shade800),
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildMetricDetailCard(
                  'Runtime %',
                  '${compressorMetrics!.runtimePercentage?.toStringAsFixed(1) ?? '--'}%',
                  Icons.timer,
                  Constants.ctaColorLight,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildMetricDetailCard(
                  'Total Cycles',
                  '${compressorMetrics!.onCount ?? '--'}',
                  Icons.refresh,
                  Tone.auto(Colors.purple),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLastOffCard(LatestDeviceData? device) {
    print("ffgffg ${device?.deviceId.toString()} ${device?.lastOffTimestamp}");
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.grey.shade50),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(Colors.grey.shade300)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history, color: Tone.fg(Colors.grey.shade600), size: 20),
              SizedBox(width: 8),
              Flexible(child: Text(
                device?.lastOffTimestamp != null
                    ? 'Last Compressor Stop : ' +
                        _formatDateTime(device!.lastOffTimestamp!)
                    : 'Last Compressor Stop',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey.shade800),
                ),
              )),
            ],
          ),
          SizedBox(height: 12),
          Row(
            children: [
              if (device?.lastOffTimestamp != null) ...[
                SizedBox(height: 8),
                Flexible(child: Text(
                  'Duration since last stop: ${_getTimeSinceLastOff(device!.lastOffTimestamp!)}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Tone.fg(Colors.grey.shade500),
                  ),
                )),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricDetailCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(height: 8),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

// Empty state views for detailed metrics
  Widget _buildEmptyDetailedTemperatureView() {
    return _buildEmptyDetailedView(
      'No Temperature History',
      'Historical temperature data is not available\nfor detailed analysis',
      Icons.thermostat_outlined,
      Constants.ctaColorLight,
    );
  }

  Widget _buildEmptyDetailedPressureView() {
    return _buildEmptyDetailedView(
      'No Pressure History',
      'Historical pressure data is not available\nfor detailed analysis',
      Icons.speed_outlined,
      Constants.ctaColorLight,
    );
  }

  Widget _buildEmptyDetailedCompressorView() {
    return _buildEmptyDetailedView(
      'No Compressor Data',
      'Compressor status and amperage data\nis not currently available',
      Icons.settings_outlined,
      Tone.auto(Colors.purple),
    );
  }

  Widget _buildEmptyDetailedView(
      String title, String subtitle, IconData icon, Color color) {
    return Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, size: 48, color: color.withOpacity(0.7)),
          ),
          SizedBox(height: 20),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.grey.shade700),
            ),
          ),
          SizedBox(height: 8),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Tone.fg(Colors.grey.shade500),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

// Helper methods
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago at${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else {
      return '${difference.inMinutes}m ago at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }

  String _getTimeSinceLastOff(DateTime lastOff) {
    final now = DateTime.now();
    final difference = now.difference(lastOff);

    if (difference.inDays > 0) {
      return '${difference.inDays} days, ${difference.inHours % 24} hours';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours, ${difference.inMinutes % 60} minutes';
    } else {
      return '${difference.inMinutes} minutes';
    }
  }

  // Helper widgets for empty states
  Widget _buildEmptyEfficiencyView() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(
            Icons.info_outline,
            size: 48,
            color: Tone.fg(Colors.grey[400]),
          ),
          SizedBox(height: 16),
          Text(
            'No Device Data Available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Tone.fg(Colors.grey[600]),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Please check your device connection and try again',
            style: TextStyle(
              fontSize: 14,
              color: Tone.fg(Colors.grey[500]),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              // Add refresh functionality
              _refreshData();
            },
            child: Text('Refresh Data'),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceNotFoundView() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(
            Icons.device_unknown,
            size: 48,
            color: Constants.ctaColorLight,
          ),
          SizedBox(height: 16),
          Text(
            'Device Not Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Constants.ctaColorLight,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'The selected device (ID: $selectedDeviceId) is not available',
            style: TextStyle(
              fontSize: 14,
              color: Tone.fg(Colors.grey[500]),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              // Add device selection functionality
              _selectDevice();
            },
            child: Text('Select Device'),
          ),
        ],
      ),
    );
  }

  // Helper method to refresh data
  void _refreshData() {
    // Implement your data refresh logic here
    setState(() {
      // Trigger rebuild
    });
  }

  // Helper method to select device
  void _selectDevice() {
    // Implement device selection logic here
  }

  // Helper methods for status determination
  String _getTemperatureStatus(double? temp, double min, double max) {
    if (temp == null) return 'unknown';
    if (temp < min - 5 || temp > max + 5) return 'critical';
    if (temp < min || temp > max) return 'warning';
    return 'normal';
  }

  String _getPressureStatus(double? lowPressure, double? highPressure) {
    if (lowPressure == null || highPressure == null) return 'unknown';
    if (lowPressure < 10 || highPressure > 400) return 'critical';
    if (lowPressure < 15 || highPressure > 350) return 'warning';
    return 'normal';
  }

  String _getCompressorStatus(double? avgAmp, double? imbalance) {
    if (avgAmp == null) return 'unknown';
    if (avgAmp > 50 || (imbalance != null && imbalance > 10)) return 'warning';
    if (avgAmp > 40 || (imbalance != null && imbalance > 5)) return 'caution';
    return 'normal';
  }

  Color _getPerformanceCardColor(int score) {
    if (score >= 80) return Constants.ctaColorLight.withOpacity(0.05);
    if (score >= 60) return Constants.ctaColorLight.withOpacity(0.09);
    return Tone.auto(Colors.red.shade50);
  }

  Color _getTemperatureColor(double? temp) {
    if (temp == null) return Tone.auto(Colors.grey);
    if (temp < -25 || temp > 5) return Tone.auto(Colors.red);
    if (temp < -20 || temp > 0) return Constants.ctaColorLight;
    return Constants.ctaColorLight;
  }

  Color _getPressureColor(double? pressure) {
    if (pressure == null) return Tone.auto(Colors.grey);
    if (pressure > 400) return Tone.auto(Colors.red);
    if (pressure > 350) return Constants.ctaColorLight;
    return Constants.ctaColorLight;
  }

  String _getTempTrend(double? current, double? average) {
    if (current == null || average == null) return '--';
    double diff = current - average;
    if (diff.abs() < 1) return 'Stable';
    return '${diff > 0 ? '+' : ''}${diff.toStringAsFixed(1)}°C vs avg';
  }

  String _getTempTrendDirection(double? current, double? average) {
    if (current == null || average == null) return 'stable';
    double diff = current - average;
    if (diff > 1) return 'up';
    if (diff < -1) return 'down';
    return 'stable';
  }

  String _getPressureTrendDirection(double? pressure) {
    if (pressure == null) return 'stable';
    if (pressure > 400) return 'up';
    if (pressure < 200) return 'down';
    return 'stable';
  }

  // Helper method to check if screen is mobile
  bool _isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 768;
  }

  // Helper method to build mobile section headers
  Widget _buildMobileSectionHeader(String title) {
    if (isPhoneLayout(context)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(title, style: TextStyle(fontFamily: 'Inter',
            fontSize: 15, fontWeight: FontWeight.w600, color: GasPalette.ink)),
      );
    }
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Constants.ctaColorLight,
        ),
      ),
    );
  }

  /// The selected device when it's a gas cylinder, as the app's Device model.
  app.Device? get _selectedGasDevice {
    final d = availableDevices.where((d) => d.deviceId == selectedDeviceId).firstOrNull;
    if (d == null || !isGasCylinderType(d.deviceType)) return null;
    return _asAppDevice(d);
  }

  /// Every gas cylinder in the business, for the dashboard's cylinder panel.
  List<app.Device> get _gasDevices => availableDevices
      .where((d) => isGasCylinderType(d.deviceType))
      .map(_asAppDevice)
      .toList();

  app.Device _asAppDevice(DeviceModel3 d) => app.Device(
        id: d.id,
        name: d.name,
        deviceId: d.deviceId,
        location: d.location,
        deviceType: d.deviceType,
        isOnline: d.isOnline,
      );

  @override
  Widget build(BuildContext context) {
    final isMobile = _isMobile(context);
    final padding = isMobile ? 16.0 : 24.0;

    return Container(
      color: GasPalette.page,
      child: isLoading
          ? Container(
              height: MediaQuery.of(context).size.height / 2,
              child: Center(
                  child: CircularProgressIndicator(
                color: Constants.ctaColorLight,
                strokeWidth: 1.5,
              )),
            )
          : Stack(
              children: [
                SingleChildScrollView(
                  padding: EdgeInsets.all(padding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWelcomeHeader(),
                      OfflineSnapshotBanner(client: _offline, onRetry: () => _loadAllData(showLoading: false)),
                      SizedBox(height: isMobile ? 16 : 24),
                      if (_loadError != null && !_hasInventory)
                        AppEmptyState(kind: AppEmptyStateKind.offline,
                          title: 'Equipment could not be loaded', message: 'Check your connection and try again.',
                          actionLabel: 'Retry', onAction: () => _loadAllData())
                      else if (_loadError != null && _selectedReading != null)
                        AppEmptyState(kind: AppEmptyStateKind.offline, compact: true,
                          title: 'Refresh unavailable', message: _loadError!,
                          actionLabel: 'Retry', onAction: () => _loadAllData(showLoading: false)),
                      _buildFleetTiles(),
                      SizedBox(height: isMobile ? 16 : 24),
                      _buildPerformanceOverview(),
                      SizedBox(height: isMobile ? 16 : 24),
                      if (_gasDevices.isNotEmpty) ...[
                        GasCylindersPanel(
                          devices: _gasDevices,
                          onOpened: () => _loadAllData(showLoading: false),
                        ),
                        SizedBox(height: isMobile ? 16 : 24),
                      ],
                      if (_selectedGasDevice != null) ...[
                        GasDashboardCard(device: _selectedGasDevice!),
                        SizedBox(height: isMobile ? 16 : 24),
                      ] else if (_selectedReading != null && selectedDeviceId != null) ...[
                        _buildEnhancedSummaryCards2(),
                        SizedBox(height: isMobile ? 16 : 24),
                        _buildMetricsTabView(),
                        SizedBox(height: isMobile ? 16 : 24),
                      ],
                      if (_selectedGasDevice == null && _selectedReading == null && _hasInventory)
                        _buildReadingState(),
                      if (availableDevices.isNotEmpty) _buildAlertsSection(context),
                      SizedBox(height: isMobile ? 16 : 24),
                      if (availableDevices.isNotEmpty) _buildDeviceMapSection(context),
                    ],
                  ),
                ),
                if (isMobile && !isPhoneLayout(context))
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FloatingActionButton.extended(
                      heroTag: 'dashAssistant',
                      backgroundColor: GasPalette.primary,
                      foregroundColor: Tone.fg(Colors.white),
                      elevation: 3,
                      onPressed: _openAssistant,
                      icon: Icon(Icons.forum_outlined, size: 18),
                      label: Text('Assistant',
                          style: GoogleFonts.inter(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ),
                if (isRefreshing)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Tone.bg(Colors.white),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Tone.bg(Colors.black).withOpacity(0.1),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Constants.ctaColorLight,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  List<DeviceModel3> _getFilteredDevices() {
    var filtered = availableDevices.toList();
    if (onlineStatusFilter == 'online') {
      filtered = filtered.where((d) => d.isOnline == true).toList();
    } else if (onlineStatusFilter == 'offline') {
      filtered = filtered.where((d) => d.isOnline != true).toList();
    }
    if (deviceTypeFilter != null) {
      filtered = filtered.where((d) => d.deviceType == deviceTypeFilter).toList();
    }
    return filtered;
  }

  Widget _buildFilterButton() {
    final hasActiveFilter = deviceTypeFilter != null || onlineStatusFilter != null;
    return PopupMenuButton<String>(
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.filter_list_rounded, color: Constants.ctaColorLight, size: 22),
          if (hasActiveFilter)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.red),
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      offset: Offset(0, 40),
      itemBuilder: (context) {
        final deviceTypes = availableDevices.map((d) => d.deviceType).toSet().toList()..sort();
        return [
          PopupMenuItem(
            value: 'all',
            child: Row(
              children: [
                Icon(Icons.devices, size: 18, color: deviceTypeFilter == null && onlineStatusFilter == null ? Constants.ctaColorLight : Tone.fg(Colors.grey)),
                SizedBox(width: 8),
                Text('All Devices', style: GoogleFonts.inter(fontSize: 13, fontWeight: deviceTypeFilter == null && onlineStatusFilter == null ? FontWeight.w600 : FontWeight.w400)),
              ],
            ),
          ),
          PopupMenuDivider(),
          PopupMenuItem(
            value: 'online',
            child: Row(
              children: [
                Icon(Icons.wifi, size: 18, color: onlineStatusFilter == 'online' ? Tone.fg(Colors.green) : Tone.fg(Colors.grey)),
                SizedBox(width: 8),
                Text('Online', style: GoogleFonts.inter(fontSize: 13, fontWeight: onlineStatusFilter == 'online' ? FontWeight.w600 : FontWeight.w400)),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'offline',
            child: Row(
              children: [
                Icon(Icons.wifi_off, size: 18, color: onlineStatusFilter == 'offline' ? Tone.fg(Colors.red) : Tone.fg(Colors.grey)),
                SizedBox(width: 8),
                Text('Offline', style: GoogleFonts.inter(fontSize: 13, fontWeight: onlineStatusFilter == 'offline' ? FontWeight.w600 : FontWeight.w400)),
              ],
            ),
          ),
          if (deviceTypes.length > 1) ...[
            PopupMenuDivider(),
            ...deviceTypes.map((type) {
              final typeLabel = _getDeviceTypeLabel(type);
              return PopupMenuItem(
                value: 'type_$type',
                child: Row(
                  children: [
                    Icon(Icons.memory, size: 18, color: deviceTypeFilter == type ? Constants.ctaColorLight : Tone.fg(Colors.grey)),
                    SizedBox(width: 8),
                    Text(typeLabel, style: GoogleFonts.inter(fontSize: 13, fontWeight: deviceTypeFilter == type ? FontWeight.w600 : FontWeight.w400)),
                  ],
                ),
              );
            }),
          ],
        ];
      },
      onSelected: (value) {
        setState(() {
          if (value == 'all') {
            deviceTypeFilter = null;
            onlineStatusFilter = null;
          } else if (value == 'online') {
            onlineStatusFilter = onlineStatusFilter == 'online' ? null : 'online';
          } else if (value == 'offline') {
            onlineStatusFilter = onlineStatusFilter == 'offline' ? null : 'offline';
          } else if (value.startsWith('type_')) {
            final type = value.substring(5);
            deviceTypeFilter = deviceTypeFilter == type ? null : type;
          }
          // Reset selected device if it's no longer in filtered list
          final filtered = _getFilteredDevices();
          if (selectedDeviceId == null || !filtered.any((d) => d.deviceId == selectedDeviceId)) {
            selectedDeviceId = filtered.isNotEmpty ? filtered.first.deviceId : null;
          }
        });
        _refreshDataForSelectedDevice();
      },
    );
  }

  String _getDeviceTypeLabel(String type) {
    switch (type) {
      case 'device1': return 'Refrigeration Units';
      case 'device2': return 'Multi-Zone Temp';
      case 'device3': return 'Ice Machine';
      case 'device4': return 'Multi-Compressor';
      case 'device5': return 'Relay Controller';
      case 'device6': return 'Pressure Monitor';
      case 'device7': return 'Bottle Vetting';
      case 'gas_cylinder': return 'Gas Cylinder';
      default: return type;
    }
  }

  Widget _buildDeviceDropdown() {
    final filteredDevices = _getFilteredDevices();
    // Only hand the dropdown a value it actually has an item for: during a
    // refresh the selected device can briefly be missing from the list, and
    // DropdownButton asserts (blank dashboard) if value has no item.
    final dropdownValue =
        filteredDevices.any((d) => d.deviceId == selectedDeviceId)
            ? selectedDeviceId
            : null;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 0),
            decoration: BoxDecoration(
              color: isPhoneLayout(context) ? Tone.bg(const Color(0xFFF7F8FA)) : Tone.bg(Colors.white),
              borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 32 : 36),
              border: Border.all(color: isPhoneLayout(context) ? GasPalette.border : Tone.bg(Colors.grey.shade300)),
              boxShadow: isPhoneLayout(context) ? [] : [
                BoxShadow(
                    color: Tone.bg(Colors.grey).withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 3)
              ],
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: dropdownValue,
                hint: Text("Select Device",
                    style:
                        GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.grey.shade600))),
                icon: Icon(Icons.keyboard_arrow_down, color: Constants.ctaColorLight),
                isExpanded: true,
                selectedItemBuilder: isPhoneLayout(context)
                    ? (context) => [
                          const Align(alignment: Alignment.centerLeft,
                              child: Text('All devices', style: TextStyle(fontSize: 13))),
                          ...filteredDevices.map((device) => Align(
                                alignment: Alignment.centerLeft,
                                child: Text(device.name,
                                    maxLines: 1, overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: GasPalette.ink)),
                              )),
                        ]
                    : null,
                items: [
                  DropdownMenuItem<String>(
                    value: null,
                    child:
                        Text("All Devices", style: GoogleFonts.inter(fontSize: 12)),
                  ),
                  ...filteredDevices.map((device) {
                    return DropdownMenuItem<String>(
                      value: device.deviceId,
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            margin: EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _getStatusColor2(device.isOnline ?? false),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              "${device.name} · ${_getDeviceTypeLabel(device.deviceType)} · ${device.isOnline == true ? 'Online' : 'Offline'}",
                              style: GoogleFonts.inter(fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
                onChanged: (String? newValue) async {
                  setState(() {
                    selectedDeviceId = newValue;
                  });
                  await _refreshDataForSelectedDevice();
                },
              ),
            ),
          ),
        ),
        SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 32 : 36),
            border: Border.all(color: isPhoneLayout(context) ? GasPalette.border : Tone.bg(Colors.grey.shade300)),
            boxShadow: isPhoneLayout(context) ? [] : [
              BoxShadow(
                  color: Tone.bg(Colors.grey).withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 3)
            ],
          ),
          child: _buildFilterButton(),
        ),
      ],
    );
  }

  // Include all the existing API methods here
  Future<void> _refreshDataForSelectedDevice() async {
    if (!mounted) return;
    setState(_processDashboardData);
    await _loadAllData(showLoading: false);
  }

  Future<void> _loadAllData({bool showLoading = true}) async {
    final generation = ++_loadGeneration;
    final businessId = _businessId;
    setState(() {
      isLoading = showLoading && !_hasInventory;
      isRefreshing = !isLoading;
      _loadError = null;
    });
    try {
      // Inventory is authoritative; telemetry must never select another device.
      await getDeviceByClient(businessId, generation: generation);
      if (!_acceptLoad(generation, businessId)) return;
      await Future.wait([
        fetchLatestDeviceData(generation: generation),
        fetchDashboardData(generation: generation),
        fetchAlerts(generation: generation),
      ]);
      if (!_acceptLoad(generation, businessId)) return;
      setState(() {
        _processDashboardData();
        lastRefreshTime = DateTime.now();
      });
    } catch (error) {
      if (!_acceptLoad(generation, businessId)) return;
      setState(() {
        _loadError = 'Some data could not be refreshed. Available readings are the last received from this device.';
        _processDashboardData();
      });
    } finally {
      if (_acceptLoad(generation, businessId)) {
        setState(() {
          isLoading = false;
          isRefreshing = false;
          isInitialLoad = false;
        });
      }
    }
  }

  Widget _buildWelcomeHeader() {
    final isMobile = _isMobile(context);
    final name = Constants.myDisplayname.trim().split(' ').first;
    final lastUpdated = _selectedReading?.time;
    if (isPhoneLayout(context)) {
      return MobileScreenHeader(
        padding: EdgeInsets.zero,
        title: 'Dashboard',
        description: lastUpdated == null
            ? DateFormat('EEEE d MMMM').format(DateTime.now())
            : 'Latest reading ${DateFormat('d MMM, HH:mm').format(DateTime.parse(lastUpdated).add(const Duration(hours: 2)))}',
        trailing: IconButton.outlined(
          tooltip: 'Ask the assistant',
          onPressed: _openAssistant,
          style: IconButton.styleFrom(
              backgroundColor: Tone.bg(Colors.white),
              foregroundColor: GasPalette.primary,
              side: BorderSide(color: GasPalette.border),
              minimumSize: const Size(44, 44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(32))),
          icon: const Icon(Icons.forum_outlined, size: 20),
        ),

      );
    }
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Overview',
            style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: GasPalette.series)),
        SizedBox(height: 4),
        Text(name.isEmpty ? 'Welcome back' : 'Welcome back, $name',
            style: GoogleFonts.inter(
                fontSize: isMobile ? 24 : 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: GasPalette.ink)),
        SizedBox(height: 4),
        Text('Your equipment, connections and gas supply in one place.',
            style: GoogleFonts.inter(fontSize: 13, color: GasPalette.ink2)),
        if (lastUpdated != null) ...[
          SizedBox(height: 4),
          Text(
              'Last updated ${DateFormat('EEE, dd MMM · HH:mm').format(DateTime.parse(lastUpdated).add(Duration(hours: 2)))}',
              style:
                  GoogleFonts.inter(fontSize: 11.5, color: GasPalette.muted)),
        ],
      ],
    );
    final date = Text(DateFormat('EEEE d MMMM').format(DateTime.now()),
        style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: GasPalette.ink2));
    if (isMobile) {
      // The floating Assistant button covers the opener on phones.
      return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [head, SizedBox(height: 6), date]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: head),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            date,
            SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: GasPalette.ink,
                backgroundColor: Tone.bg(Colors.white),
                side: BorderSide(color: GasPalette.border),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32)),
                textStyle: GoogleFonts.inter(
                    fontWeight: FontWeight.w600, fontSize: 13),
              ),
              onPressed: _openAssistant,
              icon: Icon(Icons.forum_outlined, size: 16),
              label: Text('Ask the assistant'),
            ),
          ],
        ),
      ],
    );
  }

  /// Opens the AI assistant on demand: a bottom sheet on phones, a side
  /// dialog on wide screens. It no longer sits inline on the dashboard.
  void _openAssistant() {
    final panel = AIChatPanel(
      deviceId: selectedDeviceId,
      deviceName: availableDevices
          .where((d) => d.deviceId == selectedDeviceId)
          .map((d) => d.name)
          .firstOrNull,
    );
    if (_isMobile(context)) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: panel,
            ),
          ),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.all(24),
          alignment: Alignment.topRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(child: panel),
          ),
        ),
      );
    }
  }

  /// Fleet connectivity strip + stat tiles, like the website's dashboard top.
  Widget _buildFleetTiles() {
    final total = availableDevices.length;
    if (total == 0) return SizedBox.shrink();
    final online = availableDevices.where((d) => d.isOnline == true).length;
    final gas =
        availableDevices.where((d) => isGasCylinderType(d.deviceType)).length;
    final pct = (online / total * 100).round();
    if (isPhoneLayout(context)) {
      Widget count(String label, int value, {Color? color}) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$value', style: TextStyle(
                  fontFamily: 'Inter', fontSize: 26, height: 1.15,
                  fontWeight: FontWeight.w600, letterSpacing: -0.8,
                  color: color ?? GasPalette.ink)),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(
                  fontFamily: 'Inter', fontSize: 12, color: GasPalette.ink2)),
            ],
          );
      return GPanel(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Equipment overview', style: TextStyle(
              fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600,
              color: GasPalette.ink)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: count('Devices', total)),
            Expanded(child: count('Online', online, color: GasPalette.good)),
            Expanded(child: count('Offline', total - online)),
          ]),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: LinearProgressIndicator(
              value: online / total, minHeight: 3,
              backgroundColor: GasPalette.page, color: GasPalette.good,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 4, children: [
            Text('$pct% connected', style: TextStyle(
                fontSize: 11, color: GasPalette.ink2)),
            Text('$gas gas cylinders', style: TextStyle(
                fontSize: 11, color: GasPalette.ink2)),
            Text('${alertsList.length} recent warnings', style: TextStyle(
                fontSize: 11, color: GasPalette.ink2)),
          ]),
        ]),
      );
    }
    Widget tile(String label, String value, String sub) => Container(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: _webPanelBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: GasPalette.ink2)),
              SizedBox(height: 6),
              Text(value,
                  style: GoogleFonts.inter(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: GasPalette.ink)),
              SizedBox(height: 2),
              Text(sub,
                  style:
                      GoogleFonts.inter(fontSize: 11, color: GasPalette.ink2)),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: Tone.bg(Color(0xFFE9F0F5)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Every connection counts.',
                        style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: GasPalette.ink)),
                    SizedBox(height: 2),
                    Text(
                        '$online of $total devices are online. Review offline equipment to restore visibility.',
                        style: GoogleFonts.inter(
                            fontSize: 12, color: GasPalette.ink2)),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Fleet connectivity',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: GasPalette.ink2)),
                  SizedBox(height: 4),
                  Row(children: [
                    SizedBox(
                      width: 90,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: online / total,
                          minHeight: 6,
                          backgroundColor: Tone.bg(Colors.white),
                          color: GasPalette.series,
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    Text('$pct%',
                        style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: GasPalette.ink)),
                  ]),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 14),
        LayoutBuilder(builder: (context, c) {
          const gap = 12.0;
          final cols = c.maxWidth >= 680 ? 4 : 2;
          final w = (c.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              SizedBox(
                  width: w,
                  child: tile('Devices', '$total', 'across all types')),
              SizedBox(
                  width: w,
                  child: tile('Online now', '$online', 'reporting telemetry')),
              SizedBox(
                  width: w,
                  child: tile('Gas cylinders', '$gas', 'monitored cylinders')),
              SizedBox(
                  width: w,
                  child: tile(
                      'Warnings', '${alertsList.length}', 'recent alerts')),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildPerformanceOverview() {
    if (availableDevices.isEmpty) return const SizedBox.shrink();
    final isMobile = _isMobile(context);
    final selected = latestDeviceDataList.where((d) => d.deviceId == selectedDeviceId).firstOrNull;
    final sensorsMissing = selected?.missingIceTemperatureSensors.isNotEmpty ?? false;
    final score = sensorsMissing ? null : currentPerformanceMetrics?.performanceScore;
    final status = sensorsMissing ? 'sensor_data_missing' : currentPerformanceMetrics?.systemStatus;

    return Container(
      decoration: _webPanelBox(),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Equipment readings",
                          style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: GasPalette.ink)),
                      const SizedBox(height: 12),
                      _buildDeviceDropdown(),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Inside your operation",
                                style: GoogleFonts.inter(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: GasPalette.ink)),
                            SizedBox(height: 2),
                            Text(
                                "Readings and activity for the selected equipment.",
                                style: GoogleFonts.inter(
                                    fontSize: 12, color: GasPalette.ink2)),
                          ],
                        ),
                      ),
                      SizedBox(width: 16),
                      Container(width: 350, child: _buildDeviceDropdown()),
                    ],
                  ),
            if (_selectedGasDevice != null) ...[
              SizedBox(height: 12),
              Text(
                  'Gas cylinders report weight, not compressor performance. '
                  'The cylinder\'s level and usage are shown below.',
                  style: GoogleFonts.inter(
                      fontSize: 12, color: Tone.fg(Colors.grey.shade600))),
            ] else if (currentPerformanceMetrics != null) ...[
              SizedBox(height: 16),
              isMobile
                  ? Column(
                      children: [
                        _buildPerformanceMetric(
                          "Performance Score",
                          score == null ? "—" : "$score/100",
                          _getPerformanceScoreColor(
                              currentPerformanceMetrics!.performanceScore ?? 0),
                          Icons.speed,
                        ),
                        SizedBox(height: 8),
                        _buildPerformanceMetric(
                          "System status",
                          (status
                                      ?.replaceAll('_', ' ') ??
                                  'Unknown')
                              .split(' ')
                              .map((word) {
                            if (word.isEmpty) return '';
                            return word[0].toUpperCase() + word.substring(1);
                          }).join(' '),
                          _getSystemStatusColor(
                              status),
                          Icons.stadium_outlined,
                        ),
                        SizedBox(height: 8),
                        _buildPerformanceMetric(
                          "Uptime Today",
                          dailyAggregatesList
                                      .where(
                                          (d) => d.deviceId == selectedDeviceId)
                                      .firstOrNull ==
                                  null
                              ? "-"
                              : "${dailyAggregatesList.where((d) => d.deviceId == selectedDeviceId).first.dataTransmissionPercentage?.toStringAsFixed(1) ?? '0.0'}%",
                          Constants.ctaColorLight,
                          Icons.timer,
                        ),
                        SizedBox(height: 8),
                        _buildPerformanceMetric(
                          "Active Alerts",
                          "${currentPerformanceMetrics!.totalAlerts}",
                          currentPerformanceMetrics!.criticalAlerts! > 0
                              ? Tone.auto(Colors.red)
                              : Constants.ctaColorLight,
                          Icons.warning,
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: _buildPerformanceMetric(
                            "Performance Score",
                            score == null ? "—" : "$score/100",
                            _getPerformanceScoreColor(
                                currentPerformanceMetrics!.performanceScore ??
                                    0),
                            Icons.speed,
                          ),
                        ),
                        Expanded(
                          child: _buildPerformanceMetric(
                            "System Status",
                            (status
                                        ?.replaceAll('_', ' ') ??
                                    'Unknown')
                                .split(' ')
                                .map((word) {
                              if (word.isEmpty) return '';
                              return word[0].toUpperCase() + word.substring(1);
                            }).join(' '),
                            _getSystemStatusColor(
                                status),
                            Icons.stadium_outlined,
                          ),
                        ),
                        Expanded(
                          child: _buildPerformanceMetric(
                            "Uptime Today",
                            dailyAggregatesList.isEmpty
                                ? "-"
                                : "${dailyAggregatesList.first.dataTransmissionPercentage?.toStringAsFixed(1) ?? '0.0'}%",
                            Constants.ctaColorLight,
                            Icons.timer,
                          ),
                        ),
                        Expanded(
                          child: _buildPerformanceMetric(
                            "Active Alerts",
                            "${currentPerformanceMetrics!.totalAlerts}",
                            currentPerformanceMetrics!.criticalAlerts! > 0
                                ? Tone.auto(Colors.red)
                                : Constants.ctaColorLight,
                            Icons.warning,
                          ),
                        ),
                      ],
                    ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceMetric(
      String title, String value, Color color, IconData icon) {
    final isMobile = _isMobile(context);
    if (isPhoneLayout(context)) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: GasPalette.border))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Text(title,
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      height: 1.4,
                      color: GasPalette.ink2))),
          const SizedBox(width: 12),
          Flexible(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: color))),
        ]),
      );
    }
    return Container(
      width: isMobile ? double.infinity : null,
      padding: EdgeInsets.all(12),
      margin: isMobile ? EdgeInsets.zero : EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
              color: Tone.bg(Colors.black).withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: Constants.ctaColorLight, size: 24),
          SizedBox(height: 8),
          Text(value,
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Constants.ctaColorLight)),
          Text(title,
              style:
                  GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey.shade600)),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Color _getPerformanceScoreColor(int score) {
    if (score >= 80) return Constants.ctaColorLight;
    if (score >= 60) return Constants.ctaColorLight;
    return Tone.auto(Colors.red);
  }

  Color _getSystemStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'running_normal':
      case 'idle_normal':
        return Constants.ctaColorLight;

      case 'high_pressure_warning':
      case 'low_pressure_warning':
        return Constants.ctaColorLight;
      case 'sensor_data_missing':
      case 'temperature_alert':
      case 'pressure_alert':
      case 'high_pressure_alert':
      case 'compressor_alert':
      case 'door_alert':
      case 'maintenance_required':
        return Tone.auto(Colors.red);
      default:
        return Tone.auto(Colors.grey);
    }
  }

  Widget _buildEnhancedSummaryCards2() {
    final isMobile = _isMobile(context);

    if (isPhoneLayout(context)) {
      if (enhancedSummaryCards.isEmpty) return const SizedBox.shrink();
      return GPanel(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Key readings', style: TextStyle(fontFamily: 'Inter',
              fontSize: 15, fontWeight: FontWeight.w600, color: GasPalette.ink)),
          const SizedBox(height: 4),
          for (var i = 0; i < enhancedSummaryCards.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text(enhancedSummaryCards[i].title,
                      style: TextStyle(fontSize: 13, height: 1.4,
                          color: GasPalette.ink))),
                  const SizedBox(width: 12),
                  Flexible(child: Text(
                      '${enhancedSummaryCards[i].value}${enhancedSummaryCards[i].unit}',
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 16, height: 1.3,
                          fontWeight: FontWeight.w600, color: GasPalette.ink))),
                  if (enhancedSummaryCards[i].trendDirection != 'stable') ...[
                    const SizedBox(width: 4),
                    Icon(enhancedSummaryCards[i].trendDirection == 'up'
                        ? Icons.trending_up : Icons.trending_down,
                        size: 16, color: enhancedSummaryCards[i].trendDirection == 'up'
                            ? GasPalette.primary : Tone.fg(Colors.red)),
                  ],
                ]),
                if (enhancedSummaryCards[i].subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(enhancedSummaryCards[i].subtitle!, style: TextStyle(
                      fontSize: 12, color: GasPalette.ink2)),
                ],
                if (enhancedSummaryCards[i].trend != null)
                  Text(enhancedSummaryCards[i].trend!, style: TextStyle(
                      fontSize: 12, color: enhancedSummaryCards[i].accentColor)),
                if (enhancedSummaryCards[i].alerts?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 4),
                  Text('${enhancedSummaryCards[i].alerts!.length} alerts',
                      style: TextStyle(fontSize: 12, color: GasPalette.warn,
                          fontWeight: FontWeight.w500)),
                ],
              ]),
            ),
          ],
        ]),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Key Metrics",
            style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.w600,
                color: Tone.fg(const Color(0xFF1E293B)))),
        SizedBox(height: 16),
        isMobile
            ? Column(
                children: enhancedSummaryCards.map((card) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Tone.bg(Colors.white),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Tone.bg(Colors.grey.shade300),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: card.accentColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(card.icon,
                                      color: Tone.fg(Colors.white), size: 20),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(card.title,
                                          style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: Tone.fg(Colors.grey.shade600))),
                                      Row(
                                        children: [
                                          Text("${card.value}${card.unit}",
                                              style: GoogleFonts.inter(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  color: Tone.fg(const Color(0xFF1E293B)))),
                                          if (card.trendDirection != 'stable')
                                            Icon(
                                              card.trendDirection == 'up'
                                                  ? Icons.trending_up
                                                  : Icons.trending_down,
                                              size: 16,
                                              color: card.trendDirection == 'up'
                                                  ? Constants.ctaColorLight
                                                  : Tone.fg(Colors.red),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            if (card.subtitle != null)
                              Text(card.subtitle!,
                                  style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: Tone.fg(Colors.grey.shade600))),
                            if (card.trend != null)
                              Text(card.trend!,
                                  style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: card.accentColor,
                                      fontWeight: FontWeight.w500)),
                            if (card.alerts != null && card.alerts!.isNotEmpty)
                              Container(
                                margin: EdgeInsets.only(top: 8),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color:
                                      Constants.ctaColorLight.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  "${card.alerts!.length} alert${card.alerts!.length > 1 ? 's' : ''}",
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    color: Constants.ctaColorLight,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              )
            : Container(
                height: 160,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: enhancedSummaryCards.length,
                  itemBuilder: (context, index) {
                    final card = enhancedSummaryCards[index];
                    return Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Container(
                        width: 220,
                        margin: EdgeInsets.only(right: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Tone.bg(Colors.white),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Tone.bg(Colors.grey.shade300),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: card.accentColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(card.icon,
                                          color: Tone.fg(Colors.white), size: 20),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(card.title,
                                              style: GoogleFonts.inter(
                                                  fontSize: 12,
                                                  color: Tone.fg(Colors.grey.shade600))),
                                          Row(
                                            children: [
                                              Text("${card.value}${card.unit}",
                                                  style: GoogleFonts.inter(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              if (card.trendDirection !=
                                                  'stable')
                                                Icon(
                                                  card.trendDirection == 'up'
                                                      ? Icons.trending_up
                                                      : Icons.trending_down,
                                                  size: 16,
                                                  color: card.trendDirection ==
                                                          'up'
                                                      ? Constants.ctaColorLight
                                                      : Tone.fg(Colors.red),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 12),
                                if (card.subtitle != null)
                                  Text(card.subtitle!,
                                      style: GoogleFonts.inter(
                                          fontSize: 11,
                                          color: Tone.fg(Colors.grey.shade600))),
                                if (card.trend != null)
                                  Text(card.trend!,
                                      style: GoogleFonts.inter(
                                          fontSize: 11,
                                          color: card.accentColor,
                                          fontWeight: FontWeight.w500)),
                                if (card.alerts != null &&
                                    card.alerts!.isNotEmpty)
                                  Container(
                                    margin: EdgeInsets.only(top: 8),
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Constants.ctaColorLight
                                          .withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                        "${card.alerts!.length} alert(s)",
                                        style: GoogleFonts.inter(
                                            fontSize: 10,
                                            color: Constants.ctaColorLight)),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
      ],
    );
  }

  // Helper method to get the device type for the currently selected device
  String _getSelectedDeviceType() {
    return availableDevices.where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull?.deviceType ?? '';
  }

  Widget _buildMetricsTabView() {
    final isMobile = _isMobile(context);
    final deviceType = _getSelectedDeviceType();

    // Return device-specific metrics based on device type
    if (deviceType == 'device2') {
      return _buildDevice2MetricsView(isMobile);
    } else if (deviceType == 'device3') {
      return _buildDevice3MetricsView(isMobile);
    } else if (deviceType == 'device4') {
      return _buildDevice4MetricsView(isMobile);
    } else if (deviceType == 'device5') {
      return _buildDevice5MetricsView(isMobile);
    } else if (deviceType == 'device6') {
      return _buildDevice6MetricsView(isMobile);
    } else if (deviceType == 'device7') {
      return _buildDevice7MetricsView(isMobile);
    }

    // Default: Device 1 metrics
    return _buildDevice1MetricsView(isMobile);
  }

  // Device 1 Metrics View (Refrigeration units)
  Widget _buildDevice1MetricsView(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Detailed Metrics - Refrigeration Unit",
            style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.w600,
                color: Tone.fg(const Color(0xFF1E293B)))),
        SizedBox(height: 16),
        isMobile
            ? Column(
                children: [
                  // Temperature Section
                  _buildMobileSectionHeader("Temperature Analytics"),
                  SizedBox(height: 12),
                  _buildDetailedTemperatureMetrics(),
                  SizedBox(height: 24),

                  // Pressure Section
                  _buildMobileSectionHeader("Pressure Analytics"),
                  SizedBox(height: 12),
                  _buildDetailedPressureMetrics(),
                  SizedBox(height: 24),

                  // Compressor Section
                  _buildMobileSectionHeader("Compressor Analytics"),
                  SizedBox(height: 12),
                  _buildDetailedCompressorMetrics(),
                  SizedBox(height: 24),

                  // Door Analytics Section
                  _buildMobileSectionHeader("Door Analytics"),
                  SizedBox(height: 12),
                  _buildDesktopDoorMetrics(),
                ],
              )
            : Container(
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.white),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Tone.bg(Colors.grey).withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 5)
                  ],
                ),
                child: Column(
                  children: [
                    // TabBar with corrected and logical order
                    TabBar(
                      isScrollable: false,
                      enableFeedback: false,
                      physics: const NeverScrollableScrollPhysics(),
                      controller: _metricsTabController,
                      tabs: [
                        Tab(text: "Detailed Temperature"),
                        Tab(text: "Detailed Pressure"),
                        Tab(text: "Detailed Compressor"),
                        Tab(text: "Door Analytics"),
                      ],
                      labelColor: Constants.ctaColorLight,
                      unselectedLabelColor: Tone.fg(Colors.grey),
                      indicatorColor: Constants.ctaColorLight,
                    ),

                    // TabBarView with its children reordered to match the TabBar
                    Container(
                      height: 655,
                      child: TabBarView(
                        physics: const NeverScrollableScrollPhysics(),
                        controller: _metricsTabController,
                        children: [
                          // 1. Temperature
                          _buildDetailedTemperatureMetrics(),

                          // 2. Pressure
                          _buildDetailedPressureMetrics(),

                          // 3. Compressor
                          _buildDetailedCompressorMetrics(),

                          // 4. Door
                          Column(
                            children: [
                              SizedBox(height: 16),
                              Container(
                                  height: 100,
                                  child: _buildDesktopDoorMetrics()),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ],
    );
  }

  // Device 2 Metrics View (Multi-zone temperature monitoring)
  Widget _buildDevice2MetricsView(bool isMobile) {
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      return Center(child: Text('No device data available'));
    }

    final zoneCards = <Widget>[

                  _buildZoneTemperatureCard(_getLabel(selectedDevice, "zone_1", "Zone 1"), selectedDevice.temp1, selectedDevice.temp1Min, selectedDevice.temp1Max, selectedDevice.temp1MinTime, selectedDevice.temp1MaxTime, -25, 5, labelKey: "zone_1", deviceId: selectedDevice.deviceId),
                  _buildZoneTemperatureCard(_getLabel(selectedDevice, "zone_2", "Zone 2"), selectedDevice.temp2, selectedDevice.temp2Min, selectedDevice.temp2Max, selectedDevice.temp2MinTime, selectedDevice.temp2MaxTime, -25, 5, labelKey: "zone_2", deviceId: selectedDevice.deviceId),
                  _buildZoneTemperatureCard(_getLabel(selectedDevice, "zone_3", "Zone 3"), selectedDevice.temp3, selectedDevice.temp3Min, selectedDevice.temp3Max, selectedDevice.temp3MinTime, selectedDevice.temp3MaxTime, -25, 5, labelKey: "zone_3", deviceId: selectedDevice.deviceId),
                  _buildZoneTemperatureCard(_getLabel(selectedDevice, "zone_4", "Zone 4"), selectedDevice.temp4, selectedDevice.temp4Min, selectedDevice.temp4Max, selectedDevice.temp4MinTime, selectedDevice.temp4MaxTime, -25, 5, labelKey: "zone_4", deviceId: selectedDevice.deviceId),
                  _buildZoneTemperatureCard(_getLabel(selectedDevice, "zone_5", "Zone 5"), selectedDevice.temp5, selectedDevice.temp5Min, selectedDevice.temp5Max, selectedDevice.temp5MinTime, selectedDevice.temp5MaxTime, -25, 5, labelKey: "zone_5", deviceId: selectedDevice.deviceId),
                  _buildZoneTemperatureCard(_getLabel(selectedDevice, "zone_6", "Zone 6"), selectedDevice.temp6, selectedDevice.temp6Min, selectedDevice.temp6Max, selectedDevice.temp6MinTime, selectedDevice.temp6MaxTime, -25, 5, labelKey: "zone_6", deviceId: selectedDevice.deviceId),
                  _buildZoneTemperatureCard(_getLabel(selectedDevice, "zone_7", "Zone 7"), selectedDevice.temp7, selectedDevice.temp7Min, selectedDevice.temp7Max, selectedDevice.temp7MinTime, selectedDevice.temp7MaxTime, -25, 5, labelKey: "zone_7", deviceId: selectedDevice.deviceId),
                  _buildZoneTemperatureCard(_getLabel(selectedDevice, "zone_8", "Zone 8"), selectedDevice.temp8, selectedDevice.temp8Min, selectedDevice.temp8Max, selectedDevice.temp8MinTime, selectedDevice.temp8MaxTime, -25, 5, labelKey: "zone_8", deviceId: selectedDevice.deviceId),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isPhoneLayout(context) ? "Temperature zones" : "Detailed Metrics - Multi-Zone Temperature Monitor",
            style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.w600)),
        SizedBox(height: 16),
        Container(
          decoration: isPhoneLayout(context) ? _webPanelBox() : BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Tone.bg(Colors.grey).withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 5)
            ],
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Average Temperature Card
              if (!isPhoneLayout(context)) Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.white),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
                  boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Average Temperature",
                            style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Tone.fg(const Color(0xFF64748B)),
                                fontWeight: FontWeight.w500)),
                        SizedBox(height: 4),
                        Text(
                            "${selectedDevice.device2AvgTemp?.toStringAsFixed(1) ?? '--'}°C",
                            style: GoogleFonts.inter(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Tone.fg(const Color(0xFF0F172A)))),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Constants.ctaColorLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Iconsax.chart, size: 28, color: Tone.fg(Colors.white)),
                    ),
                  ],
                ),
              ),
              if (!isPhoneLayout(context)) const SizedBox(height: 24),

              // Zone Temperature Bar Chart
              Text(isPhoneLayout(context) ? "Zone comparison" : "Zone Temperature Comparison",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              Container(
                height: 220,
                padding: EdgeInsets.only(top: 16, right: 16),
                child: _buildDevice2ZoneBarChart(selectedDevice),
              ),
              SizedBox(height: 24),

              // Zone Temperature Grid
              Text(isPhoneLayout(context) ? "Zone readings" : "Zone Temperatures",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              _readingGrid(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: isMobile ? 2 : 4,
                mainAxisSpacing: 12, crossAxisSpacing: 12,
                childAspectRatio: isMobile ? 1.4 : 1.8,
                children: zoneCards,
              ),
              SizedBox(height: 24),

              // Temperature Distribution Pie Chart
              Text(isPhoneLayout(context) ? "Temperature distribution" : "Temperature Distribution",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              Container(
                height: 200,
                child: _buildDevice2TempDistributionChart(selectedDevice),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Bar chart for Device 2 zone temperatures
  Widget _buildDevice2ZoneBarChart(LatestDeviceData device) {
    final zones = [
      {'name': 'Z1', 'temp': device.temp1 ?? 0.0},
      {'name': 'Z2', 'temp': device.temp2 ?? 0.0},
      {'name': 'Z3', 'temp': device.temp3 ?? 0.0},
      {'name': 'Z4', 'temp': device.temp4 ?? 0.0},
      {'name': 'Z5', 'temp': device.temp5 ?? 0.0},
      {'name': 'Z6', 'temp': device.temp6 ?? 0.0},
      {'name': 'Z7', 'temp': device.temp7 ?? 0.0},
      {'name': 'Z8', 'temp': device.temp8 ?? 0.0},
    ];

    final barColor = Constants.ctaColorLight;

    final temps = zones.map((z) => z['temp'] as double).toList();
    final maxTemp = temps.isNotEmpty ? temps.reduce((a, b) => a > b ? a : b) : 10.0;
    final minTemp = temps.isNotEmpty ? temps.reduce((a, b) => a < b ? a : b) : -10.0;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxTemp + 5,
        minY: minTemp - 5,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                '${_getLabel(device, "zone_${groupIndex + 1}", "Zone ${groupIndex + 1}")}\n${rod.toY.toStringAsFixed(1)}°C',
                GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 12),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < zones.length) {
                  return Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(zones[index]['name'] as String,
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500)),
                  );
                }
                return Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) => Text('${value.toInt()}°',
                  style: GoogleFonts.inter(fontSize: 10, color: Tone.fg(Colors.grey[600]))),
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 5,
          getDrawingHorizontalLine: (value) => FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(zones.length, (index) {
          final temp = zones[index]['temp'] as double;
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: temp,
                color: barColor,
                width: 24,
                borderRadius: BorderRadius.vertical(
                  top: temp >= 0 ? Radius.circular(12) : Radius.zero,
                  bottom: temp < 0 ? Radius.circular(12) : Radius.zero,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // Pie chart showing temperature distribution for Device 2
  Widget _buildDevice2TempDistributionChart(LatestDeviceData device) {
    final temps = [
      device.temp1, device.temp2, device.temp3, device.temp4,
      device.temp5, device.temp6, device.temp7, device.temp8,
    ].where((t) => t != null).toList();

    if (temps.isEmpty) {
      return Center(child: Text('No temperature data', style: GoogleFonts.inter(color: Tone.fg(Colors.grey))));
    }

    int normal = 0, low = 0, high = 0;
    for (var t in temps) {
      if (t! < -25) {
        low++;
      } else if (t > 5) {
        high++;
      } else {
        normal++;
      }
    }

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: [
                if (normal > 0)
                  PieChartSectionData(
                    value: normal.toDouble(),
                    color: Constants.ctaColorLight,
                    title: '$normal',
                    radius: 50,
                    titleStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Tone.fg(Colors.white)),
                  ),
                if (low > 0)
                  PieChartSectionData(
                    value: low.toDouble(),
                    color: Tone.auto(Colors.blue),
                    title: '$low',
                    radius: 50,
                    titleStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Tone.fg(Colors.white)),
                  ),
                if (high > 0)
                  PieChartSectionData(
                    value: high.toDouble(),
                    color: Tone.auto(Colors.red),
                    title: '$high',
                    radius: 50,
                    titleStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Tone.fg(Colors.white)),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(width: 16),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLegendItem("Normal (-25 to 5°C)", Constants.ctaColorLight),
            SizedBox(height: 8),
            _buildLegendItem("Too Low (< -25°C)", Tone.auto(Colors.blue)),
            SizedBox(height: 8),
            _buildLegendItem("Too High (> 5°C)", Tone.auto(Colors.red)),
          ],
        ),
      ],
    );
  }

  // Helper widget for zone temperature card
  String _formatTimestamp(String? isoTimestamp) {
    if (isoTimestamp == null) return '--:--';
    try {
      final dt = DateTime.parse(isoTimestamp);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '--:--';
    }
  }

  Widget _buildZoneTemperatureCard(String zoneName, double? temperature, double? minTemp, double? maxTemp, String? minTime, String? maxTime, double minThreshold, double maxThreshold, {String? labelKey, String? deviceId}) {
    Color statusColor = Tone.auto(Colors.grey);
    String status = "No Data";

    if (temperature != null) {
      if (temperature < minThreshold) {
        statusColor = Tone.auto(Colors.blue);
        status = "Low";
      } else if (temperature > maxThreshold) {
        statusColor = Tone.auto(Colors.red);
        status = "High";
      } else {
        statusColor = Constants.ctaColorLight;
        status = "Normal";
      }
    }

    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: zoneName,
        value: "${temperature?.toStringAsFixed(1) ?? '--'}°C",
        icon: Icons.thermostat_outlined, color: statusColor,
        onLongPress: labelKey != null && deviceId != null
          ? () => _showRenameLabelDialog(labelKey, zoneName, deviceId) : null,
        details: [
          status,
          "Min: ${minTemp?.toStringAsFixed(1) ?? '--'}° · ${_formatTimestamp(minTime)}",
          "Max: ${maxTemp?.toStringAsFixed(1) ?? '--'}° · ${_formatTimestamp(maxTime)}",
        ]);
    }
    return Container(
      padding: EdgeInsets.all(isPhoneLayout(context) ? 12 : 10),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 12),
        border: Border.all(
          color: isPhoneLayout(context) ? GasPalette.border : (status == "Normal" ? Tone.auto(const Color(0xFFF1F5F9)) : statusColor),
          width: isPhoneLayout(context) ? 1 : (status == "Normal" ? 1 : 2),
        ),
        boxShadow: isPhoneLayout(context) ? [] : [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onLongPress: labelKey != null && deviceId != null
                ? () => _showRenameLabelDialog(labelKey, zoneName, deviceId)
                : null,
            child: Text(zoneName, textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 12, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade700))),
          ),
          SizedBox(height: 2),
          Text("${temperature?.toStringAsFixed(1) ?? '--'}°C",
              style: GoogleFonts.inter(
                  fontSize: 18, fontWeight: FontWeight.bold, color: statusColor)),
          SizedBox(height: 4),
          // Min/Max row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Column(
                children: [
                  Text("Min", style: GoogleFonts.inter(fontSize: 9, color: Tone.fg(Colors.grey[500]))),
                  Text("${minTemp?.toStringAsFixed(1) ?? '--'}°",
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: Tone.fg(Colors.blue))),
                  Text(_formatTimestamp(minTime),
                      style: GoogleFonts.inter(fontSize: 8, color: Tone.fg(Colors.grey[400]))),
                ],
              ),
              Container(
                height: 30,
                width: 1,
                margin: EdgeInsets.symmetric(horizontal: 8),
                color: Tone.bg(Colors.grey.shade300),
              ),
              Column(
                children: [
                  Text("Max", style: GoogleFonts.inter(fontSize: 9, color: Tone.fg(Colors.grey[500]))),
                  Text("${maxTemp?.toStringAsFixed(1) ?? '--'}°",
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: Tone.fg(Colors.red))),
                  Text(_formatTimestamp(maxTime),
                      style: GoogleFonts.inter(fontSize: 8, color: Tone.fg(Colors.grey[400]))),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Phone readings take their natural height; larger screens retain the grid.
  Widget _readingGrid({
    required int crossAxisCount,
    required List<Widget> children,
    bool shrinkWrap = false,
    ScrollPhysics? physics,
    double mainAxisSpacing = 0,
    double crossAxisSpacing = 0,
    double childAspectRatio = 1,
    double? mainAxisExtent,
  }) {
    if (isPhoneLayout(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: mainAxisSpacing),
          children[i],
        ],
      ]);
    }
    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: shrinkWrap, physics: physics,
      mainAxisSpacing: mainAxisSpacing, crossAxisSpacing: crossAxisSpacing,
      childAspectRatio: childAspectRatio, mainAxisExtent: mainAxisExtent,
      children: children,
    );
  }

  Widget _phoneReadingCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    List<String> details = const [],
    VoidCallback? onLongPress,
  }) {
    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: GasPalette.panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: GasPalette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: GasPalette.ink2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: GasPalette.ink,
              ),
            ),
            for (final detail in details) ...[
              const SizedBox(height: 6),
              Text(
                detail,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  height: 1.4,
                  color: GasPalette.ink2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Device 3 Metrics View (Ice machine monitoring)
  Widget _buildDevice3MetricsView(bool isMobile) {
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      return Center(child: Text('No device data available'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedDevice.missingIceTemperatureSensors.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.errorContainer, borderRadius: BorderRadius.circular(16)),
            child: Text('Temperature readings unavailable\n\nMissing: ${selectedDevice.missingIceTemperatureSensors.join(', ')}. The latest device message has invalid or missing readings. Check the probes, ADC supply and wiring. Missing values are not zero degrees.',
              style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
          ),
          const SizedBox(height: 16),
        ],
        Text("Detailed Metrics - Ice Machine",
            style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.w600)),
        SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Tone.bg(Colors.grey).withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 5)
            ],
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Temperature Metrics
              Text("Temperature Readings",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              _readingGrid(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisCount: isMobile ? 2 : 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: isMobile ? 0.9 : 1.1,
                children: [
                  _buildDevice3MetricCard(
                    "High Side Temp",
                    selectedDevice.hsTemp,
                    "°C",
                    Iconsax.arrow_up_2,
                    Tone.auto(Colors.orange),
                    minValue: selectedDevice.hsTempMin,
                    maxValue: selectedDevice.hsTempMax,
                    minTime: selectedDevice.hsTempMinTime,
                    maxTime: selectedDevice.hsTempMaxTime,
                  ),
                  _buildDevice3MetricCard(
                    "Low Side Temp",
                    selectedDevice.lsTemp,
                    "°C",
                    Iconsax.arrow_down,
                    Tone.auto(Colors.blue),
                    minValue: selectedDevice.lsTempMin,
                    maxValue: selectedDevice.lsTempMax,
                    minTime: selectedDevice.lsTempMinTime,
                    maxTime: selectedDevice.lsTempMaxTime,
                  ),
                  _buildDevice3MetricCard(
                    "Ice Temp",
                    selectedDevice.iceTemp,
                    "°C",
                    FontAwesomeIcons.snowflake,
                    Tone.auto(Colors.cyan),
                    minValue: selectedDevice.iceTempMin,
                    maxValue: selectedDevice.iceTempMax,
                    minTime: selectedDevice.iceTempMinTime,
                    maxTime: selectedDevice.iceTempMaxTime,
                  ),
                  _buildDevice3MetricCard(
                    "Air Temp",
                    selectedDevice.airTemp,
                    "°C",
                    Iconsax.wind,
                    Constants.ctaColorLight,
                    minValue: selectedDevice.airTempMin,
                    maxValue: selectedDevice.airTempMax,
                    minTime: selectedDevice.airTempMinTime,
                    maxTime: selectedDevice.airTempMaxTime,
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Total Current Section (expanded with harvest times, energy & cost)
              Text("Total Current",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              // Amps + Power + Energy row
              _readingGrid(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisCount: isMobile ? 2 : 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: isMobile ? 1.3 : 1.5,
                children: [
                  _buildDevice3MetricCard(
                    "Amps",
                    selectedDevice.amps,
                    "A",
                    FontAwesomeIcons.bolt,
                    Tone.auto(Colors.amber),
                  ),
                  _buildDevice3MetricCard(
                    "Power",
                    selectedDevice.powerKw,
                    " kW",
                    FontAwesomeIcons.plug,
                    Tone.auto(Colors.deepOrange),
                  ),
                  _buildDevice3MetricCard(
                    "Energy (24h)",
                    selectedDevice.energyConsumed24h,
                    " kWh",
                    FontAwesomeIcons.chartBar,
                    Tone.auto(Colors.teal),
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Financial Metrics
              Text("Financial Metrics",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              _buildFinancialMetricsCard(selectedDevice),
              SizedBox(height: 24),

              // Temperature Comparison Bar Chart
              Text("Temperature Comparison",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              Container(
                height: 220,
                padding: EdgeInsets.only(top: 16, right: 16),
                child: _buildDevice3TempBarChart(selectedDevice),
              ),
              SizedBox(height: 24),

              IceOutputCard(harvests: selectedDevice.harvestCount, factor: selectedDevice.iceKgPerHarvest),
              const SizedBox(height: 24),
              // Status Indicators
              Text("System Status",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              MobileFormRow(
                children: [
                  Expanded(
                    child: _buildDevice3HarvestCard(
                      selectedDevice.harvsw == true,
                      selectedDevice.lastHarvestTime,
                      selectedDevice.harvestCount,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildDevice3StatusCard(
                      "Water Level",
                      selectedDevice.wtrlvl != null
                          ? "${selectedDevice.wtrlvl!.toStringAsFixed(0)}%"
                          : "--",
                      _getWaterLevelColor(selectedDevice.wtrlvl),
                      FontAwesomeIcons.water,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),

              // Water Level Gauge Chart
              Text("Water Level Indicator",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              Container(
                height: isPhoneLayout(context) ? null : 180,
                child: _buildDevice3WaterLevelGauge(selectedDevice),
              ),
              SizedBox(height: 24),

              // Ice Machine Status Overview
              Text("Status Overview",
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              Container(
                height: isPhoneLayout(context) ? null : 180,
                child: _buildDevice3StatusPieChart(selectedDevice),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Bar chart for Device 3 temperatures
  Widget _buildDevice3TempBarChart(LatestDeviceData device) {
    final temps = [
      {'name': 'High Side', 'temp': device.hsTemp, 'color': Tone.auto(Colors.orange)},
      {'name': 'Low Side', 'temp': device.lsTemp, 'color': Tone.auto(Colors.blue)},
      {'name': 'Ice', 'temp': device.iceTemp, 'color': Tone.auto(Colors.cyan)},
      {'name': 'Air', 'temp': device.airTemp, 'color': Constants.ctaColorLight},
    ].where((t) => t['temp'] is double && (t['temp'] as double).isFinite).toList();
    if (temps.isEmpty) return Center(child: Text('No valid temperature readings', style: GoogleFonts.inter(color: GasPalette.ink2)));

    final tempValues = temps.map((t) => t['temp'] as double).toList();
    final maxTemp = tempValues.isNotEmpty ? tempValues.reduce((a, b) => a > b ? a : b) : 50.0;
    final minTemp = tempValues.isNotEmpty ? tempValues.reduce((a, b) => a < b ? a : b) : -10.0;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxTemp + 10,
        minY: minTemp < 0 ? minTemp - 5 : 0,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                '${temps[groupIndex]['name']}\n${rod.toY.toStringAsFixed(1)}°C',
                GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 12),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < temps.length) {
                  return Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(temps[index]['name'] as String,
                        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w500)),
                  );
                }
                return Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) => Text('${value.toInt()}°',
                  style: GoogleFonts.inter(fontSize: 10, color: Tone.fg(Colors.grey[600]))),
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 10,
          getDrawingHorizontalLine: (value) => FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(temps.length, (index) {
          final temp = temps[index]['temp'] as double;
          final color = temps[index]['color'] as Color;
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: temp,
                color: color,
                width: 40,
                borderRadius: BorderRadius.vertical(
                  top: temp >= 0 ? Radius.circular(6) : Radius.zero,
                  bottom: temp < 0 ? Radius.circular(6) : Radius.zero,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // Water level gauge for Device 3
  Widget _buildDevice3WaterLevelGauge(LatestDeviceData device) {
    final waterLevel = device.wtrlvl ?? 0.0;
    final color = _getWaterLevelColor(device.wtrlvl);

    // Format timestamps helper
    String formatTimestamp(String? isoTimestamp) {
      if (isoTimestamp == null) return 'Never';
      try {
        final dateTime = DateTime.parse(isoTimestamp).toLocal();
        final now = DateTime.now();
        final diff = now.difference(dateTime);

        if (diff.inMinutes < 60) {
          return '${diff.inMinutes}m ago';
        } else if (diff.inHours < 24) {
          return '${diff.inHours}h ago';
        } else if (diff.inDays < 7) {
          return '${diff.inDays}d ago';
        } else {
          return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
        }
      } catch (e) {
        return 'Unknown';
      }
    }

    if (isPhoneLayout(context)) {
      return Container(
        key: const ValueKey('phone-water-level-gauge'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: GasPalette.panel,
          borderRadius: BorderRadius.circular(14), border: Border.all(color: GasPalette.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Water Level', style: gasBody(context).copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, constraints) {
            final size = constraints.maxWidth.clamp(0.0, 144.0);
            return Center(child: SizedBox.square(dimension: size, child: PieChart(
              PieChartData(startDegreeOffset: 180, sectionsSpace: 0,
                centerSpaceRadius: size * 0.30,
                sections: [
                  PieChartSectionData(value: waterLevel.clamp(0, 100).toDouble(),
                    color: color, title: '', radius: size * 0.16),
                  PieChartSectionData(value: 100 - waterLevel.clamp(0, 100).toDouble(),
                    color: GasPalette.border, title: '', radius: size * 0.16),
                ],
              ),
            )));
          }),
          const SizedBox(height: 14),
          Text('${waterLevel.toStringAsFixed(1)}%', textAlign: TextAlign.center,
            style: gasData(context).copyWith(fontSize: 28, color: GasPalette.ink)),
          const SizedBox(height: 4),
          Text(waterLevel < 20 ? 'Low - Refill Needed' : waterLevel > 90 ? 'High' : 'Normal',
            textAlign: TextAlign.center, style: gasBody(context).copyWith(color: color)),
          const SizedBox(height: 14),
          Text('Empty: ${formatTimestamp(device.wtrlvlLastEmpty)}', style: gasBody(context)),
          const SizedBox(height: 6),
          Text('Full: ${formatTimestamp(device.wtrlvlLastFull)}', style: gasBody(context)),
        ]),
      );
    }

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: PieChart(
            PieChartData(
              startDegreeOffset: 180,
              sectionsSpace: 0,
              centerSpaceRadius: 50,
              sections: [
                PieChartSectionData(
                  value: waterLevel,
                  color: color,
                  title: '',
                  radius: 30,
                ),
                PieChartSectionData(
                  value: 100 - waterLevel,
                  color: Tone.auto(Colors.grey.shade200),
                  title: '',
                  radius: 30,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Water Level',
                  style: GoogleFonts.inter(fontSize: 14, color: Tone.fg(Colors.grey[600]))),
              SizedBox(height: 4),
              Text('${waterLevel.toStringAsFixed(1)}%',
                  style: GoogleFonts.inter(fontSize: 36, fontWeight: FontWeight.bold, color: color)),
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withOpacity(0.3)),
                ),
                child: Text(
                  waterLevel < 20 ? 'Low - Refill Needed' : waterLevel > 90 ? 'High' : 'Normal',
                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: color),
                ),
              ),
              SizedBox(height: 12),
              // Water level timestamps
              Row(
                children: [
                  Icon(Icons.arrow_downward, size: 12, color: Tone.fg(Colors.red[400])),
                  SizedBox(width: 4),
                  Text('Empty: ',
                      style: GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey[600]))),
                  Text(formatTimestamp(device.wtrlvlLastEmpty),
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: Tone.fg(Colors.red[400]))),
                ],
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.arrow_upward, size: 12, color: Tone.fg(Colors.green[400])),
                  SizedBox(width: 4),
                  Text('Full: ',
                      style: GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey[600]))),
                  Text(formatTimestamp(device.wtrlvlLastFull),
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: Tone.fg(Colors.green[400]))),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Status pie chart for Device 3
  Widget _buildDevice3StatusPieChart(LatestDeviceData device) {
    if (device.missingIceTemperatureSensors.isNotEmpty) {
      return Text('Health score unavailable: temperature readings are missing.', style: GoogleFonts.inter(color: GasPalette.ink2));
    }
    final harvestActive = device.harvsw == true;
    final waterLevel = device.wtrlvl ?? 0.0;
    final waterOk = waterLevel >= 20 && waterLevel <= 90;

    // Calculate simple health score
    int healthyMetrics = 0;
    int totalMetrics = 0;

    // Check temperatures are in reasonable ranges
    if (device.hsTemp != null) {
      totalMetrics++;
      if (device.hsTemp! > 20 && device.hsTemp! < 80) healthyMetrics++;
    }
    if (device.lsTemp != null) {
      totalMetrics++;
      if (device.lsTemp! > -20 && device.lsTemp! < 30) healthyMetrics++;
    }
    if (device.iceTemp != null) {
      totalMetrics++;
      if (device.iceTemp! > -30 && device.iceTemp! < 10) healthyMetrics++;
    }
    if (device.wtrlvl != null) {
      totalMetrics++;
      if (waterOk) healthyMetrics++;
    }

    final healthPercent = totalMetrics > 0 ? (healthyMetrics / totalMetrics * 100) : 0.0;

    if (isPhoneLayout(context)) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: GasPalette.panel,
          borderRadius: BorderRadius.circular(14), border: Border.all(color: GasPalette.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${healthPercent.toStringAsFixed(0)}% healthy readings', style: gasTitle(context)),
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
            value: healthPercent / 100, minHeight: 8,
            backgroundColor: GasPalette.border, color: Constants.ctaColorLight)),
          const SizedBox(height: 14),
          _buildStatusIndicator('Harvest', harvestActive ? 'Active' : 'Idle', harvestActive ? Tone.auto(Colors.orange) : Tone.auto(Colors.grey)),
          const SizedBox(height: 10),
          _buildStatusIndicator('Water', waterOk ? 'Normal' : 'Alert', waterOk ? Constants.ctaColorLight : Tone.auto(Colors.red)),
          const SizedBox(height: 10),
          _buildStatusIndicator('System', healthPercent >= 75 ? 'Healthy' : 'Check', healthPercent >= 75 ? Constants.ctaColorLight : Tone.auto(Colors.orange)),
        ]),
      );
    }

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 35,
              sections: [
                PieChartSectionData(
                  value: healthPercent,
                  color: Constants.ctaColorLight,
                  title: '${healthPercent.toStringAsFixed(0)}%',
                  radius: 45,
                  titleStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Tone.fg(Colors.white)),
                ),
                PieChartSectionData(
                  value: 100 - healthPercent,
                  color: Tone.auto(Colors.grey.shade300),
                  title: '',
                  radius: 45,
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatusIndicator('Harvest', harvestActive ? 'Active' : 'Idle', harvestActive ? Tone.auto(Colors.orange) : Tone.auto(Colors.grey)),
              SizedBox(height: 8),
              _buildStatusIndicator('Water', waterOk ? 'Normal' : 'Alert', waterOk ? Constants.ctaColorLight : Tone.auto(Colors.red)),
              SizedBox(height: 8),
              _buildStatusIndicator('System', healthPercent >= 75 ? 'Healthy' : 'Check', healthPercent >= 75 ? Constants.ctaColorLight : Tone.auto(Colors.orange)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusIndicator(String label, String status, Color color) {
    if (isPhoneLayout(context)) {
      return Wrap(spacing: 6, runSpacing: 4, children: [
        Text('$label:', style: gasBody(context)),
        Text(status, style: gasBody(context).copyWith(color: color, fontWeight: FontWeight.w600)),
      ]);
    }
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 8),
        Text('$label: ', style: GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.grey[600]))),
        Text(status, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }

  // Helper widget for Device 3 metric card with min/max
  Widget _buildDevice3MetricCard(String title, double? value, String unit, IconData icon, Color color,
      {double? minValue, double? maxValue, String? minTime, String? maxTime}) {
    final isMobile = _isMobile(context);

    // Format timestamp to show only time
    String formatTime(String? isoTime) {
      if (isoTime == null) return '--';
      try {
        final dt = DateTime.parse(isoTime);
        return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        return '--';
      }
    }

    // Format timestamp to show date and time
    String formatDateTime(String? isoTime) {
      if (isoTime == null) return '--';
      try {
        final dt = DateTime.parse(isoTime);
        return '${dt.day}/${dt.month} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        return '--';
      }
    }

    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: title,
        value: "${value?.toStringAsFixed(1) ?? '--'}$unit", icon: icon, color: color,
        details: [if (minValue != null || maxValue != null) ...[
          "Min: ${minValue?.toStringAsFixed(1) ?? '--'}$unit · ${formatDateTime(minTime)}",
          "Max: ${maxValue?.toStringAsFixed(1) ?? '--'}$unit · ${formatDateTime(maxTime)}",
        ]]);
    }
    return Container(
      padding: EdgeInsets.all(isMobile ? 8 : 12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: isMobile ? 20 : 24),
          SizedBox(height: 4),
          Text(title,
              style: GoogleFonts.inter(
                  fontSize: isMobile ? 10 : 11, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade700)),
              textAlign: TextAlign.center),
          SizedBox(height: 2),
          Text("${value?.toStringAsFixed(1) ?? '--'}$unit",
              style: GoogleFonts.inter(
                  fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.bold, color: color)),
          // Show min/max if available
          if (minValue != null || maxValue != null) ...[
            SizedBox(height: 4),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.grey.shade100),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                children: [
                  // Min value row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_downward, size: isMobile ? 10 : 12, color: Tone.fg(Colors.blue)),
                      SizedBox(width: 2),
                      Text(
                        "${minValue?.toStringAsFixed(1) ?? '--'}$unit",
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 9 : 10,
                          fontWeight: FontWeight.w600,
                          color: Tone.fg(Colors.blue),
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        formatDateTime(minTime),
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 8 : 9,
                          color: Tone.fg(Colors.grey.shade600),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2),
                  // Max value row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_upward, size: isMobile ? 10 : 12, color: Tone.fg(Colors.red)),
                      SizedBox(width: 2),
                      Text(
                        "${maxValue?.toStringAsFixed(1) ?? '--'}$unit",
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 9 : 10,
                          fontWeight: FontWeight.w600,
                          color: Tone.fg(Colors.red),
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        formatDateTime(maxTime),
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 8 : 9,
                          color: Tone.fg(Colors.grey.shade600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompressorCard(int compNum, double? avgAmp, bool isOn,
      {double? minValue, double? maxValue, String? minTime, String? maxTime,
       double? ph1, double? ph2, double? ph3, String? label, String? labelKey, String? deviceId}) {
    final isMobile = _isMobile(context);
    final color = isOn ? Tone.auto(Colors.green) : Tone.auto(Colors.grey.shade400);

    String formatDateTime(String? isoTime) {
      if (isoTime == null) return '--';
      try {
        final dt = DateTime.parse(isoTime);
        return '${dt.day}/${dt.month} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        return '--';
      }
    }

    Widget phaseChip(String label, double? value) {
      final phaseOn = value != null && value > 0.5;
      final phColor = phaseOn ? Tone.auto(Colors.green) : Tone.auto(Colors.grey.shade400);
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: phaseOn ? Tone.bg(Colors.green).withOpacity(0.1) : Tone.bg(Colors.grey.shade100),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: phaseOn ? Tone.bg(Colors.green).withOpacity(0.3) : Tone.bg(Colors.grey.shade300), width: 0.5),
        ),
        child: Text(
          "$label: ${value?.toStringAsFixed(1) ?? '--'}A",
          style: GoogleFonts.inter(fontSize: isMobile ? 8 : 9, fontWeight: FontWeight.w600, color: phColor),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: label ?? "Comp $compNum",
        value: "${avgAmp?.toStringAsFixed(1) ?? '--'} A",
        icon: Icons.electric_bolt_outlined, color: color,
        onLongPress: labelKey != null && deviceId != null
          ? () => _showRenameLabelDialog(labelKey, label ?? "Comp $compNum", deviceId) : null,
        details: [isOn ? 'ON' : 'OFF',
          "Ph1: ${ph1?.toStringAsFixed(1) ?? '--'}A",
          "Ph2: ${ph2?.toStringAsFixed(1) ?? '--'}A",
          "Ph3: ${ph3?.toStringAsFixed(1) ?? '--'}A",
          if (minValue != null || maxValue != null) ...[
            "Min: ${minValue?.toStringAsFixed(1) ?? '--'}A · ${formatDateTime(minTime)}",
            "Max: ${maxValue?.toStringAsFixed(1) ?? '--'}A · ${formatDateTime(maxTime)}",
          ],
        ]);
    }
    return Container(
      padding: EdgeInsets.all(isMobile ? 6 : 8),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isOn ? Tone.bg(const Color(0xFFF1F5F9)) : Tone.bg(Colors.grey.shade300),
          width: 1,
        ),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isOn ? Icons.circle : Icons.circle_outlined,
            color: color,
            size: isMobile ? 14 : 18,
          ),
          SizedBox(height: 2),
          GestureDetector(
            onLongPress: labelKey != null && deviceId != null
                ? () => _showRenameLabelDialog(labelKey, label ?? "Comp $compNum", deviceId)
                : null,
            child: Text(label ?? "Comp $compNum",
                style: GoogleFonts.inter(fontSize: isMobile ? 10 : 11, fontWeight: FontWeight.w600, color: Tone.fg(Colors.grey.shade800))),
          ),
          SizedBox(height: 2),
          Text("${avgAmp?.toStringAsFixed(1) ?? '--'} A",
              style: GoogleFonts.inter(fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.bold, color: color)),
          SizedBox(height: 2),
          Text(isOn ? 'ON' : 'OFF',
              style: GoogleFonts.inter(fontSize: isMobile ? 9 : 10, fontWeight: FontWeight.w600, color: color)),
          SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: phaseChip("Ph1", ph1)),
              SizedBox(width: 3),
              Expanded(child: phaseChip("Ph2", ph2)),
              SizedBox(width: 3),
              Expanded(child: phaseChip("Ph3", ph3)),
            ],
          ),
          if (minValue != null || maxValue != null) ...[
            SizedBox(height: 6),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.grey.shade100),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_downward, size: isMobile ? 10 : 12, color: Tone.fg(Colors.blue)),
                      SizedBox(width: 2),
                      Text("${minValue?.toStringAsFixed(1) ?? '--'}A",
                          style: GoogleFonts.inter(fontSize: isMobile ? 8 : 9, fontWeight: FontWeight.w600, color: Tone.fg(Colors.blue))),
                      SizedBox(width: 4),
                      Text(formatDateTime(minTime),
                          style: GoogleFonts.inter(fontSize: isMobile ? 7 : 8, color: Tone.fg(Colors.grey.shade600))),
                    ],
                  ),
                  SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_upward, size: isMobile ? 10 : 12, color: Tone.fg(Colors.red)),
                      SizedBox(width: 2),
                      Text("${maxValue?.toStringAsFixed(1) ?? '--'}A",
                          style: GoogleFonts.inter(fontSize: isMobile ? 8 : 9, fontWeight: FontWeight.w600, color: Tone.fg(Colors.red))),
                      SizedBox(width: 4),
                      Text(formatDateTime(maxTime),
                          style: GoogleFonts.inter(fontSize: isMobile ? 7 : 8, color: Tone.fg(Colors.grey.shade600))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Device 4 Metrics View (Multi-Compressor Amp Monitor)
  Widget _buildDevice4MetricsView(bool isMobile) {
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      return Center(child: Text('No device data available'));
    }

    List<double?> compAvgs = [];
    List<List<double?>> compPhases = [];
    List<double?> compAvgMins = [selectedDevice.comp1AvgMin, selectedDevice.comp2AvgMin, selectedDevice.comp3AvgMin, selectedDevice.comp4AvgMin, selectedDevice.comp5AvgMin, selectedDevice.comp6AvgMin, selectedDevice.comp7AvgMin, selectedDevice.comp8AvgMin];
    List<double?> compAvgMaxs = [selectedDevice.comp1AvgMax, selectedDevice.comp2AvgMax, selectedDevice.comp3AvgMax, selectedDevice.comp4AvgMax, selectedDevice.comp5AvgMax, selectedDevice.comp6AvgMax, selectedDevice.comp7AvgMax, selectedDevice.comp8AvgMax];
    List<String?> compMinTimes = [selectedDevice.comp1AvgMinTime, selectedDevice.comp2AvgMinTime, selectedDevice.comp3AvgMinTime, selectedDevice.comp4AvgMinTime, selectedDevice.comp5AvgMinTime, selectedDevice.comp6AvgMinTime, selectedDevice.comp7AvgMinTime, selectedDevice.comp8AvgMinTime];
    List<String?> compMaxTimes = [selectedDevice.comp1AvgMaxTime, selectedDevice.comp2AvgMaxTime, selectedDevice.comp3AvgMaxTime, selectedDevice.comp4AvgMaxTime, selectedDevice.comp5AvgMaxTime, selectedDevice.comp6AvgMaxTime, selectedDevice.comp7AvgMaxTime, selectedDevice.comp8AvgMaxTime];

    for (int c = 1; c <= 8; c++) {
      final ph1 = _getCompPhase(selectedDevice, c, 1);
      final ph2 = _getCompPhase(selectedDevice, c, 2);
      final ph3 = _getCompPhase(selectedDevice, c, 3);
      compPhases.add([ph1, ph2, ph3]);
      compAvgs.add(_compressorAvg(ph1, ph2, ph3));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Detailed Metrics - Multi-Compressor Amp Monitor",
            style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.w600)),
        SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Tone.bg(Colors.grey).withOpacity(0.1), spreadRadius: 1, blurRadius: 5)
            ],
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Compressor Averages", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              _readingGrid(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisCount: isMobile ? 2 : 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: isMobile ? 0.48 : 0.52,
                children: List.generate(8, (i) {
                  final isOn = compAvgs[i] != null && compAvgs[i]! > 0.5;
                  return _buildCompressorCard(
                    i + 1,
                    compAvgs[i],
                    isOn,
                    minValue: compAvgMins[i],
                    maxValue: compAvgMaxs[i],
                    minTime: compMinTimes[i],
                    maxTime: compMaxTimes[i],
                    ph1: compPhases[i][0],
                    ph2: compPhases[i][1],
                    ph3: compPhases[i][2],
                    label: _getLabel(selectedDevice, "comp_${i + 1}", "Comp ${i + 1}"),
                    labelKey: "comp_${i + 1}",
                    deviceId: selectedDevice.deviceId,
                  );
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Device 5 Metrics View (Relay Controller)
  Widget _buildDevice5MetricsView(bool isMobile) {
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      return Center(child: Text('No device data available'));
    }

    final onCount = selectedDevice.relaysOnCount ?? 0;
    final offCount = selectedDevice.relaysOffCount ?? 0;
    final totalReadings = selectedDevice.totalReadingsToday ?? 0;
    final utilization = (onCount > 0) ? ((onCount / 16) * 100).toStringAsFixed(0) : '0';

    List<bool?> relayStates = [
      selectedDevice.relay1, selectedDevice.relay2, selectedDevice.relay3, selectedDevice.relay4,
      selectedDevice.relay5, selectedDevice.relay6, selectedDevice.relay7, selectedDevice.relay8,
      selectedDevice.relay9, selectedDevice.relay10, selectedDevice.relay11, selectedDevice.relay12,
      selectedDevice.relay13, selectedDevice.relay14, selectedDevice.relay15, selectedDevice.relay16,
    ];
    List<double?> relayPcts = [
      selectedDevice.relay1OnPct, selectedDevice.relay2OnPct, selectedDevice.relay3OnPct, selectedDevice.relay4OnPct,
      selectedDevice.relay5OnPct, selectedDevice.relay6OnPct, selectedDevice.relay7OnPct, selectedDevice.relay8OnPct,
      selectedDevice.relay9OnPct, selectedDevice.relay10OnPct, selectedDevice.relay11OnPct, selectedDevice.relay12OnPct,
      selectedDevice.relay13OnPct, selectedDevice.relay14OnPct, selectedDevice.relay15OnPct, selectedDevice.relay16OnPct,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Detailed Metrics - Relay Controller",
            style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.w600)),
        SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Tone.bg(Colors.grey).withOpacity(0.1), spreadRadius: 1, blurRadius: 5)
            ],
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary row
              MobileFormRow(
                children: [
                  Expanded(
                    child: _buildDevice3MetricCard("Relays ON", onCount.toDouble(), "", FontAwesomeIcons.toggleOn, Tone.auto(Colors.green)),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildDevice3MetricCard("Relays OFF", offCount.toDouble(), "", FontAwesomeIcons.toggleOff, Tone.auto(Colors.grey)),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildDevice3MetricCard("Utilization", double.tryParse(utilization), "%", FontAwesomeIcons.chartPie, Constants.ctaColorLight),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildDevice3MetricCard("Readings", totalReadings.toDouble(), "", FontAwesomeIcons.database, Tone.auto(Colors.purple)),
                  ),
                ],
              ),
              SizedBox(height: 24),
              Text("Relay Status & Duty Cycle", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              _readingGrid(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisCount: isMobile ? 4 : 8,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: isMobile ? 0.75 : 0.8,
                children: List.generate(16, (i) {
                  return _buildRelayCard(i + 1, relayStates[i], relayPcts[i]);
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRelayCard(int relayNum, bool? isOn, double? dutyPct) {
    final isMobile = _isMobile(context);
    final color = isOn == true ? Tone.auto(Colors.green) : Tone.auto(Colors.grey.shade400);
    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: "Relay $relayNum",
        value: isOn == true ? 'ON' : 'OFF',
        icon: Icons.toggle_on_outlined, color: color,
        details: [if (dutyPct != null) "Duty cycle: ${dutyPct.toStringAsFixed(0)}%"]);
    }
    return Container(
      padding: EdgeInsets.all(isMobile ? 6 : 8),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isOn == true ? Tone.bg(Colors.green).withOpacity(0.3) : Tone.bg(const Color(0xFFF1F5F9)),
          width: isOn == true ? 2 : 1,
        ),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isOn == true ? Icons.circle : Icons.circle_outlined,
            color: color,
            size: isMobile ? 14 : 18,
          ),
          SizedBox(height: 2),
          Text("R$relayNum",
              style: GoogleFonts.inter(fontSize: isMobile ? 10 : 11, fontWeight: FontWeight.w600, color: Tone.fg(Colors.grey.shade800))),
          SizedBox(height: 2),
          Text(isOn == true ? 'ON' : 'OFF',
              style: GoogleFonts.inter(fontSize: isMobile ? 8 : 9, fontWeight: FontWeight.w500, color: color)),
          if (dutyPct != null) ...[
            SizedBox(height: 4),
            SizedBox(
              height: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: dutyPct / 100,
                  backgroundColor: Tone.bg(Colors.grey.shade200),
                  valueColor: AlwaysStoppedAnimation<Color>(Constants.ctaColorLight),
                ),
              ),
            ),
            SizedBox(height: 2),
            Text("${dutyPct.toStringAsFixed(0)}%",
                style: GoogleFonts.inter(fontSize: isMobile ? 8 : 9, color: Tone.fg(Colors.grey.shade600))),
          ],
        ],
      ),
    );
  }

  // Device 6 Metrics View (Pressure Monitor)
  Widget _buildPressureCard(int sensorNum, double? current,
      {double? minValue, double? maxValue, String? minTime, String? maxTime}) {
    final isMobile = _isMobile(context);
    final hasReading = current != null;
    final color = hasReading ? Tone.auto(Colors.blue) : Tone.auto(Colors.grey.shade400);

    String formatDateTime(String? isoTime) {
      if (isoTime == null) return '--';
      try {
        final dt = DateTime.parse(isoTime);
        return '${dt.day}/${dt.month} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        return '--';
      }
    }

    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: "Pressure $sensorNum",
        value: "${current?.toStringAsFixed(2) ?? '--'} psi", icon: Icons.speed, color: color,
        details: [
          "Min: ${minValue?.toStringAsFixed(2) ?? '--'} psi${minTime != null ? ' · ${formatDateTime(minTime)}' : ''}",
          "Max: ${maxValue?.toStringAsFixed(2) ?? '--'} psi${maxTime != null ? ' · ${formatDateTime(maxTime)}' : ''}",
        ]);
    }
    return Container(
      padding: EdgeInsets.all(isMobile ? 6 : 8),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(FontAwesomeIcons.tachometerAlt, color: color, size: isMobile ? 16 : 20),
          SizedBox(height: 4),
          Text("Pressure $sensorNum",
              style: GoogleFonts.inter(fontSize: isMobile ? 10 : 11, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade700))),
          SizedBox(height: 2),
          Text("${current?.toStringAsFixed(2) ?? '--'} psi",
              style: GoogleFonts.inter(fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.bold, color: color)),
          SizedBox(height: 6),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.grey.shade100),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.arrow_downward, size: isMobile ? 10 : 12, color: Tone.fg(Colors.blue.shade700)),
                    SizedBox(width: 3),
                    Text("Min: ",
                        style: GoogleFonts.inter(fontSize: isMobile ? 8 : 9, color: Tone.fg(Colors.grey.shade600))),
                    Text("${minValue?.toStringAsFixed(2) ?? '--'} psi",
                        style: GoogleFonts.inter(fontSize: isMobile ? 9 : 10, fontWeight: FontWeight.w600, color: Tone.fg(Colors.blue.shade700))),
                  ],
                ),
                if (minTime != null)
                  Text(formatDateTime(minTime),
                      style: GoogleFonts.inter(fontSize: isMobile ? 7 : 8, color: Tone.fg(Colors.grey.shade500))),
                SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.arrow_upward, size: isMobile ? 10 : 12, color: Tone.fg(Colors.red.shade600)),
                    SizedBox(width: 3),
                    Text("Max: ",
                        style: GoogleFonts.inter(fontSize: isMobile ? 8 : 9, color: Tone.fg(Colors.grey.shade600))),
                    Text("${maxValue?.toStringAsFixed(2) ?? '--'} psi",
                        style: GoogleFonts.inter(fontSize: isMobile ? 9 : 10, fontWeight: FontWeight.w600, color: Tone.fg(Colors.red.shade600))),
                  ],
                ),
                if (maxTime != null)
                  Text(formatDateTime(maxTime),
                      style: GoogleFonts.inter(fontSize: isMobile ? 7 : 8, color: Tone.fg(Colors.grey.shade500))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDevice6MetricsView(bool isMobile) {
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      return Center(child: Text('No device data available'));
    }

    List<double?> prsValues = [selectedDevice.prs1, selectedDevice.prs2, selectedDevice.prs3, selectedDevice.prs4, selectedDevice.prs5, selectedDevice.prs6, selectedDevice.prs7, selectedDevice.prs8];
    List<double?> prsMins = [selectedDevice.prs1Min, selectedDevice.prs2Min, selectedDevice.prs3Min, selectedDevice.prs4Min, selectedDevice.prs5Min, selectedDevice.prs6Min, selectedDevice.prs7Min, selectedDevice.prs8Min];
    List<double?> prsMaxs = [selectedDevice.prs1Max, selectedDevice.prs2Max, selectedDevice.prs3Max, selectedDevice.prs4Max, selectedDevice.prs5Max, selectedDevice.prs6Max, selectedDevice.prs7Max, selectedDevice.prs8Max];
    List<String?> prsMinTimes = [selectedDevice.prs1MinTime, selectedDevice.prs2MinTime, selectedDevice.prs3MinTime, selectedDevice.prs4MinTime, selectedDevice.prs5MinTime, selectedDevice.prs6MinTime, selectedDevice.prs7MinTime, selectedDevice.prs8MinTime];
    List<String?> prsMaxTimes = [selectedDevice.prs1MaxTime, selectedDevice.prs2MaxTime, selectedDevice.prs3MaxTime, selectedDevice.prs4MaxTime, selectedDevice.prs5MaxTime, selectedDevice.prs6MaxTime, selectedDevice.prs7MaxTime, selectedDevice.prs8MaxTime];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Detailed Metrics - Pressure Monitor",
            style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.w600)),
        SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Tone.bg(Colors.grey).withOpacity(0.1), spreadRadius: 1, blurRadius: 5)
            ],
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Pressure Sensor Analysis", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              _readingGrid(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisCount: isMobile ? 2 : 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: isMobile ? 0.62 : 0.7,
                children: List.generate(8, (i) {
                  return _buildPressureCard(
                    i + 1,
                    prsValues[i],
                    minValue: prsMins[i],
                    maxValue: prsMaxs[i],
                    minTime: prsMinTimes[i],
                    maxTime: prsMaxTimes[i],
                  );
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Device 7 Metrics View (Bottle Vetting System)
  Widget _buildDevice7MetricsView(bool isMobile) {
    final selectedDevice = latestDeviceDataList
        .where((device) => device.deviceId == selectedDeviceId)
        .firstOrNull;

    if (selectedDevice == null) {
      return Center(child: Text('No device data available'));
    }

    final equipment = availableDevices.where((d) => d.deviceId == selectedDeviceId).firstOrNull;
    final trayWeights = [selectedDevice.tray1wt, selectedDevice.tray2wt, selectedDevice.tray3wt, selectedDevice.tray4wt];
    final trayLabels = ['Tray 1', 'Tray 2', 'Tray 3', 'Tray 4'];
    final totalWeight = trayWeights.whereType<double>().fold(0.0, (a, b) => a + b);
    final verificationRate = selectedDevice.verificationRate ?? 0.0;
    final scanVerified = selectedDevice.scanVerified ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (equipment != null)
          OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => BottleScanHistoryPage(deviceId: equipment.id, deviceName: equipment.name))),
            icon: const Icon(Icons.history), label: const Text('Bottle scan history')),

        Text("Detailed Metrics - Bottle Vetting System",
            style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.w600, color: Tone.fg(const Color(0xFF1E293B)))),
        SizedBox(height: 16),
        // Scan status & verification rate
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Tone.bg(Colors.grey).withOpacity(0.1), spreadRadius: 1, blurRadius: 5)],
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Scan & Authentication Summary",
                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              isMobile
                  ? Column(children: [
                      _buildDevice7MetricTile("Last Scan Code", selectedDevice.codeScan ?? '--', FontAwesomeIcons.qrcode, Tone.auto(Colors.indigo)),
                      SizedBox(height: 8),
                      _buildDevice7MetricTile("Status", scanVerified ? "Verified ✓" : "Unverified ✗", FontAwesomeIcons.shieldHalved, scanVerified ? Tone.auto(Colors.green) : Tone.auto(Colors.red)),
                      SizedBox(height: 8),
                      _buildDevice7MetricTile("Verification Rate", "${verificationRate.toStringAsFixed(1)}%", FontAwesomeIcons.percent, Tone.auto(Colors.blue)),
                      SizedBox(height: 8),
                      _buildDevice7MetricTile("Fridge Temp", "${selectedDevice.bottleTemp?.toStringAsFixed(1) ?? '--'} °C", FontAwesomeIcons.thermometerHalf, Tone.auto(Colors.cyan)),
                    ])
                  : Row(children: [
                      Expanded(child: _buildDevice7MetricTile("Last Scan Code", selectedDevice.codeScan ?? '--', FontAwesomeIcons.qrcode, Tone.auto(Colors.indigo))),
                      SizedBox(width: 8),
                      Expanded(child: _buildDevice7MetricTile("Status", scanVerified ? "Verified ✓" : "Unverified ✗", FontAwesomeIcons.shieldHalved, scanVerified ? Tone.auto(Colors.green) : Tone.auto(Colors.red))),
                      SizedBox(width: 8),
                      Expanded(child: _buildDevice7MetricTile("Verification Rate", "${verificationRate.toStringAsFixed(1)}%", FontAwesomeIcons.percent, Tone.auto(Colors.blue))),
                      SizedBox(width: 8),
                      Expanded(child: _buildDevice7MetricTile("Fridge Temp", "${selectedDevice.bottleTemp?.toStringAsFixed(1) ?? '--'} °C", FontAwesomeIcons.thermometerHalf, Tone.auto(Colors.cyan))),
                    ]),
            ],
          ),
        ),
        SizedBox(height: 16),
        // Tray weights grid
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Tone.bg(Colors.grey).withOpacity(0.1), spreadRadius: 1, blurRadius: 5)],
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MobileFormRow(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text("Tray Weight Analysis",
                    style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
                Text("Total: ${totalWeight.toStringAsFixed(1)} kg",
                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: Tone.fg(Colors.indigo))),
              ]),
              SizedBox(height: 12),
              _readingGrid(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                crossAxisCount: isMobile ? 2 : 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: isMobile ? 1.2 : 1.5,
                children: List.generate(4, (i) {
                  final weight = trayWeights[i];
                  if (isPhoneLayout(context)) {
                    return _phoneReadingCard(title: trayLabels[i],
                      value: weight != null ? "${weight.toStringAsFixed(2)} kg" : '--',
                      icon: Icons.scale_outlined, color: Tone.auto(Colors.indigo));
                  }
                  return Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Tone.bg(Colors.indigo).withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Tone.bg(Colors.indigo).withOpacity(0.2)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(FontAwesomeIcons.weightHanging, color: Tone.fg(Colors.indigo), size: 24),
                        SizedBox(height: 8),
                        Text(trayLabels[i],
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade600))),
                        SizedBox(height: 4),
                        Text(weight != null ? "${weight.toStringAsFixed(2)} kg" : '--',
                            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Tone.fg(Colors.indigo))),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        SizedBox(height: 16),
        // Today's scan counts
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Tone.bg(Colors.grey).withOpacity(0.1), spreadRadius: 1, blurRadius: 5)],
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Today's Scan Activity",
                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 12),
              isMobile
                  ? Column(children: [
                      _buildDevice7MetricTile("Total Scans", "${selectedDevice.totalScansToday ?? 0}", FontAwesomeIcons.barcode, Tone.auto(Colors.blueGrey)),
                      SizedBox(height: 8),
                      _buildDevice7MetricTile("Verified", "${selectedDevice.verifiedScansToday ?? 0}", FontAwesomeIcons.circleCheck, Tone.auto(Colors.green)),
                      SizedBox(height: 8),
                      _buildDevice7MetricTile("Failed", "${selectedDevice.failedScansToday ?? 0}", FontAwesomeIcons.circleXmark, Tone.auto(Colors.red)),
                      SizedBox(height: 8),
                      _buildDevice7MetricTile("Avg Weight", "${selectedDevice.avgTotalWeightToday?.toStringAsFixed(1) ?? '--'} kg", FontAwesomeIcons.scaleBalanced, Tone.auto(Colors.orange)),
                    ])
                  : Row(children: [
                      Expanded(child: _buildDevice7MetricTile("Total Scans", "${selectedDevice.totalScansToday ?? 0}", FontAwesomeIcons.barcode, Tone.auto(Colors.blueGrey))),
                      SizedBox(width: 8),
                      Expanded(child: _buildDevice7MetricTile("Verified", "${selectedDevice.verifiedScansToday ?? 0}", FontAwesomeIcons.circleCheck, Tone.auto(Colors.green))),
                      SizedBox(width: 8),
                      Expanded(child: _buildDevice7MetricTile("Failed", "${selectedDevice.failedScansToday ?? 0}", FontAwesomeIcons.circleXmark, Tone.auto(Colors.red))),
                      SizedBox(width: 8),
                      Expanded(child: _buildDevice7MetricTile("Avg Weight", "${selectedDevice.avgTotalWeightToday?.toStringAsFixed(1) ?? '--'} kg", FontAwesomeIcons.scaleBalanced, Tone.auto(Colors.orange))),
                    ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDevice7MetricTile(String title, String value, IconData icon, Color color) {
    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: title, value: value, icon: icon, color: color);
    }
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey.shade600))),
                Text(value, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper widget for Device 3 status card
  Widget _buildDevice3StatusCard(String title, String value, Color color, IconData icon) {
    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: title, value: value, icon: icon, color: color);
    }
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 32),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.inter(
                        fontSize: 12, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade700))),
                Text(value,
                    style: GoogleFonts.inter(
                        fontSize: 18, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper widget for Device 3 harvest card with last harvest time and count
  Widget _buildDevice3HarvestCard(bool isActive, String? lastHarvestTime, int? harvestCount) {
    final color = isActive ? Tone.auto(Colors.orange) : Constants.ctaColorLight;

    // Format the last harvest time
    String lastHarvestDisplay = '--';
    if (lastHarvestTime != null) {
      try {
        final dt = DateTime.parse(lastHarvestTime);
        final now = DateTime.now();
        final diff = now.difference(dt);

        if (diff.inMinutes < 1) {
          lastHarvestDisplay = 'Just now';
        } else if (diff.inMinutes < 60) {
          lastHarvestDisplay = '${diff.inMinutes}m ago';
        } else if (diff.inHours < 24) {
          lastHarvestDisplay = '${diff.inHours}h ${diff.inMinutes % 60}m ago';
        } else {
          lastHarvestDisplay = '${diff.inDays}d ago';
        }
      } catch (e) {
        lastHarvestDisplay = '--';
      }
    }

    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: 'Harvest Status', value: isActive ? 'Active' : 'Idle',
        icon: Iconsax.activity, color: isActive ? Tone.auto(Colors.orange) : Tone.auto(Colors.grey),
        details: ['Last: $lastHarvestDisplay', 'Harvests today: ${harvestCount ?? 0}']);
    }
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? Tone.bg(Colors.orange).withOpacity(0.3) : Tone.bg(const Color(0xFFF1F5F9)),
          width: isActive ? 2 : 1,
        ),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Icon(Iconsax.activity, color: color, size: 32),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Harvest Status",
                    style: GoogleFonts.inter(
                        fontSize: 12, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade700))),
                Text(isActive ? "Active" : "Idle",
                    style: GoogleFonts.inter(
                        fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 12, color: Tone.fg(Colors.grey[500])),
                    SizedBox(width: 4),
                    Text("Last: $lastHarvestDisplay",
                        style: GoogleFonts.inter(
                            fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                  ],
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.repeat, size: 12, color: Tone.fg(Colors.grey[500])),
                    SizedBox(width: 4),
                    Text("Harvests today: ${harvestCount ?? 0}",
                        style: GoogleFonts.inter(
                            fontSize: 10, color: Tone.fg(Colors.grey[600]), fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Harvest times card showing individual harvest timestamps in the last 24h
  Widget _buildHarvestTimesCard(LatestDeviceData device) {
    final harvestTimes = device.harvestTimes ?? [];
    final harvestCount = device.harvestCount ?? 0;

    String formatHarvestTime(String isoTime) {
      try {
        final dt = DateTime.parse(isoTime).toLocal();
        return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        return '--';
      }
    }

    String formatHarvestDate(String isoTime) {
      try {
        final dt = DateTime.parse(isoTime).toLocal();
        return '${dt.day}/${dt.month}/${dt.year}';
      } catch (e) {
        return '';
      }
    }

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Iconsax.activity, color: Tone.fg(Colors.orange), size: 20),
              SizedBox(width: 8),
              Text("Harvest Times (24h)",
                  style: GoogleFonts.inter(
                      fontSize: 14, fontWeight: FontWeight.w600, color: Tone.fg(Colors.orange.shade800))),
              Spacer(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.orange).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text("$harvestCount harvests",
                    style: GoogleFonts.inter(
                        fontSize: 11, fontWeight: FontWeight.w600, color: Tone.fg(Colors.orange.shade700))),
              ),
            ],
          ),
          SizedBox(height: 12),
          if (harvestTimes.isEmpty)
            Text("No harvests today",
                style: GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.grey.shade600)))
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: harvestTimes.map((time) {
                return Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.orange).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Tone.bg(Colors.orange).withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.access_time, size: 12, color: Tone.fg(Colors.orange.shade700)),
                      SizedBox(width: 4),
                      Text(formatHarvestTime(time),
                          style: GoogleFonts.inter(
                              fontSize: 12, fontWeight: FontWeight.w600, color: Tone.fg(Colors.orange.shade800))),
                      SizedBox(width: 4),
                      Text(formatHarvestDate(time),
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey.shade600))),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  // Financial metrics card showing cost estimates
  Widget _buildFinancialMetricsCard(LatestDeviceData device) {
    final dailyCost = device.dailyCostEstimate;
    final rate = device.electricityRate ?? 2.50;
    final energyKwh = device.energyConsumed24h;
    final energyCost24h = device.energyCost24h;
    final powerKw = device.powerKw;

    // Calculate projections
    final monthlyCost = dailyCost != null ? dailyCost * 30 : null;
    final annualCost = dailyCost != null ? dailyCost * 365 : null;

    // Calculate cost per harvest
    final harvestCount = device.harvestCount ?? 0;
    final costPerHarvest = (dailyCost != null && harvestCount > 0)
        ? dailyCost / harvestCount
        : null;

    if (isPhoneLayout(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Cost Estimates · R${rate.toStringAsFixed(2)}/kWh', style: gasBody(context)),
        const SizedBox(height: 10),
        _phoneReadingCard(title: 'Daily', value: dailyCost != null ? 'R${dailyCost.toStringAsFixed(2)}' : '--',
          icon: Icons.payments_outlined, color: Tone.auto(Colors.green)),
        const SizedBox(height: 10),
        _phoneReadingCard(title: 'Monthly', value: monthlyCost != null ? 'R${monthlyCost.toStringAsFixed(2)}' : '--',
          icon: Icons.payments_outlined, color: Tone.auto(Colors.green.shade600)),
        const SizedBox(height: 10),
        _phoneReadingCard(title: 'Annual', value: annualCost != null ? 'R${annualCost.toStringAsFixed(2)}' : '--',
          icon: Icons.payments_outlined, color: Tone.auto(Colors.green.shade800)),
        if (costPerHarvest != null) ...[
          const SizedBox(height: 10),
          Text('R${costPerHarvest.toStringAsFixed(2)}/harvest', style: gasBody(context)),
        ],
        if (energyKwh != null) ...[
          const SizedBox(height: 10),
          Text('${energyKwh.toStringAsFixed(1)} kWh (24h)', style: gasBody(context)),
          if (energyCost24h != null) Text('R${energyCost24h.toStringAsFixed(2)} spent', style: gasBody(context)),
        ],
      ]);
    }
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [BoxShadow(color: Tone.bg(Colors.black).withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(FontAwesomeIcons.moneyBill, color: Tone.fg(Colors.green.shade700), size: 18),
              SizedBox(width: 8),
              Text("Cost Estimates",
                  style: GoogleFonts.inter(
                      fontSize: 14, fontWeight: FontWeight.w600, color: Tone.fg(Colors.green.shade800))),
              Spacer(),
              Text("R${rate.toStringAsFixed(2)}/kWh",
                  style: GoogleFonts.inter(
                      fontSize: 11, color: Tone.fg(Colors.grey.shade600))),
            ],
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildCostItem("Daily", dailyCost, Tone.auto(Colors.green))),
              SizedBox(width: 12),
              Expanded(child: _buildCostItem("Monthly", monthlyCost, Tone.auto(Colors.green.shade600))),
              SizedBox(width: 12),
              Expanded(child: _buildCostItem("Annual", annualCost, Tone.auto(Colors.green.shade800))),
            ],
          ),
          if (costPerHarvest != null || energyKwh != null) ...[
            SizedBox(height: 12),
            Divider(color: Tone.bg(Colors.green).withOpacity(0.2)),
            SizedBox(height: 8),
            Row(
              children: [
                if (costPerHarvest != null)
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Iconsax.activity, size: 14, color: Tone.fg(Colors.orange)),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text("R${costPerHarvest.toStringAsFixed(2)}/harvest",
                              style: GoogleFonts.inter(
                                  fontSize: 12, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade700))),
                        ),
                      ],
                    ),
                  ),
                if (energyKwh != null)
                  Expanded(
                    child: Row(
                      children: [
                        Icon(FontAwesomeIcons.chartBar, size: 14, color: Tone.fg(Colors.teal)),
                        SizedBox(width: 6),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("${energyKwh.toStringAsFixed(1)} kWh (24h)",
                                  style: GoogleFonts.inter(
                                      fontSize: 12, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade700))),
                              if (energyCost24h != null)
                                Text("R${energyCost24h.toStringAsFixed(2)} spent",
                                    style: GoogleFonts.inter(
                                        fontSize: 11, fontWeight: FontWeight.w600, color: Tone.fg(Colors.green.shade700))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Helper for individual cost display items
  Widget _buildCostItem(String label, double? cost, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 11, fontWeight: FontWeight.w500, color: Tone.fg(Colors.grey.shade600))),
        SizedBox(height: 4),
        Text(cost != null ? "R${cost.toStringAsFixed(2)}" : "--",
            style: GoogleFonts.inter(
                fontSize: 16, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  // Helper to get water level color
  Color _getWaterLevelColor(double? level) {
    if (level == null) return Tone.auto(Colors.grey);
    if (level < 20) return Tone.auto(Colors.red);
    if (level > 90) return Tone.auto(Colors.orange);
    return Constants.ctaColorLight;
  }

  Future<void> fetchLatestDeviceData({int? generation}) async {
    final requestGeneration = generation ?? _loadGeneration;
    final businessId = _businessId;
    final response = await _offline.get(
      Uri.parse('${Constants.articBaseUrl2}latest-device-data/$businessId/'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(const Duration(seconds: 20));
    if (!_acceptLoad(requestGeneration, businessId)) return;
    if (response.statusCode != 200) throw Exception('Readings request failed');
    final data = jsonDecode(response.body) as List;
    final readings = data.map((item) => LatestDeviceData.fromJson(item)).toList();
    latestDeviceDataList = readings.where((reading) =>
      availableDevices.any((device) => device.deviceId == reading.deviceId)).toList();
  }

  void _updateDailySummaryFromLatestData() {
    if (latestDeviceDataList.isNotEmpty) {
      // --- FIX STARTS HERE ---
      late final LatestDeviceData deviceToDisplay;

      // Find the selected device.
      final matchingDevices = latestDeviceDataList
          .where((device) => device.deviceId == selectedDeviceId)
          .toList();

      if (matchingDevices.isNotEmpty) {
        // If found, use it.
        deviceToDisplay = matchingDevices.first;
      } else {
        dailySummaryList = [];
        dailySummaryList2 = [];
        return;
      }
      // --- FIX ENDS HERE ---

      // The rest of the function now uses the safe 'deviceToDisplay' variable
      print(
          "Selected device: ${deviceToDisplay.deviceId} type: ${deviceToDisplay.resolvedDeviceType}");

      // Build device-type specific summary lists
      final deviceType = deviceToDisplay.resolvedDeviceType;

      if (deviceType == 'device2') {
        // Device 2: Multi-zone temperature monitoring
        dailySummaryList = [
          DailySummaryRecords(
            deviceToDisplay.temp1?.toInt() ?? 0,
            0,
            "${_getLabel(deviceToDisplay, "zone_1", "Zone 1")} Temperature",
            FontAwesomeIcons.thermometerHalf,
            const Color(0XFFF4F4F4),
          ),
          DailySummaryRecords(
            deviceToDisplay.temp2?.toInt() ?? 0,
            0,
            "${_getLabel(deviceToDisplay, "zone_2", "Zone 2")} Temperature",
            FontAwesomeIcons.thermometerHalf,
            const Color(0Xcc3C514933),
          ),
          DailySummaryRecords(
            deviceToDisplay.temp3?.toInt() ?? 0,
            0,
            "${_getLabel(deviceToDisplay, "zone_3", "Zone 3")} Temperature",
            FontAwesomeIcons.thermometerHalf,
            const Color(0XccF4F4F4),
          ),
          DailySummaryRecords(
            deviceToDisplay.temp4?.toInt() ?? 0,
            0,
            "${_getLabel(deviceToDisplay, "zone_4", "Zone 4")} Temperature",
            FontAwesomeIcons.thermometerHalf,
            const Color(0Xcc3C514914),
          ),
          DailySummaryRecords(
            deviceToDisplay.device2AvgTemp?.toInt() ?? 0,
            0,
            "Average Temperature",
            FontAwesomeIcons.chartLine,
            const Color(0Xcc3C514980),
          ),
        ];

        dailySummaryList2 = [
          DailySummaryRecords2(
            "${_getLabel(deviceToDisplay, "zone_5", "Zone 5")} Active",
            FontAwesomeIcons.thermometerHalf,
            const Color(0XFFF4F4F4),
            deviceToDisplay.temp5 != null,
          ),
          DailySummaryRecords2(
            "${_getLabel(deviceToDisplay, "zone_6", "Zone 6")} Active",
            FontAwesomeIcons.thermometerHalf,
            const Color(0XFFF4F4F4),
            deviceToDisplay.temp6 != null,
          ),
          DailySummaryRecords2(
            "${_getLabel(deviceToDisplay, "zone_7", "Zone 7")} Active",
            FontAwesomeIcons.thermometerHalf,
            const Color(0XFFF4F4F4),
            deviceToDisplay.temp7 != null,
          ),
        ];
      } else if (deviceType == 'device3') {
        // Device 3: Ice machine monitoring
        dailySummaryList = [
          DailySummaryRecords(
            deviceToDisplay.iceTemp?.toInt() ?? 0,
            0,
            "Ice Temperature",
            FontAwesomeIcons.icicles,
            const Color(0XFFF4F4F4),
          ),
          DailySummaryRecords(
            deviceToDisplay.hsTemp?.toInt() ?? 0,
            0,
            "High Side Temperature",
            FontAwesomeIcons.temperatureHigh,
            const Color(0Xcc3C514933),
          ),
          DailySummaryRecords(
            deviceToDisplay.lsTemp?.toInt() ?? 0,
            0,
            "Low Side Temperature",
            FontAwesomeIcons.temperatureLow,
            const Color(0XccF4F4F4),
          ),
          DailySummaryRecords(
            deviceToDisplay.airTemp?.toInt() ?? 0,
            0,
            "Air Temperature",
            FontAwesomeIcons.wind,
            const Color(0Xcc3C514914),
          ),
          DailySummaryRecords(
            deviceToDisplay.wtrlvl?.toInt() ?? 0,
            0,
            "Water Level %",
            FontAwesomeIcons.water,
            const Color(0Xcc3C514980),
          ),
        ];

        dailySummaryList2 = [
          DailySummaryRecords2(
            "Harvest Switch",
            FontAwesomeIcons.cogs,
            const Color(0XFFF4F4F4),
            deviceToDisplay.harvsw ?? false,
          ),
          DailySummaryRecords2(
            "Water Available",
            FontAwesomeIcons.water,
            const Color(0XFFF4F4F4),
            (deviceToDisplay.wtrlvl ?? 0) > 20,
          ),
          DailySummaryRecords2(
            "Ice Ready",
            FontAwesomeIcons.icicles,
            const Color(0XFFF4F4F4),
            (deviceToDisplay.iceTemp ?? 0) < -5,
          ),
        ];
      } else if (deviceType == 'device4') {
        // Device 4: Multi-compressor amp monitoring - all 8 compressors
        dailySummaryList = [
          ...List.generate(8, (i) {
            final ph1 = _getCompPhase(deviceToDisplay, i + 1, 1);
            final ph2 = _getCompPhase(deviceToDisplay, i + 1, 2);
            final ph3 = _getCompPhase(deviceToDisplay, i + 1, 3);
            final avg = _compressorAvg(ph1, ph2, ph3);
            final isOn = avg != null && avg > 0.5;
            return DailySummaryRecords(avg?.toInt() ?? 0, 0, "${_getLabel(deviceToDisplay, "comp_${i + 1}", "Comp ${i + 1}")} ${isOn ? 'ON' : 'OFF'} (A)", FontAwesomeIcons.bolt, const Color(0XFFF4F4F4));
          }),
          DailySummaryRecords(deviceToDisplay.totalPowerKw?.toInt() ?? 0, 0, "Total Power (kW)", FontAwesomeIcons.plug, const Color(0XFFF4F4F4)),
        ];
        dailySummaryList2 = [];
      } else if (deviceType == 'device5') {
        // Device 5: Relay controller
        final onCount = deviceToDisplay.relaysOnCount ?? 0;
        final offCount = deviceToDisplay.relaysOffCount ?? 0;
        final dutyCycles5 = [
          deviceToDisplay.relay1OnPct, deviceToDisplay.relay2OnPct, deviceToDisplay.relay3OnPct, deviceToDisplay.relay4OnPct,
          deviceToDisplay.relay5OnPct, deviceToDisplay.relay6OnPct, deviceToDisplay.relay7OnPct, deviceToDisplay.relay8OnPct,
          deviceToDisplay.relay9OnPct, deviceToDisplay.relay10OnPct, deviceToDisplay.relay11OnPct, deviceToDisplay.relay12OnPct,
          deviceToDisplay.relay13OnPct, deviceToDisplay.relay14OnPct, deviceToDisplay.relay15OnPct, deviceToDisplay.relay16OnPct,
        ].whereType<double>().toList();
        final avgDuty5 = dutyCycles5.isNotEmpty ? dutyCycles5.reduce((a, b) => a + b) / dutyCycles5.length : 0.0;
        dailySummaryList = [
          DailySummaryRecords(onCount, 0, "Relays ON", FontAwesomeIcons.toggleOn, const Color(0XFFF4F4F4)),
          DailySummaryRecords(offCount, 0, "Relays OFF", FontAwesomeIcons.toggleOff, const Color(0Xcc3C514933)),
          DailySummaryRecords(16, 0, "Total Relays", FontAwesomeIcons.microchip, const Color(0XccF4F4F4)),
          DailySummaryRecords(avgDuty5.toInt(), 0, "Avg Duty Cycle (%)", FontAwesomeIcons.percentage, const Color(0Xcc3C514914)),
        ];
        dailySummaryList2 = [];
      } else if (deviceType == 'device6') {
        // Device 6: Pressure monitoring - all 8 sensors
        final List<double?> prsVals = [deviceToDisplay.prs1, deviceToDisplay.prs2, deviceToDisplay.prs3, deviceToDisplay.prs4, deviceToDisplay.prs5, deviceToDisplay.prs6, deviceToDisplay.prs7, deviceToDisplay.prs8];
        final List<Color> colors = [const Color(0XFFF4F4F4), const Color(0Xcc3C514933), const Color(0XccF4F4F4), const Color(0Xcc3C514914), const Color(0XFFF4F4F4), const Color(0Xcc3C514933), const Color(0XccF4F4F4), const Color(0Xcc3C514914)];
        final validPrs = prsVals.whereType<double>().toList();
        final avgPrs6 = validPrs.isNotEmpty ? validPrs.reduce((a, b) => a + b) / validPrs.length : 0.0;
        dailySummaryList = [
          ...List.generate(8, (i) {
            return DailySummaryRecords(prsVals[i]?.toInt() ?? 0, 0, "Pressure ${i + 1} (psi)", FontAwesomeIcons.tachometerAlt, colors[i]);
          }),
          DailySummaryRecords(avgPrs6.toInt(), 0, "Avg Pressure (psi)", FontAwesomeIcons.chartLine, const Color(0Xcc3C514914)),
        ];
        dailySummaryList2 = [];
      } else if (deviceType == 'device7') {
        // Device 7: Bottle Vetting System
        dailySummaryList = [
          DailySummaryRecords(
            deviceToDisplay.totalScansToday ?? 0,
            0,
            "Total Scans Today",
            FontAwesomeIcons.barcode,
            const Color(0XFFF4F4F4),
          ),
          DailySummaryRecords(
            deviceToDisplay.verifiedScansToday ?? 0,
            0,
            "Verified Scans",
            FontAwesomeIcons.circleCheck,
            const Color(0Xcc3C514933),
          ),
          DailySummaryRecords(
            deviceToDisplay.failedScansToday ?? 0,
            0,
            "Failed Scans",
            FontAwesomeIcons.circleXmark,
            const Color(0XccF4F4F4),
          ),
          DailySummaryRecords(
            deviceToDisplay.verificationRate?.toInt() ?? 0,
            0,
            "Auth Rate (%)",
            FontAwesomeIcons.percent,
            const Color(0Xcc3C514914),
          ),
          DailySummaryRecords(
            deviceToDisplay.avgTotalWeightToday?.toInt() ?? 0,
            0,
            "Avg Total Weight (kg)",
            FontAwesomeIcons.weightHanging,
            const Color(0Xcc3C514980),
          ),
        ];
        dailySummaryList2 = [];
      } else {
        // Device 1: Refrigeration unit (default)
        dailySummaryList = [
          DailySummaryRecords(
            deviceToDisplay.temperatureAir?.toInt() ?? 0,
            0,
            "Freezer Room Temperature",
            FontAwesomeIcons.snowflake,
            const Color(0XFFF4F4F4),
          ),
          DailySummaryRecords(
            deviceToDisplay.compressorLow?.toInt() ?? 0,
            0,
            "Pressure [Low Side]",
            FontAwesomeIcons.gauge,
            const Color(0Xcc3C514933),
          ),
          DailySummaryRecords(
            deviceToDisplay.compressorHigh?.toInt() ?? 0,
            0,
            "Pressure [High Side]",
            FontAwesomeIcons.gaugeHigh,
            const Color(0XccF4F4F4),
          ),
          DailySummaryRecords(
            deviceToDisplay.temperatureCoil?.toInt() ?? 0,
            0,
            "Heater Coil Temperature",
            FontAwesomeIcons.fire,
            const Color(0Xcc3C514914),
          ),
          DailySummaryRecords(
            deviceToDisplay.temperatureDrain?.toInt() ?? 0,
            0,
            "Heater Drain Temperature",
            FontAwesomeIcons.tint,
            const Color(0Xcc3C514980),
          ),
        ];

        dailySummaryList2 = [
          DailySummaryRecords2(
            "Door Open",
            FontAwesomeIcons.doorOpen,
            const Color(0XFFF4F4F4),
            deviceToDisplay.door ?? false,
          ),
          DailySummaryRecords2(
            "Compressor On",
            FontAwesomeIcons.fan,
            const Color(0XFFF4F4F4),
            deviceToDisplay.comp ?? false,
          ),
          DailySummaryRecords2(
            "Ice Build-Up",
            FontAwesomeIcons.icicles,
            const Color(0XFFF4F4F4),
            deviceToDisplay.iceBuiltUp ?? false,
          ),
        ];
      }
    }
  }

  void _processDailyAggregates() {
    aveTemperatureList.clear();

    for (var aggregate in dailyAggregatesList) {
      if (aggregate.avgTempAir != null && aggregate.dayBucket != null) {
        aveTemperatureList.add(
          AverageTemperature(
            DateFormat('dd MMM').format(DateTime.parse(aggregate.dayBucket!)),
            aggregate.avgTempAir!.toInt(),
            aggregate.avgTempCoil?.toInt() ?? 0,
          ),
        );
      }
    }

    // Update the chart data
    Constants.hourlyData = hourlyAggregatesList
        .map((hourly) => DailyAggregate(
              dayBucket: hourly.hourBucket,
              avgTempAir: hourly.avgTempAir,
              avgTempCoil: 0,
              doorOpenCount: hourly.compressorOnCount,
              totalReadings: hourly.totalReadings,
            ))
        .toList();
    print("fghghg ${Constants.hourlyData.length}");

    // averageTamWidgetValue.value++;
  }

  void _updateNotificationList() {
    recentNotificationList = alertsList
        .map((alert) => NotificationModel(
              id: 0,
              message: alert.message ?? '',
              alertType: alert.alertType ?? '',
              timestamp: alert.timestamp ?? '',
              deviceId: alert.deviceId ?? '',
              alertCategory: '',
              isResolved: false,
              isSystemAlert: true,
              paramCode: '',
            ))
        .toList();
    setState(() {});
  }

  Future<void> fetchDashboardData({int? generation}) async {
    final requestGeneration = generation ?? _loadGeneration;
    final businessId = _businessId;
    try {
      // Fetch ALL dashboard data without device filter
      // Filtering by device is done client-side to ensure we always have data for all devices
      String url =
          '${Constants.articBaseUrl2}dashboard-data/?business_uid=$businessId';
      print("Fetching dashboard data from: $url (selectedDeviceId: $selectedDeviceId)");

      final response = await _offline.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 20));

      if (!_acceptLoad(requestGeneration, businessId)) return;
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        // Parse each section independently so one failure doesn't prevent others
        // This prevents a parsing error in e.g. hourly_aggregates from blocking daily_aggregates

        // Parse daily aggregates (critical for temperature ranges)
        {
          final dailyList = <DailyAggregate>[];
          for (final item in (data['daily_aggregates'] as List? ?? [])) {
            try {
              dailyList.add(DailyAggregate.fromJson(item as Map<String, dynamic>));
            } catch (e) {
              print('Error parsing daily aggregate item: $e');
            }
          }
          dailyAggregatesList = dailyList;
          print('Parsed daily aggregates: ${dailyAggregatesList.length}');
        }

        // Parse hourly aggregates
        {
          final hourlyList = <HourlyAggregate>[];
          for (final item in (data['hourly_aggregates'] as List? ?? [])) {
            try {
              hourlyList.add(HourlyAggregate.fromJson(item as Map<String, dynamic>));
            } catch (e) {
              print('Error parsing hourly aggregate item: $e');
            }
          }
          hourlyAggregatesList = hourlyList;
          print('Parsed hourly aggregates: ${hourlyAggregatesList.length}');
        }

        // Parse alerts
        {
          final alertList = <DeviceAlert>[];
          for (final item in (data['alerts'] as List? ?? [])) {
            try {
              alertList.add(DeviceAlert.fromJson(item as Map<String, dynamic>));
            } catch (e) {
              print('Error parsing alert item: $e');
            }
          }
          activeAlerts = alertList;
          print('Parsed alerts: ${activeAlerts.length}');
        }

        // Parse full dashboard data (for backwards compatibility)
        // Note: Don't overwrite latestDeviceDataList here - fetchLatestDeviceData() handles it
        try {
          dashboardData = DashboardData.fromJson(data);
        } catch (e) {
          print('Error parsing full DashboardData: $e');
        }

        print('Successfully fetched dashboard data');
        print('Daily aggregates: ${dailyAggregatesList.length}');
        print('Hourly aggregates: ${hourlyAggregatesList.length}');
        print('Active alerts: ${activeAlerts.length}');

        // Debug: Print daily aggregates data
        if (dailyAggregatesList.isNotEmpty) {
          final firstDaily = dailyAggregatesList.first;
          print('Daily Aggregate Debug:');
          print('  Device ID: ${firstDaily.deviceId}');
          print('  Day Bucket: ${firstDaily.dayBucket}');
          print(
              '  Air - min: ${firstDaily.minTempAir}, max: ${firstDaily.maxTempAir}, avg: ${firstDaily.avgTempAir}');
          print(
              '  Coil - min: ${firstDaily.minTempCoil}, max: ${firstDaily.maxTempCoil}, avg: ${firstDaily.avgTempCoil}');
          print(
              '  Drain - min: ${firstDaily.minTempDrain}, max: ${firstDaily.maxTempDrain}, avg: ${firstDaily.avgTempDrain}');
        }

        // Note: _processDashboardData() is called in _loadAllData after all futures complete
      } else {
        print('Failed to fetch dashboard data: ${response.statusCode}');
        throw Exception('Could not load dashboard data');
      }
    } catch (e, stackTrace) {
      print('Error fetching dashboard data: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> fetchAlerts({int? generation}) async {
    final requestGeneration = generation ?? _loadGeneration;
    final businessId = _businessId;
    final requestedDeviceId = selectedDeviceId;
    try {
      String url =
          '${Constants.articBaseUrl2}alerts/?business_id=$businessId';

      // Add device filter if specific device is selected
      if (selectedDeviceId != null && selectedDeviceId!.isNotEmpty) {
        url += '&device_id=$selectedDeviceId';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 20));

      if (!_acceptLoad(requestGeneration, businessId) || requestedDeviceId != selectedDeviceId) return;
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        // Update data without triggering setState - let the caller handle final setState
        alertsList = (data['alerts'] as List)
            .map((item) => AlertData.fromJson(item))
            .toList();
        print("Alerts fetched: ${alertsList.length}");
        _updateNotificationList();
      } else {
        print('Failed to fetch alerts: ${response.statusCode}');
        throw Exception('Could not load dashboard data');
      }
    } catch (e) {
      print('Error fetching alerts: $e');
      rethrow;
    }
  }

  Future<void> getDeviceByClient(int business_uid, {int? generation}) async {
    final requestGeneration = generation ?? _loadGeneration;
    final businessId = _businessId;
    try {
      final response = await _offline.get(
        Uri.parse(
            '${Constants.articBaseUrl2}get_devices_by_client/$business_uid/'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 20));

      if (!_acceptLoad(requestGeneration, businessId)) return;
      if (response.statusCode == 200) {
        var responsedata = jsonDecode(response.body);
        List<DeviceModel3> devices = [];

        for (var device in responsedata) {
          DeviceModel3 deviceModel = DeviceModel3.fromJson(device);
          devices.add(deviceModel);
        }

        // Update global variables (without triggering setState)
        totalActive = devices
            .where((device) => device.currentStatus == "Active")
            .toList();
        totalInactive = devices
            .where((device) => device.currentStatus == "Inactive")
            .toList();
        totalFaulty = devices
            .where((device) => device.currentStatus == "Faulty")
            .toList();
        totalNew =
            devices.where((device) => device.currentStatus == "New").toList();
        totalDetached = devices
            .where((device) => device.currentStatus == "Detached")
            .toList();
        totalDevice = devices;

        // Update Constants and available devices
        Constants.allDeviceData = devices;
        availableDevices = devices;

        final hadInventory = _hasInventory;
        _hasInventory = true;
        final filtered = _getFilteredDevices();
        if ((!hadInventory && selectedDeviceId == null) ||
            (selectedDeviceId != null && !filtered.any((device) => device.deviceId == selectedDeviceId))) {
          selectedDeviceId = filtered.firstOrNull?.deviceId;
        }
        latestDeviceDataList = latestDeviceDataList.where((reading) =>
          devices.any((device) => device.deviceId == reading.deviceId)).toList();

        // Don't call empty setState here - let the caller (_loadAllData) handle the final setState
        // This prevents race conditions during concurrent updates
        _initializeMarkers();
      } else {
        print('Failed to fetch devices: ${response.statusCode}');
        throw Exception('Could not load dashboard data');
      }
    } catch (e) {
      print("Error fetching devices: $e");
      rethrow;
    }
  }

  void _initializeMarkers() {
    if (Constants.allDeviceData.isNotEmpty) {
      // Clear existing markers
      markers.clear();

      for (var device in Constants.allDeviceData) {
        if (device.latitude != null && device.longitude != null) {
          final markerId = MarkerId(device.deviceId);
          final marker = Marker(
            markerId: markerId,
            position: LatLng(
              double.parse(device.latitude!),
              double.parse(device.longitude!),
            ),
            infoWindow: InfoWindow(
              title: 'Device: ${device.deviceId}',
              snippet: 'Status: ${device.currentStatus}',
            ),
          );
          markers[markerId] = marker;
        }
      }

      // Set initial camera position to first device
      if (markers.isNotEmpty) {
        final firstMarker = markers.values.first;
        initialCameraPosition = CameraPosition(
          target: firstMarker.position,
          zoom: 10,
        );
      }
    }
  }

  Widget _buildCompressorEfficiencyCard() {
    final runtime = compressorMetrics!.runtimePercentage ?? 0;
    final isEfficient = runtime >= 30 && runtime <= 70; // Optimal range

    return Container(
      height: 65,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isEfficient
            ? Tone.bg(Colors.green.shade50)
            : Constants.ctaColorLight.withOpacity(0.09),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isEfficient
              ? Tone.bg(Colors.green.shade200)
              : Constants.ctaColorLight.withOpacity(0.09),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isEfficient ? Icons.eco : Icons.warning,
            color: isEfficient ? Tone.fg(Colors.green) : Constants.ctaColorLight,
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Runtime Efficiency',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Tone.fg(Colors.grey.shade600),
                  ),
                ),
                Text(
                  '${runtime.toStringAsFixed(1)}% today',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isEfficient
                        ? Tone.fg(Colors.green.shade700)
                        : Constants.ctaColorLight,
                  ),
                ),
              ],
            ),
          ),
          Text(
            isEfficient
                ? 'OPTIMAL'
                : (runtime < 30 ? 'UNDERUSED' : 'OVERWORKED'),
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color:
                  isEfficient ? Tone.fg(Colors.green.shade700) : Constants.ctaColorLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompressorLoadCard() {
    final avgAmp = compressorMetrics!.avgAmp ?? 0;
    final maxAmp = compressorMetrics!.maxAmp ?? 0;
    final loadRatio = maxAmp > 0 ? (avgAmp / maxAmp) : 0;
    final isGoodLoad = loadRatio >= 0.7 && loadRatio <= 0.9;

    return Container(
      height: 65,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isGoodLoad
            ? Constants.ctaColorLight.withOpacity(0.08)
            : Tone.bg(Colors.red.shade50),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isGoodLoad
              ? Constants.ctaColorLight.withOpacity(0.15)
              : Tone.bg(Colors.red.shade200),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isGoodLoad ? Icons.battery_charging_full : Icons.battery_alert,
            color: isGoodLoad ? Tone.fg(Colors.blue) : Tone.fg(Colors.red),
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Load Efficiency',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Tone.fg(Colors.grey.shade600),
                  ),
                ),
                Text(
                  '${(loadRatio * 100).toStringAsFixed(0)}% of max load',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isGoodLoad
                        ? Constants.ctaColorLight
                        : Tone.fg(Colors.red.shade700),
                  ),
                ),
              ],
            ),
          ),
          Text(
            isGoodLoad ? 'EFFICIENT' : 'INEFFICIENT',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isGoodLoad ? Constants.ctaColorLight : Tone.fg(Colors.red.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompressorHealthCard() {
    final imbalance = compressorMetrics!.imbalance ?? 0;
    final cycles = compressorMetrics!.onCount ?? 0;

    // Health score based on imbalance and cycle count
    bool isHealthy = imbalance <= 5 && cycles <= 50; // Reasonable thresholds

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isHealthy ? Tone.bg(Colors.green.shade50) : Tone.bg(Colors.red.shade50),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isHealthy ? Tone.bg(Colors.green.shade200) : Tone.bg(Colors.red.shade200),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isHealthy ? Icons.favorite : Icons.healing,
            color: isHealthy ? Tone.fg(Colors.green) : Tone.fg(Colors.red),
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'System Health',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Tone.fg(Colors.grey.shade600),
                  ),
                ),
                Text(
                  '$cycles cycles, ${imbalance.toStringAsFixed(1)}A imbalance',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color:
                        isHealthy ? Tone.fg(Colors.green.shade700) : Tone.fg(Colors.red.shade700),
                  ),
                ),
              ],
            ),
          ),
          Text(
            isHealthy ? 'HEALTHY' : 'ATTENTION',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isHealthy ? Tone.fg(Colors.green.shade700) : Tone.fg(Colors.red.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPressureRatioCard() {
    final lowSide = pressureMetrics!.lowSideCurrent ?? 0;
    final highSide = pressureMetrics!.highSideCurrent ?? 0;
    final ratio = lowSide > 0 ? (highSide / lowSide) : 0;
    final isGoodRatio = ratio >= 2.5 && ratio <= 4.0; // Typical good range

    return Container(
      height: 65,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isGoodRatio
            ? Tone.bg(Colors.green.shade50)
            : Constants.ctaColorLight.withOpacity(0.09),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isGoodRatio
              ? Tone.bg(Colors.green.shade200)
              : Constants.ctaColorLight.withOpacity(0.09),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isGoodRatio ? Icons.balance : Icons.warning,
            color: isGoodRatio ? Tone.fg(Colors.green) : Constants.ctaColorLight,
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pressure Ratio',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Tone.fg(Colors.grey.shade600),
                  ),
                ),
                Text(
                  '${ratio.toStringAsFixed(1)}:1 (High/Low)',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isGoodRatio
                        ? Tone.fg(Colors.green.shade700)
                        : Constants.ctaColorLight,
                  ),
                ),
              ],
            ),
          ),
          Text(
            isGoodRatio ? 'NORMAL' : 'CHECK',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color:
                  isGoodRatio ? Tone.fg(Colors.green.shade700) : Constants.ctaColorLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPressureStabilityCard() {
    final lowRange =
        (pressureMetrics!.lowSideMax ?? 0) - (pressureMetrics!.lowSideMin ?? 0);
    final highRange = (pressureMetrics!.highSideMax ?? 0) -
        (pressureMetrics!.highSideMin ?? 0);
    final isStable =
        lowRange <= 10 && highRange <= 20; // Reasonable stability thresholds

    return Container(
      height: 65,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isStable
            ? Constants.ctaColorLight.withOpacity(0.08)
            : Tone.bg(Colors.red.shade50),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isStable
              ? Constants.ctaColorLight.withOpacity(0.15)
              : Tone.bg(Colors.red.shade200),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isStable ? Icons.trending_flat : Icons.trending_up,
            color: isStable ? Tone.fg(Colors.blue) : Tone.fg(Colors.red),
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              isStable
                  ? 'Pressure levels stable throughout the day'
                  : 'Pressure fluctuations detected',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isStable ? Constants.ctaColorLight : Tone.fg(Colors.red.shade700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemperatureSpreadCard() {
    final airTemp = temperatureRanges!.firstWhere(
      (range) => range.sensor?.toLowerCase().contains('air') ?? false,
      orElse: () => temperatureRanges!.first,
    );

    final spread = (airTemp.max ?? 0) - (airTemp.min ?? 0);
    final isGoodSpread = spread <= 10; // Threshold for good temperature control

    return Container(
      height: 65,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isGoodSpread
            ? Tone.bg(Colors.green.shade50)
            : Constants.ctaColorLight.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isGoodSpread
              ? Tone.bg(Colors.green.shade200)
              : Constants.ctaColorLight.withOpacity(0.08),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isGoodSpread ? Icons.check_circle : Icons.warning,
            color: isGoodSpread ? Tone.fg(Colors.green) : Constants.ctaColorLight,
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Temperature Spread',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Tone.fg(Colors.grey.shade600),
                  ),
                ),
                Text(
                  '${spread.toStringAsFixed(1)}°C range',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isGoodSpread
                        ? Tone.fg(Colors.green.shade700)
                        : Constants.ctaColorLight,
                  ),
                ),
              ],
            ),
          ),
          Text(
            isGoodSpread ? 'STABLE' : 'VARIABLE',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isGoodSpread
                  ? Tone.fg(Colors.green.shade700)
                  : Constants.ctaColorLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemperatureStabilityCard() {
    // Calculate stability based on how close current is to average
    final airTemp = temperatureRanges!.firstWhere(
      (range) => range.sensor?.toLowerCase().contains('air') ?? false,
      orElse: () => temperatureRanges!.first,
    );

    if (airTemp.current == null || airTemp.avg == null) {
      return SizedBox.shrink();
    }

    final deviation = (airTemp.current! - airTemp.avg!).abs();
    final isStable = deviation <= 2.0; // Within 2 degrees of average

    return Container(
      height: 65,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isStable
            ? Constants.ctaColorLight.withOpacity(0.08)
            : Tone.bg(Colors.red.shade50),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isStable
              ? Constants.ctaColorLight.withOpacity(0.15)
              : Tone.bg(Colors.red.shade200),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isStable ? Icons.trending_flat : Icons.trending_up,
            color: isStable ? Tone.fg(Colors.blue) : Tone.fg(Colors.red),
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current vs Average',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Tone.fg(Colors.grey.shade600),
                  ),
                ),
                Text(
                  '${deviation.toStringAsFixed(1)}°C deviation',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isStable
                        ? Constants.ctaColorLight
                        : Tone.fg(Colors.red.shade700),
                  ),
                ),
              ],
            ),
          ),
          Text(
            isStable ? 'STABLE' : 'DEVIATION',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isStable ? Constants.ctaColorLight : Tone.fg(Colors.red.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemperatureAlertsCard() {
    int tempAlerts = 0;
    // Count temperature-related alerts (you'll need to filter from your alerts list)
    for (var range in temperatureRanges!) {
      if (range.status == 'High' ||
          range.status == 'Low' ||
          range.status == 'Critical') {
        tempAlerts++;
      }
    }

    return Container(
      height: 65,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tempAlerts > 0 ? Tone.bg(Colors.red.shade50) : Tone.bg(Colors.green.shade50),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: tempAlerts > 0 ? Tone.bg(Colors.red.shade200) : Tone.bg(Colors.green.shade200),
        ),
      ),
      child: Row(
        children: [
          Icon(
            tempAlerts > 0 ? Icons.error : Icons.check_circle,
            color: tempAlerts > 0 ? Tone.fg(Colors.red) : Tone.fg(Colors.green),
            size: 20,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              tempAlerts > 0
                  ? '$tempAlerts active temperature alerts'
                  : 'All temperature sensors normal',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: tempAlerts > 0
                    ? Tone.fg(Colors.red.shade700)
                    : Tone.fg(Colors.green.shade700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAnalyticsView() {
    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.grey.shade50),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.analytics_outlined,
            size: 40,
            color: Tone.fg(Colors.grey.shade400),
          ),
          SizedBox(height: 12),
          Text(
            'Analytics Unavailable',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.grey.shade600),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Insufficient data for analysis',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Tone.fg(Colors.grey.shade500),
            ),
          ),
        ],
      ),
    );
  }
}
