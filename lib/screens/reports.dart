import '../services/api_auth.dart';
import '../reports/modern_report_pdf.dart';
import '../widgets/app_tone.dart';
import '../services/shared_preferences.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/mobile_screen.dart';
import '../gasmon/gas_api.dart';
import '../gasmon/gas_core.dart' show isGasCylinderType;
import '../gasmon/gas_report.dart';
import '../gasmon/gas_theme.dart';
import '../gasmon/gas_widgets.dart';
import '../widgets/mobile_forms.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:universal_html/html.dart' as html;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:open_file/open_file.dart';

import '../constants/Constants.dart';
import '../constants/models/device.dart';

class DevicePerformanceData {
  final Map<String, dynamic> analytics;
  final String? dataError;
  final String deviceId;
  final String deviceName;
  final double avgTemperature;
  final double minTemperature;
  final double maxTemperature;
  final double avgPressure;
  final int doorOpenCount;
  final double powerConsumption;
  final double uptime;
  final String healthGrade;
  final List<Map<String, dynamic>>? dailyTemperatureData;
  final List<Map<String, dynamic>>? dailyPressureData;
  final List<Map<String, dynamic>>? dailyDoorData;
  final List<Map<String, dynamic>>? dailyPowerData;
  final List<Map<String, dynamic>>? dailyUptimeData;

  DevicePerformanceData({
    this.analytics = const {},
    this.dataError,
    required this.deviceId,
    required this.deviceName,
    required this.avgTemperature,
    required this.minTemperature,
    required this.maxTemperature,
    required this.avgPressure,
    required this.doorOpenCount,
    required this.powerConsumption,
    required this.uptime,
    required this.healthGrade,
    this.dailyTemperatureData,
    this.dailyPressureData,
    this.dailyDoorData,
    this.dailyPowerData,
    this.dailyUptimeData,
  });
}

// API Service for Device Performance
class DevicePerformanceApiService {
  static String baseUrl = Constants.articBaseUrl2;

  static Future<List<DeviceModel3>> getDevices(int businessId) async {
    try {
      final response = await http
          .get(
            Uri.parse('${baseUrl}get_devices_by_client/$businessId/'),
            headers: await ApiAuth.headers(),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        var responsedata = jsonDecode(response.body);
        List<DeviceModel3> devices = [];

        for (var device in responsedata) {
          DeviceModel3 deviceModel = DeviceModel3.fromJson(device);
          devices.add(deviceModel);
        }

        return devices;
      } else {
        throw Exception('Failed to load devices: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching devices: $e');
    }
  }

  static Future<DevicePerformanceData> getDevicePerformance({
    required String deviceId,
    required String deviceName,
    required int companyId,
    required String startDate,
    required String endDate,
  }) async {
    try {
      final url =
          Uri.parse('${baseUrl}api/device-metrics/').replace(queryParameters: {
        'device_id': deviceId,
        'company_id': '$companyId',
        'start_date':
            DateTime.parse('${startDate}T00:00:00').toUtc().toIso8601String(),
        'end_date':
            DateTime.parse('${endDate}T23:59:59.999').toUtc().toIso8601String()
      }).toString();

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          if ((await Sharedprefs.getAuthTokenPreference())?.isNotEmpty == true)
            'Authorization':
                'Token ${await Sharedprefs.getAuthTokenPreference()}'
        },
      ).timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Extract temperature analytics
        final tempAnalytics = data['temperature_analytics'] ?? {};
        final avgTemp =
            (tempAnalytics['average_temperature'] ?? 0.0).toDouble();
        final minTemp = (tempAnalytics['min_temperature'] ?? 0.0).toDouble();
        final maxTemp = (tempAnalytics['max_temperature'] ?? 0.0).toDouble();

        // Extract pressure analytics
        final pressureAnalytics = data['pressure_analytics'] ?? {};
        final avgPressure =
            (pressureAnalytics['average_pressure'] ?? 0.0).toDouble();

        // Extract door analytics
        final doorAnalytics = data['door_analytics'] ?? {};
        final doorOpenCount = doorAnalytics['open_count'] ?? 0;

        // Extract power consumption
        final powerAnalytics = data['power_consumption_analytics'] ?? {};
        final powerConsumption =
            (powerAnalytics['total_consumption'] ?? 0.0).toDouble();

        // Extract uptime
        final compressorAnalytics = data['compressor_analytics'] ?? {};
        final uptime =
            (compressorAnalytics['uptime_percentage'] ?? 0.0).toDouble();

        // Extract health score
        final deviceHealth = data['device_health_score'] ?? {};
        final healthGrade = deviceHealth['health_grade'] ?? 'N/A';

        // Extract daily data
        final dailyTempData = tempAnalytics['daily_data'] as List<dynamic>?;
        final dailyPresData = pressureAnalytics['daily_data'] as List<dynamic>?;
        final dailyDoorData = doorAnalytics['daily_data'] as List<dynamic>?;
        final dailyPowData = powerAnalytics['daily_data'] as List<dynamic>?;
        final dailyUptimeData =
            compressorAnalytics['daily_data'] as List<dynamic>?;

        return DevicePerformanceData(
          deviceId: deviceId,
          deviceName: deviceName,
          analytics: Map<String, dynamic>.from(data),
          avgTemperature: avgTemp,
          minTemperature: minTemp,
          maxTemperature: maxTemp,
          avgPressure: avgPressure,
          doorOpenCount: doorOpenCount,
          powerConsumption: powerConsumption,
          uptime: uptime,
          healthGrade: healthGrade,
          dailyTemperatureData:
              dailyTempData?.map((e) => e as Map<String, dynamic>).toList(),
          dailyPressureData:
              dailyPresData?.map((e) => e as Map<String, dynamic>).toList(),
          dailyDoorData:
              dailyDoorData?.map((e) => e as Map<String, dynamic>).toList(),
          dailyPowerData:
              dailyPowData?.map((e) => e as Map<String, dynamic>).toList(),
          dailyUptimeData:
              dailyUptimeData?.map((e) => e as Map<String, dynamic>).toList(),
        );
      } else {
        throw Exception('Failed to load device analytics');
      }
    } catch (e) {
      // Log the error for debugging

      // Return default data on error
      return DevicePerformanceData(
        deviceId: deviceId,
        deviceName: deviceName,
        avgTemperature: 0.0,
        minTemperature: 0.0,
        maxTemperature: 0.0,
        avgPressure: 0.0,
        doorOpenCount: 0,
        powerConsumption: 0.0,
        uptime: 0.0,
        healthGrade: 'N/A',
        dataError:
            'Readings could not be loaded. Check the connection and generate a new report.',
      );
    }
  }
}

// Temperature Analysis Data Model
class TemperatureAnalysisData {
  final String deviceId;
  final String deviceName;
  final double avgTemperature;
  final double minTemperature;
  final double maxTemperature;
  final double stdDeviation;
  final int totalReadings;
  final Map<String, dynamic> sensorStats;
  final List<Map<String, dynamic>> dailyTrends;
  final Map<String, dynamic> violations;
  final Map<String, dynamic> timeInRanges;

  TemperatureAnalysisData({
    required this.deviceId,
    required this.deviceName,
    required this.avgTemperature,
    required this.minTemperature,
    required this.maxTemperature,
    required this.stdDeviation,
    required this.totalReadings,
    required this.sensorStats,
    required this.dailyTrends,
    required this.violations,
    required this.timeInRanges,
  });
}

// Temperature Analysis API Service
class TemperatureAnalysisApiService {
  static String baseUrl = Constants.articBaseUrl2;

  static Future<TemperatureAnalysisData> getTemperatureAnalysis({
    required String deviceId,
    required String deviceName,
    required String startDate,
    required String endDate,
  }) async {
    try {
      final url =
          '${baseUrl}api/devices/$deviceId/temperature-analytics/?start_date=$startDate&end_date=$endDate';

      final response = await http
          .get(
            Uri.parse(url),
            headers: await ApiAuth.headers(),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        final overallStats = data['overall_statistics'] ?? {};
        final sensorStats = data['sensor_statistics'] ?? {};
        final violations = data['violations'] ?? {};
        final timeInRanges = data['time_in_ranges'] ?? {};
        final dailyTrends = (data['daily_trends'] as List<dynamic>?) ?? [];

        return TemperatureAnalysisData(
          deviceId: deviceId,
          deviceName: deviceName,
          avgTemperature:
              (overallStats['average_temperature'] ?? 0.0).toDouble(),
          minTemperature: (overallStats['min_temperature'] ?? 0.0).toDouble(),
          maxTemperature: (overallStats['max_temperature'] ?? 0.0).toDouble(),
          stdDeviation: (overallStats['std_deviation'] ?? 0.0).toDouble(),
          totalReadings: overallStats['total_readings'] ?? 0,
          sensorStats: sensorStats,
          dailyTrends:
              dailyTrends.map((e) => e as Map<String, dynamic>).toList(),
          violations: violations,
          timeInRanges: timeInRanges,
        );
      } else {
        throw Exception('Failed to load temperature analysis');
      }
    } catch (e) {
      // Return default data on error
      return TemperatureAnalysisData(
        deviceId: deviceId,
        deviceName: deviceName,
        avgTemperature: 0.0,
        minTemperature: 0.0,
        maxTemperature: 0.0,
        stdDeviation: 0.0,
        totalReadings: 0,
        sensorStats: {},
        dailyTrends: [],
        violations: {},
        timeInRanges: {},
      );
    }
  }
}

// Alerts Summary Data Model
class AlertsSummaryData {
  final Map<String, dynamic> overallStats;
  final List<Map<String, dynamic>> alertsBySeverity;
  final List<Map<String, dynamic>> alertsByDevice;
  final List<Map<String, dynamic>> alertsByType;
  final List<Map<String, dynamic>> dailyTrend;
  final List<Map<String, dynamic>> hourlyDistribution;
  final List<Map<String, dynamic>> recentActiveAlerts;

  AlertsSummaryData({
    required this.overallStats,
    required this.alertsBySeverity,
    required this.alertsByDevice,
    required this.alertsByType,
    required this.dailyTrend,
    required this.hourlyDistribution,
    required this.recentActiveAlerts,
  });
}

// Alerts Summary API Service
class AlertsSummaryApiService {
  static String baseUrl = Constants.articBaseUrl2;

  static Future<AlertsSummaryData> getAlertsSummary({
    required int businessId,
    required String startDate,
    required String endDate,
  }) async {
    try {
      final url =
          '${baseUrl}api/alerts/summary/?business_id=$businessId&start_date=$startDate&end_date=$endDate';

      final response = await http
          .get(
            Uri.parse(url),
            headers: await ApiAuth.headers(),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        return AlertsSummaryData(
          overallStats: data['overall_statistics'] ?? {},
          alertsBySeverity: (data['alerts_by_severity'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          alertsByDevice: (data['alerts_by_device'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          alertsByType: (data['alerts_by_type'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          dailyTrend: (data['daily_trend'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          hourlyDistribution: (data['hourly_distribution'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          recentActiveAlerts: (data['recent_active_alerts'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
        );
      } else {
        throw Exception('Failed to load alerts summary');
      }
    } catch (e) {
      throw Exception(
          'Unable to load alert data. Check your connection and retry.');
    }
  }
}

// Maintenance Report Data Model
class MaintenanceReportData {
  final Map<String, dynamic> overallStats;
  final List<Map<String, dynamic>> maintenanceByType;
  final List<Map<String, dynamic>> maintenanceByDevice;
  final List<Map<String, dynamic>> maintenanceByPriority;
  final List<Map<String, dynamic>> monthlyTrend;
  final Map<String, dynamic> costAnalysis;
  final Map<String, dynamic> durationAnalysis;
  final List<Map<String, dynamic>> recentCompleted;
  final List<Map<String, dynamic>> upcomingMaintenance;
  final List<Map<String, dynamic>> overdueMaintenance;

  MaintenanceReportData({
    required this.overallStats,
    required this.maintenanceByType,
    required this.maintenanceByDevice,
    required this.maintenanceByPriority,
    required this.monthlyTrend,
    required this.costAnalysis,
    required this.durationAnalysis,
    required this.recentCompleted,
    required this.upcomingMaintenance,
    required this.overdueMaintenance,
  });
}

// Maintenance Report API Service
class MaintenanceReportApiService {
  static String baseUrl = Constants.articBaseUrl2;

  static Future<MaintenanceReportData> getMaintenanceReport({
    required int businessId,
    required String startDate,
    required String endDate,
  }) async {
    try {
      final url =
          '${baseUrl}api/maintenance/report/?business_id=$businessId&start_date=$startDate&end_date=$endDate';

      final response = await http.get(Uri.parse(url), headers: {
        if ((await Sharedprefs.getAuthTokenPreference())?.isNotEmpty == true)
          'Authorization': 'Token ${await Sharedprefs.getAuthTokenPreference()}'
      }).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        return MaintenanceReportData(
          overallStats: data['overall_statistics'] ?? {},
          maintenanceByType: (data['maintenance_by_type'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          maintenanceByDevice: (data['maintenance_by_device'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          maintenanceByPriority:
              (data['maintenance_by_priority'] as List<dynamic>?)
                      ?.map((e) => e as Map<String, dynamic>)
                      .toList() ??
                  [],
          monthlyTrend: (data['monthly_trend'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          costAnalysis: data['cost_analysis'] ?? {},
          durationAnalysis: data['duration_analysis'] ?? {},
          recentCompleted: (data['recent_completed'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          upcomingMaintenance: (data['upcoming_maintenance'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
          overdueMaintenance: (data['overdue_maintenance'] as List<dynamic>?)
                  ?.map((e) => e as Map<String, dynamic>)
                  .toList() ??
              [],
        );
      } else {
        throw Exception('Failed to load maintenance report');
      }
    } catch (e) {
      throw Exception(
          'Unable to load maintenance reports. Check your connection and retry.');
    }
  }
}

// API Service for Report Management
class ReportApiService {
  static String baseUrl = Constants.articBaseUrl2;

  static Future<Map<String, dynamic>> saveReport({
    required String reportType,
    required String reportName,
    required int businessId,
    required List<String> deviceIds,
    required String startDate,
    required String endDate,
    required String period,
    required bool includeCharts,
    required bool includeRawData,
    required Map<String, dynamic> reportData,
    required String generatedBy,
  }) async {
    try {
      final url = '${baseUrl}api/reports/generate/';
      final document = buildModernReportPdf({
        'report_type': reportType,
        'report_name': reportName,
        'business_id': businessId,
        'start_date': startDate,
        'end_date': endDate,
        'generated_by': generatedBy,
        'include_charts': includeCharts,
        'include_raw_data': includeRawData,
        'report_data': reportData
      });
      final bytes = await document.save();

      final response = await http
          .post(
            Uri.parse(url),
            headers: await ApiAuth.headers(),
            body: json.encode({
              'report_type': reportType,
              'report_name': reportName,
              'business_id': businessId,
              'device_ids': deviceIds,
              'start_date': startDate,
              'end_date': endDate,
              'period': period,
              'include_charts': includeCharts,
              'include_raw_data': includeRawData,
              'report_data': reportData,
              'generated_by': generatedBy,
              'page_count': document.document.pdfPageList.pages.length,
              'file_size': '${(bytes.length / 1024).toStringAsFixed(1)} KB',
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to save report');
      }
    } catch (e) {
      throw Exception('Error saving report: $e');
    }
  }

  static Future<List<dynamic>> getReportHistory({
    required int businessId,
    String? reportType,
    int limit = 50,
  }) async {
    try {
      var url = '${baseUrl}api/reports/history/$businessId/?limit=$limit';
      if (reportType != null && reportType.isNotEmpty) {
        url += '&report_type=$reportType';
      }

      final response = await http
          .get(
            Uri.parse(url),
            headers: await ApiAuth.headers(),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is! Map || data['success'] == false)
          throw Exception('Report history unavailable');
        return data['reports'] ?? [];
      } else {
        throw Exception('Failed to load report history');
      }
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getReportDetail(String reportId) async {
    try {
      final url = '${baseUrl}api/reports/$reportId/';

      final response = await http
          .get(
            Uri.parse(url),
            headers: await ApiAuth.headers(),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load report detail');
      }
    } catch (e) {
      throw Exception('Error fetching report detail: $e');
    }
  }

  static Future<void> deleteReport(String reportId) async {
    try {
      final url = '${baseUrl}api/reports/$reportId/delete/';

      final response = await http
          .delete(
            Uri.parse(url),
            headers: await ApiAuth.headers(),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
      } else {
        throw Exception('Failed to delete report');
      }
    } catch (e) {
      throw Exception('Error deleting report: $e');
    }
  }
}

class ReportType {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;

  /// 'operations' (company-wide) or 'equipment' (readings by equipment type).
  final String group;

  ReportType({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    this.group = 'equipment',
  });
}

/// Equipment report kinds built from equipment readings, shared with the
/// website: kind -> (device type, report title, equipment noun).
const equipmentReportKinds = {
  'refrigeration': ('device1', 'Refrigeration report', 'refrigeration units'),
  'temperature_zones': (
    'device2',
    'Temperature zones report',
    'zone temperature monitors'
  ),
  'ice_production': ('device3', 'Ice production report', 'ice machines'),
  'compressor': ('device4', 'Compressors report', 'compressor monitors'),
  'pressure': ('device6', 'Pressure report', 'pressure monitors'),
};

/// Saved equipment kinds are drawn with the equipment performance PDF.
String pdfTypeFor(String? type) =>
    equipmentReportKinds.containsKey(type) && type != 'ice_production'
        ? 'device_performance'
        : (type ?? 'report');

/// Report type groups, in display order (shared with the website).
const reportGroupTitles = {
  'operations': 'Operations',
  'equipment': 'Equipment',
};

/// A saved report's type, normalised across older names and the website's
/// names, with its display title and group.
({String id, String title, String group}) savedReportType(String? type) {
  const aliases = {
    'maintenance': 'maintenance_report',
    'maintenance_history': 'maintenance_report',
    'temperature_analytics': 'temperature_analysis',
    'compliance_report': 'compliance',
  };
  const known = {
    'comprehensive_analytics': ('Operations overview', 'operations'),
    'alerts_summary': ('Alert analysis', 'operations'),
    'maintenance_report': ('Maintenance review', 'operations'),
    'compliance': ('Operational review', 'operations'),
    'device_performance': ('Equipment performance', 'equipment'),
    'refrigeration': ('Refrigeration', 'equipment'),
    'temperature_zones': ('Temperature zones', 'equipment'),
    'compressor': ('Compressors', 'equipment'),
    'pressure': ('Pressure', 'equipment'),
    'temperature_analysis': ('Temperature analysis', 'equipment'),
    'energy_consumption': ('Power usage', 'equipment'),
    'ice_production': ('Ice production', 'equipment'),
    'gas_consumption': ('Gas cylinders', 'equipment'),
  };
  final id = aliases[type] ?? (type == null || type.isEmpty ? 'other' : type);
  final entry = known[id];
  if (entry != null) return (id: id, title: entry.$1, group: entry.$2);
  final words = id.replaceAll('_', ' ');
  return (
    id: id,
    title:
        words.isEmpty ? 'Other' : words[0].toUpperCase() + words.substring(1),
    group: 'other'
  );
}

/// Saved reports grouped by type, in the order of the known types above.
List<({String id, String title, List<dynamic> reports})> groupSavedReports(
    List<dynamic> reports) {
  const order = [
    'comprehensive_analytics',
    'alerts_summary',
    'maintenance_report',
    'compliance',
    'device_performance',
    'refrigeration',
    'temperature_zones',
    'ice_production',
    'compressor',
    'pressure',
    'temperature_analysis',
    'energy_consumption',
    'gas_consumption',
  ];
  final groups = <String, ({String id, String title, List<dynamic> reports})>{};
  for (final r in reports) {
    final type =
        savedReportType(r is Map ? r['report_type']?.toString() : null);
    groups.putIfAbsent(
        type.id, () => (id: type.id, title: type.title, reports: <dynamic>[]));
    groups[type.id]!.reports.add(r);
  }
  int rank(String id) {
    final i = order.indexOf(id);
    return i < 0 ? order.length : i;
  }

  return groups.values.toList()
    ..sort((a, b) {
      final byRank = rank(a.id).compareTo(rank(b.id));
      return byRank != 0 ? byRank : a.title.compareTo(b.title);
    });
}

class Reports extends StatefulWidget {
  final int companyId;

  // Zero is the unaffiliated state. Never fall back to another tenant's ID.
  const Reports({Key? key, this.companyId = 0}) : super(key: key);

  @override
  State<Reports> createState() => _ReportsState();
}

class ScheduledReport {
  final String id;
  final String name;
  final String frequency;
  final String nextRun;
  final String format;
  final bool isActive;
  final IconData icon;
  final Color color;

  ScheduledReport({
    required this.id,
    required this.name,
    required this.frequency,
    required this.nextRun,
    required this.format,
    required this.isActive,
    required this.icon,
    required this.color,
  });
}

class DownloadedReport {
  final String id;
  final String name;
  final String downloadedBy;
  final String downloadDate;
  final String fileSize;
  final String format;
  final IconData icon;
  final Color color;

  DownloadedReport({
    required this.id,
    required this.name,
    required this.downloadedBy,
    required this.downloadDate,
    required this.fileSize,
    required this.format,
    required this.icon,
    required this.color,
  });
}

class GeneratedReport {
  final String id;
  final String name;
  final String generatedBy;
  final String generatedDate;
  final String status;
  final String fileSize;
  final String format;
  final IconData icon;
  final Color color;

  GeneratedReport({
    required this.id,
    required this.name,
    required this.generatedBy,
    required this.generatedDate,
    required this.status,
    required this.fileSize,
    required this.format,
    required this.icon,
    required this.color,
  });
}

class _ReportsState extends State<Reports> {
  int _historyGeneration = 0;
  String selectedPeriod = 'Last 7 Days';
  String? selectedReportType;
  bool isGenerating = false;
  bool _includeReportCharts = true;
  bool _includeReportSourceData = false;
  String _reportSearch = '';

  /// Report-history groups showing every report instead of the latest few.
  final Set<String> _expandedHistoryGroups = {};

  /// Bumped whenever report history changes, so open dialogs refresh.
  final _historyRevision = ValueNotifier<int>(0);
  static const _historyPreview = 3;
  int currentPage = 0;
  int downloadsCurrentPage = 0;
  int generatedCurrentPage = 0;
  int itemsPerPage = 5;

  // Store generated report data
  List<DevicePerformanceData>? lastGeneratedReportData;
  String? lastGeneratedReportDevice;
  String? lastGeneratedReportMetric;
  String? lastGeneratedReportStartDate;
  String? lastGeneratedReportEndDate;
  String? lastGeneratedReportPeriod;
  String lastGeneratedReportKind = 'device_performance';

  // Report history from backend
  List<dynamic> downloadedReports = [];
  bool isLoadingReports = false;
  bool _reportHistoryFailed = false;
  int currentReportPage = 0;
  int reportsPerPage = 10;

  // Temperature Analysis report data
  List<TemperatureAnalysisData>? lastGeneratedTempReportData;
  String? lastGeneratedTempReportDevice;
  String? lastGeneratedTempReportStartDate;
  String? lastGeneratedTempReportEndDate;
  String? lastGeneratedTempReportPeriod;

  // Alerts Summary report data
  AlertsSummaryData? lastGeneratedAlertsReportData;
  String? lastGeneratedAlertsReportStartDate;
  String? lastGeneratedAlertsReportEndDate;
  String? lastGeneratedAlertsReportPeriod;

  // Maintenance Report data
  MaintenanceReportData? lastGeneratedMaintenanceReportData;
  String? lastGeneratedMaintenanceReportStartDate;
  String? lastGeneratedMaintenanceReportEndDate;
  String? lastGeneratedMaintenanceReportPeriod;

  final List<String> periods = [
    'Last 7 Days',
    'Last 30 Days',
    'Last 3 Months',
    'Last 6 Months',
    'Last Year',
  ];

  // Helper method for mobile responsiveness
  bool _isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 768;
  }

  // Scheduled reports - empty list since feature is not yet implemented on backend
  // Users can create reports manually from the Generate Reports section
  final List<ScheduledReport> scheduledReports = [];

  @override
  void initState() {
    super.initState();
    _loadReportHistory();
  }

  @override
  void dispose() {
    _historyRevision.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant Reports oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId == widget.companyId) return;
    _historyGeneration++;
    downloadedReports = [];
    isLoadingReports = false;
    _reportHistoryFailed = false;
    lastGeneratedReportData = null;
    lastGeneratedReportDevice = null;
    lastGeneratedReportMetric = null;
    lastGeneratedReportStartDate = null;
    lastGeneratedReportEndDate = null;
    lastGeneratedReportPeriod = null;
    lastGeneratedTempReportData = null;
    lastGeneratedAlertsReportData = null;
    lastGeneratedMaintenanceReportData = null;
    selectedReportType = null;
    isGenerating = false;
    _loadReportHistory();
  }

  Future<void> _loadReportHistory() async {
    final generation = ++_historyGeneration;
    final companyId = widget.companyId;
    setState(() {
      isLoadingReports = true;
      _reportHistoryFailed = false;
    });
    _historyRevision.value++;

    try {
      final reports = await ReportApiService.getReportHistory(
        businessId: companyId,
        limit: 100,
      ).timeout(const Duration(seconds: 20));
      if (!mounted ||
          generation != _historyGeneration ||
          companyId != widget.companyId) return;
      setState(() {
        downloadedReports = reports;
        currentReportPage = 0;
        downloadsCurrentPage = 0;
        generatedCurrentPage = 0;
        isLoadingReports = false;
      });
      _historyRevision.value++;
    } catch (e) {
      if (!mounted ||
          generation != _historyGeneration ||
          companyId != widget.companyId) return;
      setState(() {
        isLoadingReports = false;
        _reportHistoryFailed = true;
      });
      _historyRevision.value++;
    }
  }

  Widget _buildReportHistoryError() => AppEmptyState(
        kind: AppEmptyStateKind.offline,
        title: 'Reports could not be loaded',
        message:
            'Check your internet connection and try again. Your saved reports are still available once connected.',
        actionLabel: 'Try again',
        onAction: _loadReportHistory,
        compact: true,
      );

  // Remove old static list - now using dynamic data from backend
  /*final List<DownloadedReport> downloadedReports = [
    DownloadedReport(
      id: '1',
      name: 'Device Performance Report',
      downloadedBy: 'John Doe',
      downloadDate: 'Dec 14, 2024 - 10:30 AM',
      fileSize: '2.4 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.chartLine,
      color: Color(0xFF4A90E2),
    ),
    DownloadedReport(
      id: '2',
      name: 'Temperature Analytics',
      downloadedBy: 'Jane Smith',
      downloadDate: 'Dec 13, 2024 - 3:15 PM',
      fileSize: '1.8 MB',
      format: 'Excel',
      icon: FontAwesomeIcons.temperatureHalf,
      color: Color(0xFFE94B3C),
    ),
    DownloadedReport(
      id: '3',
      name: 'Alerts Summary',
      downloadedBy: 'John Doe',
      downloadDate: 'Dec 13, 2024 - 11:20 AM',
      fileSize: '1.2 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.bellConcierge,
      color: Color(0xFFF5A623),
    ),
    DownloadedReport(
      id: '4',
      name: 'Monthly Compliance Report',
      downloadedBy: 'Sarah Johnson',
      downloadDate: 'Dec 12, 2024 - 9:00 AM',
      fileSize: '3.5 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.shieldHalved,
      color: Color(0xFF9B59B6),
    ),
    DownloadedReport(
      id: '5',
      name: 'Energy Consumption Report',
      downloadedBy: 'Mike Wilson',
      downloadDate: 'Dec 11, 2024 - 2:45 PM',
      fileSize: '2.1 MB',
      format: 'Excel',
      icon: FontAwesomeIcons.bolt,
      color: Color(0xFF50C878),
    ),
    DownloadedReport(
      id: '6',
      name: 'Maintenance History',
      downloadedBy: 'Jane Smith',
      downloadDate: 'Dec 10, 2024 - 4:30 PM',
      fileSize: '1.9 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.screwdriverWrench,
      color: Color(0xFF7B68EE),
    ),
    DownloadedReport(
      id: '7',
      name: 'Device Performance Report',
      downloadedBy: 'John Doe',
      downloadDate: 'Dec 9, 2024 - 8:15 AM',
      fileSize: '2.3 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.chartLine,
      color: Color(0xFF4A90E2),
    ),
    DownloadedReport(
      id: '8',
      name: 'Weekly Temperature Summary',
      downloadedBy: 'Sarah Johnson',
      downloadDate: 'Dec 8, 2024 - 1:00 PM',
      fileSize: '1.7 MB',
      format: 'Excel',
      icon: FontAwesomeIcons.temperatureHalf,
      color: Color(0xFFE94B3C),
    ),
    DownloadedReport(
      id: '9',
      name: 'Alerts Summary',
      downloadedBy: 'Mike Wilson',
      downloadDate: 'Dec 7, 2024 - 5:20 PM',
      fileSize: '1.1 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.bellConcierge,
      color: Color(0xFFF5A623),
    ),
    DownloadedReport(
      id: '10',
      name: 'Device Health Report',
      downloadedBy: 'Jane Smith',
      downloadDate: 'Dec 6, 2024 - 10:45 AM',
      fileSize: '2.8 MB',
      format: 'Excel',
      icon: FontAwesomeIcons.heartPulse,
      color: Color(0xFFFF6B6B),
    ),
    DownloadedReport(
      id: '11',
      name: 'Energy Consumption Report',
      downloadedBy: 'John Doe',
      downloadDate: 'Dec 5, 2024 - 3:30 PM',
      fileSize: '2.0 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.bolt,
      color: Color(0xFF50C878),
    ),
    DownloadedReport(
      id: '12',
      name: 'Compliance Report',
      downloadedBy: 'Sarah Johnson',
      downloadDate: 'Dec 4, 2024 - 11:15 AM',
      fileSize: '3.2 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.shieldHalved,
      color: Color(0xFF9B59B6),
    ),
    DownloadedReport(
      id: '13',
      name: 'Maintenance History',
      downloadedBy: 'Mike Wilson',
      downloadDate: 'Dec 3, 2024 - 9:45 AM',
      fileSize: '1.6 MB',
      format: 'Excel',
      icon: FontAwesomeIcons.screwdriverWrench,
      color: Color(0xFF7B68EE),
    ),
    DownloadedReport(
      id: '14',
      name: 'Device Performance Report',
      downloadedBy: 'Jane Smith',
      downloadDate: 'Dec 2, 2024 - 2:00 PM',
      fileSize: '2.5 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.chartLine,
      color: Color(0xFF4A90E2),
    ),
    DownloadedReport(
      id: '15',
      name: 'Temperature Analytics',
      downloadedBy: 'John Doe',
      downloadDate: 'Dec 1, 2024 - 4:15 PM',
      fileSize: '1.9 MB',
      format: 'Excel',
      icon: FontAwesomeIcons.temperatureHalf,
      color: Color(0xFFE94B3C),
    ),
    DownloadedReport(
      id: '16',
      name: 'Quarterly Analytics',
      downloadedBy: 'Sarah Johnson',
      downloadDate: 'Nov 30, 2024 - 10:00 AM',
      fileSize: '4.1 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.chartPie,
      color: Color(0xFF4ECDC4),
    ),
    DownloadedReport(
      id: '17',
      name: 'Alerts Summary',
      downloadedBy: 'Mike Wilson',
      downloadDate: 'Nov 29, 2024 - 1:30 PM',
      fileSize: '1.3 MB',
      format: 'PDF',
      icon: FontAwesomeIcons.bellConcierge,
      color: Color(0xFFF5A623),
    ),
    DownloadedReport(
      id: '18',
      name: 'Energy Consumption Report',
      downloadedBy: 'Jane Smith',
      downloadDate: 'Nov 28, 2024 - 3:45 PM',
      fileSize: '2.2 MB',
      format: 'Excel',
      icon: FontAwesomeIcons.bolt,
      color: Color(0xFF50C878),
    ),
  ];*/

  // Generated reports now come from the API via downloadedReports
  // This getter provides backward compatibility with existing code
  List<dynamic> get generatedReports => downloadedReports;

  // Legacy generated reports list removed - now using API data via downloadedReports
  // The generatedReports getter above provides backward compatibility

  final List<ReportType> reportTypes = [
    ReportType(
      id: 'alerts_summary',
      name: 'Alerts Summary',
      description: 'Overview of all alerts and notifications',
      icon: FontAwesomeIcons.bellConcierge,
      color: Tone.auto(Color(0xFFF5A623)),
      group: 'operations',
    ),
    ReportType(
      id: 'maintenance_history',
      name: 'Maintenance History',
      description: 'Maintenance activities and service records',
      icon: FontAwesomeIcons.screwdriverWrench,
      color: Tone.auto(Color(0xFF7B68EE)),
      group: 'operations',
    ),
    ReportType(
      id: 'compliance_report',
      name: 'Operational review',
      description:
          'Alert evidence for internal review; not a compliance certificate',
      icon: FontAwesomeIcons.shieldHalved,
      color: Tone.auto(Color(0xFF9B59B6)),
      group: 'operations',
    ),
    ReportType(
      id: 'device_performance',
      name: 'Device Performance',
      description: 'Comprehensive analysis of device metrics and performance',
      icon: FontAwesomeIcons.chartLine,
      color: Tone.auto(Color(0xFF4A90E2)),
    ),
    ReportType(
      id: 'temperature_analytics',
      name: 'Temperature Analytics',
      description: 'Temperature trends and variations across devices',
      icon: FontAwesomeIcons.temperatureHalf,
      color: Tone.auto(Color(0xFFE94B3C)),
    ),
    ReportType(
      id: 'energy_consumption',
      name: 'Power usage',
      description: 'Recorded power trends and equipment measurements',
      icon: FontAwesomeIcons.bolt,
      color: Tone.auto(Color(0xFF50C878)),
    ),
    ReportType(
      id: 'refrigeration',
      name: 'Refrigeration',
      description:
          'Air, coil and drain temperatures, compressor current, pressure and doors',
      icon: FontAwesomeIcons.temperatureLow,
      color: Tone.auto(Color(0xFF2A78D6)),
    ),
    ReportType(
      id: 'temperature_zones',
      name: 'Temperature zones',
      description: 'Temperature trends for each monitored zone',
      icon: FontAwesomeIcons.tableCellsLarge,
      color: Tone.auto(Color(0xFF0E7490)),
    ),
    ReportType(
      id: 'compressor',
      name: 'Compressors',
      description: 'Compressor current and running trends',
      icon: FontAwesomeIcons.gears,
      color: Tone.auto(Color(0xFF6D28D9)),
    ),
    ReportType(
      id: 'pressure',
      name: 'Pressure',
      description: 'Pressure trends for each sensor',
      icon: FontAwesomeIcons.gaugeHigh,
      color: Tone.auto(Color(0xFFB45309)),
    ),
    ReportType(
        id: 'ice_production',
        name: 'Ice production',
        description:
            'Harvest cycles, estimated output, water and temperature trends',
        icon: FontAwesomeIcons.snowflake,
        color: const Color(0xff138575)),
    ReportType(
        id: 'gas_consumption',
        name: 'Gas cylinders',
        description: 'Gas used per day, cost, refills and gas remaining',
        icon: FontAwesomeIcons.fireFlameSimple,
        color: const Color(0xFFE8833A)),
  ];

  /// Report types under their group headings, in display order.
  List<(String, List<ReportType>)> get groupedReportTypes => [
        for (final g in reportGroupTitles.entries)
          (g.value, reportTypes.where((t) => t.group == g.key).toList()),
      ];

  void _generateReport(ReportType reportType) {
    // Show report configuration dialog based on type
    switch (reportType.id) {
      case 'ice_production':
      case 'refrigeration':
      case 'temperature_zones':
      case 'compressor':
      case 'pressure':
        _showDevicePerformanceDialog(
            deviceType: equipmentReportKinds[reportType.id]!.$1,
            reportKind: reportType.id);
        break;
      case 'gas_consumption':
        _showGasReportDialog();
        break;
      case 'device_performance':
        _showDevicePerformanceDialog();
        break;
      case 'temperature_analytics':
        _showTemperatureAnalyticsDialog();
        break;
      case 'alerts_summary':
        _showAlertsSummaryDialog();
        break;
      case 'maintenance_history':
        _showMaintenanceHistoryDialog();
        break;
      case 'energy_consumption':
        _showEnergyConsumptionDialog();
        break;
      case 'compliance_report':
        _showComplianceReportDialog();
        break;
    }
  }

  Future<void> _generateDevicePerformanceReport({
    required int companyId,
    required String selectedDevice,
    required String selectedMetric,
    required bool includeCharts,
    required bool includeRawData,
    required List<DeviceModel3> deviceList,
    String reportKind = 'device_performance',
  }) async {
    // Calculate date range based on selected period
    final endDate = DateTime.now();
    final startDate = _getStartDate(endDate);

    final startDateStr = startDate.toIso8601String().split('T')[0];
    final endDateStr = endDate.toIso8601String().split('T')[0];

    List<DevicePerformanceData> reportData = [];

    if (selectedDevice == 'all') {
      // Fetch data for all devices
      for (var device in deviceList) {
        try {
          final data = await DevicePerformanceApiService.getDevicePerformance(
            companyId: companyId,
            deviceId: device.deviceId,
            deviceName: device.name,
            startDate: startDateStr,
            endDate: endDateStr,
          );
          reportData.add(data);
        } catch (e) {}
      }
    } else {
      // Fetch data for selected device
      final device = deviceList.firstWhere(
        (d) => d.deviceId == selectedDevice,
        orElse: () => DeviceModel3(
          id: 0,
          deviceId: selectedDevice,
          name: 'Unknown',
          deviceType: 'Unknown',
          isActive: false,
          isOnline: false,
          isInRepairMode: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          currentStatus: 'Unknown',
          latitude: '0',
          longitude: '0',
        ),
      );
      try {
        final data = await DevicePerformanceApiService.getDevicePerformance(
          companyId: companyId,
          deviceId: device.deviceId,
          deviceName: device.name,
          startDate: startDateStr,
          endDate: endDateStr,
        );
        reportData.add(data);
      } catch (e) {}
    }

    if (reportData.isEmpty || reportData.every((d) => d.dataError != null))
      throw Exception(
          'No device data could be loaded. Check your connection and retry.');
    if (!mounted || companyId != widget.companyId) {
      throw StateError('The selected company changed. Please reopen Reports.');
    }
    // Store the generated report data
    setState(() {
      _includeReportCharts = includeCharts;
      _includeReportSourceData = includeRawData;
      lastGeneratedReportData = reportData;
      lastGeneratedReportDevice = selectedDevice;
      lastGeneratedReportMetric = selectedMetric;
      lastGeneratedReportStartDate = startDateStr;
      lastGeneratedReportEndDate = endDateStr;
      lastGeneratedReportPeriod = selectedPeriod;
      lastGeneratedReportKind = reportKind;
    });

    // Save report to backend
    try {
      final reportName =
          '${equipmentReportKinds[reportKind]?.$2 ?? 'Device Performance Report'} - ${DateTime.now().toString().substring(0, 16)}';
      final deviceIdsList = selectedDevice == 'all'
          ? deviceList.map((d) => d.deviceId).toList()
          : [selectedDevice];

      // Convert report data to JSON format
      final reportDataJson = {
        'devices': reportData
            .map((d) => {
                  'device_id': d.deviceId,
                  'device_name': d.deviceName,
                  'analytics': d.analytics,
                  if (d.dataError != null) 'data_error': d.dataError,
                  'avg_temperature':
                      d.analytics.isEmpty ? null : d.avgTemperature,
                  'min_temperature': d.minTemperature,
                  'max_temperature': d.maxTemperature,
                  'avg_pressure': d.avgPressure,
                  'door_open_count': d.doorOpenCount,
                  'power_consumption': d.powerConsumption,
                  'uptime': d.uptime,
                  'health_grade': d.healthGrade,
                })
            .toList(),
        'summary': {
          'total_devices': reportData.length,
          'period': selectedPeriod,
          'metric': selectedMetric,
          'report_kind': reportKind,
        }
      };

      await ReportApiService.saveReport(
        reportType: reportKind,
        reportName: reportName,
        businessId: companyId,
        deviceIds: deviceIdsList,
        startDate: startDateStr,
        endDate: endDateStr,
        period: selectedPeriod,
        includeCharts: includeCharts,
        includeRawData: includeRawData,
        reportData: reportDataJson,
        generatedBy: Constants.myDisplayname.isNotEmpty
            ? Constants.myDisplayname
            : 'User',
      );
    } catch (e) {
      // Continue anyway - report is still available locally
    }
  }

  Future<void> _generateTemperatureAnalysisReport({
    required String selectedDevice,
    required List<DeviceModel3> deviceList,
  }) async {
    final endDate = DateTime.now();
    final startDate = _getStartDate(endDate);
    final startDateStr = startDate.toIso8601String().split('T')[0];
    final endDateStr = endDate.toIso8601String().split('T')[0];

    List<TemperatureAnalysisData> reportData = [];

    if (selectedDevice == 'all') {
      for (var device in deviceList) {
        try {
          final data =
              await TemperatureAnalysisApiService.getTemperatureAnalysis(
            deviceId: device.deviceId,
            deviceName: device.name,
            startDate: startDateStr,
            endDate: endDateStr,
          );
          reportData.add(data);
        } catch (e) {}
      }
    } else {
      final device = deviceList.firstWhere(
        (d) => d.deviceId == selectedDevice,
        orElse: () => DeviceModel3(
          id: 0,
          deviceId: selectedDevice,
          name: 'Unknown',
          deviceType: 'Unknown',
          isActive: false,
          isOnline: false,
          isInRepairMode: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          currentStatus: 'Unknown',
          latitude: '0',
          longitude: '0',
        ),
      );
      try {
        final data = await TemperatureAnalysisApiService.getTemperatureAnalysis(
          deviceId: device.deviceId,
          deviceName: device.name,
          startDate: startDateStr,
          endDate: endDateStr,
        );
        reportData.add(data);
      } catch (e) {}
    }

    setState(() {
      _includeReportCharts = true;
      _includeReportSourceData = false;
      lastGeneratedTempReportData = reportData;
      lastGeneratedTempReportDevice = selectedDevice;
      lastGeneratedTempReportStartDate = startDateStr;
      lastGeneratedTempReportEndDate = endDateStr;
      lastGeneratedTempReportPeriod = selectedPeriod;
    });

    // Save to backend
    try {
      final reportName =
          'Temperature Analysis Report - ${DateTime.now().toString().substring(0, 16)}';
      final deviceIdsList = selectedDevice == 'all'
          ? deviceList.map((d) => d.deviceId).toList()
          : [selectedDevice];

      final reportDataJson = {
        'devices': reportData
            .map((d) => {
                  'device_id': d.deviceId,
                  'device_name': d.deviceName,
                  'avg_temperature': d.avgTemperature,
                  'min_temperature': d.minTemperature,
                  'max_temperature': d.maxTemperature,
                  'std_deviation': d.stdDeviation,
                  'total_readings': d.totalReadings,
                  'violations': d.violations,
                  'daily_trends': d.dailyTrends,
                  'sensor_statistics': d.sensorStats,
                  'time_in_ranges': d.timeInRanges,
                })
            .toList(),
        'summary': {
          'total_devices': reportData.length,
          'period': selectedPeriod,
        }
      };

      await ReportApiService.saveReport(
        reportType: 'temperature_analysis',
        reportName: reportName,
        businessId: widget.companyId,
        deviceIds: deviceIdsList,
        startDate: startDateStr,
        endDate: endDateStr,
        period: selectedPeriod,
        includeCharts: true,
        includeRawData: false,
        reportData: reportDataJson,
        generatedBy: Constants.myDisplayname.isNotEmpty
            ? Constants.myDisplayname
            : 'User',
      );
    } catch (e) {}
  }

  // Generate Alerts Summary Report
  Future<void> _generateAlertsSummaryReport({
    required String selectedPeriod,
  }) async {
    DateTime endDate = DateTime.now();
    DateTime startDate = _getStartDate(endDate);

    String startDateStr = startDate.toIso8601String();
    String endDateStr = endDate.toIso8601String();

    try {
      final data = await AlertsSummaryApiService.getAlertsSummary(
        businessId: widget.companyId,
        startDate: startDateStr,
        endDate: endDateStr,
      );

      setState(() {
        _includeReportCharts = true;
        _includeReportSourceData = false;
        lastGeneratedAlertsReportData = data;
        lastGeneratedAlertsReportStartDate = startDateStr;
        lastGeneratedAlertsReportEndDate = endDateStr;
        lastGeneratedAlertsReportPeriod = selectedPeriod;
      });

      // Save to backend
      try {
        final reportName =
            'Alerts Summary Report - ${DateTime.now().toString().substring(0, 16)}';

        final reportDataJson = {
          'overall_statistics': data.overallStats,
          'alerts_by_severity': data.alertsBySeverity,
          'alerts_by_device': data.alertsByDevice,
          'alerts_by_type': data.alertsByType,
          'daily_trend': data.dailyTrend,
          'hourly_distribution': data.hourlyDistribution,
          'recent_active_alerts': data.recentActiveAlerts,
        };

        await ReportApiService.saveReport(
          reportType: 'alerts_summary',
          reportName: reportName,
          businessId: widget.companyId,
          deviceIds: [],
          startDate: startDateStr,
          endDate: endDateStr,
          period: selectedPeriod,
          includeCharts: true,
          includeRawData: false,
          reportData: reportDataJson,
          generatedBy: Constants.myDisplayname.isNotEmpty
              ? Constants.myDisplayname
              : 'User',
        );
      } catch (e) {}
    } catch (e) {
      rethrow;
    }
  }

  // Generate Maintenance Report
  Future<void> _generateMaintenanceReport({
    required String selectedPeriod,
  }) async {
    try {
      final endDate = DateTime.now();
      final startDate = _getStartDate(endDate);

      final startDateStr = DateFormat('yyyy-MM-dd').format(startDate);
      final endDateStr = DateFormat('yyyy-MM-dd').format(endDate);

      final data = await MaintenanceReportApiService.getMaintenanceReport(
        businessId: widget.companyId,
        startDate: startDateStr,
        endDate: endDateStr,
      );

      setState(() {
        _includeReportCharts = true;
        _includeReportSourceData = false;
        lastGeneratedMaintenanceReportData = data;
        lastGeneratedMaintenanceReportStartDate = startDateStr;
        lastGeneratedMaintenanceReportEndDate = endDateStr;
        lastGeneratedMaintenanceReportPeriod = selectedPeriod;
      });

      // Save report to backend
      try {
        final reportDataMap = {
          'overall_statistics': data.overallStats,
          'maintenance_by_type': data.maintenanceByType,
          'maintenance_by_device': data.maintenanceByDevice,
          'maintenance_by_priority': data.maintenanceByPriority,
          'monthly_trend': data.monthlyTrend,
          'cost_analysis': data.costAnalysis,
          'duration_analysis': data.durationAnalysis,
          'recent_completed': data.recentCompleted,
          'upcoming_maintenance': data.upcomingMaintenance,
          'overdue_maintenance': data.overdueMaintenance,
        };

        await ReportApiService.saveReport(
          reportType: 'maintenance_report',
          reportName: 'Maintenance Report - $selectedPeriod',
          businessId: widget.companyId,
          deviceIds: [],
          startDate: startDateStr,
          endDate: endDateStr,
          period: selectedPeriod,
          includeCharts: true,
          includeRawData: false,
          reportData: reportDataMap,
          generatedBy: Constants.myDisplayname.isNotEmpty
              ? Constants.myDisplayname
              : 'User',
        );
      } catch (e) {}
    } catch (e) {
      rethrow;
    }
  }

  PdfColor getPdfStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return PdfColors.green700;
      case 'in progress':
        return PdfColors.blue700;
      case 'scheduled':
        return PdfColors.teal700;
      case 'overdue':
        return PdfColors.red700;
      case 'alert':
        return PdfColors.orange700;
      default:
        return PdfColors.grey700;
    }
  }

  PdfColor getPdfPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'emergency':
        return PdfColors.red800;
      case 'critical':
        return PdfColors.orange800;
      case 'high':
        return PdfColors.amber800;
      case 'normal':
        return PdfColors.blue800;
      case 'low':
        return PdfColors.green800;
      default:
        return PdfColors.grey800;
    }
  }

  DateTime _getStartDate(DateTime endDate) {
    switch (selectedPeriod) {
      case 'Last 7 Days':
        return endDate.subtract(Duration(days: 7));
      case 'Last 30 Days':
        return endDate.subtract(Duration(days: 30));
      case 'Last 3 Months':
        return endDate.subtract(Duration(days: 90));
      case 'Last 6 Months':
        return endDate.subtract(Duration(days: 180));
      case 'Last Year':
        return endDate.subtract(Duration(days: 365));
      default:
        return endDate.subtract(Duration(days: 7));
    }
  }

  void _showDevicePerformanceDialog(
      {String initialMetric = 'all',
      String? deviceType,
      String? reportKind}) async {
    final companyId = widget.companyId;
    final isIceReport = deviceType == 'device3';
    final kind =
        reportKind ?? (isIceReport ? 'ice_production' : 'device_performance');
    final kindInfo = equipmentReportKinds[kind];
    final title = kindInfo?.$2 ?? 'Device Performance Report';
    String selectedDevice = 'all';
    String selectedMetric = initialMetric;
    bool includeCharts = true;
    bool includeRawData = false;
    List<DeviceModel3> deviceList = [];
    String? errorMessage;

    // Fetch devices
    try {
      deviceList = await DevicePerformanceApiService.getDevices(companyId);
      if (deviceType != null)
        deviceList = deviceList
            .where((d) => d.deviceType.trim().toLowerCase() == deviceType)
            .toList();
    } catch (e) {
      errorMessage = 'Failed to load devices: $e';
    }

    if (!mounted || companyId != widget.companyId) return;
    if (kindInfo != null && deviceList.isEmpty && errorMessage == null) {
      showMobileDialog(
        context: context,
        builder: (dialogContext) => MobileDialog(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AppEmptyState(
                title: isIceReport
                    ? 'No ice machines linked'
                    : 'No ${kindInfo.$3} linked',
                message: isIceReport
                    ? 'Link an ice machine from Equipment to start recording harvest cycles. Your ice production reports will appear here once it reports.'
                    : 'Add equipment of this type from Equipment to start collecting readings. Reports will appear here once it reports.',
                kind: AppEmptyStateKind.devices,
                icon: isIceReport ? FontAwesomeIcons.snowflake : null,
                compact: true,
              ),
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Close')),
            ]),
          ),
        ),
      );
      return;
    }

    showMobileDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return MobileDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: Tone.bg(Colors.white),
            child: Container(
              padding: EdgeInsets.all(24),
              constraints: BoxConstraints(maxWidth: 600),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.white),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              Tone.bg(Color(0xFF4A90E2)).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          FontAwesomeIcons.chartLine,
                          color: Tone.fg(Color(0xFF4A90E2)),
                          size: 24,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Tone.fg(Colors.black87),
                              ),
                            ),
                            Text(
                              isIceReport
                                  ? 'Harvests, estimated output and machine readings'
                                  : 'Configure report parameters',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Tone.fg(Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(CupertinoIcons.xmark, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  SizedBox(height: 24),

                  // Device Selection
                  Text(
                    'Select Device',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.black87),
                    ),
                  ),
                  SizedBox(height: 8),
                  if (errorMessage != null)
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Tone.bg(Colors.red).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        errorMessage,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Tone.fg(Colors.red),
                        ),
                      ),
                    )
                  else
                    _ReportFormSurface(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: Tone.bg(Colors.grey.shade300)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isDense: isPhoneLayout(context),
                          value: selectedDevice,
                          isExpanded: true,
                          icon: Icon(Icons.keyboard_arrow_down,
                              color: Constants.ctaColorLight),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: Tone.fg(Colors.black87),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'all',
                              child: Text(kindInfo != null
                                  ? 'All ${kindInfo.$3}'
                                  : 'All Devices'),
                            ),
                            ...deviceList.map((device) => DropdownMenuItem(
                                  value: device.deviceId,
                                  child: Text(
                                      '${device.name} (${device.deviceId}) - ${device.deviceType}'),
                                )),
                          ],
                          onChanged: (value) {
                            setDialogState(() {
                              selectedDevice = value!;
                            });
                          },
                        ),
                      ),
                    ),
                  SizedBox(height: 16),

                  // Metric Selection
                  Text(
                    'Performance Metrics',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.black87),
                    ),
                  ),
                  SizedBox(height: 8),
                  _ReportFormSurface(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: Tone.bg(Colors.grey.shade300)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isDense: isPhoneLayout(context),
                        value: selectedMetric,
                        isExpanded: true,
                        icon: Icon(Icons.keyboard_arrow_down,
                            color: Constants.ctaColorLight),
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: Tone.fg(Colors.black87),
                        ),
                        items: [
                          if (deviceType == 'device3') ...[
                            DropdownMenuItem(
                                value: 'harvest',
                                child: Text('Harvest cycles')),
                            DropdownMenuItem(
                                value: 'water', child: Text('Water level')),
                            DropdownMenuItem(
                                value: 'amps', child: Text('Current draw')),
                          ],
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('All Metrics'),
                          ),
                          DropdownMenuItem(
                            value: 'temperature',
                            child: Text('Temperature Only'),
                          ),
                          if (!isIceReport)
                            DropdownMenuItem(
                              value: 'pressure',
                              child: Text('Pressure Only'),
                            ),
                          if (!isIceReport)
                            DropdownMenuItem(
                              value: 'power',
                              child: Text('Power Consumption'),
                            ),
                          if (!isIceReport)
                            DropdownMenuItem(
                              value: 'uptime',
                              child: Text('Uptime Statistics'),
                            ),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedMetric = value!;
                          });
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: 16),

                  // Options
                  Text(
                    'Report Options',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.black87),
                    ),
                  ),
                  SizedBox(height: 8),
                  _ReportOptionSurface(
                      child: CheckboxListTile(
                    title: Text(
                      'Include Charts & Graphs',
                      style: GoogleFonts.inter(fontSize: 14),
                    ),
                    value: includeCharts,
                    onChanged: (value) {
                      setDialogState(() {
                        includeCharts = value!;
                      });
                    },
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  )),
                  _ReportOptionSurface(
                      child: CheckboxListTile(
                    title: Text(
                      'Include Raw Data',
                      style: GoogleFonts.inter(fontSize: 14),
                    ),
                    value: includeRawData,
                    onChanged: (value) {
                      setDialogState(() {
                        includeRawData = value!;
                      });
                    },
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  )),
                  SizedBox(height: 24),

                  // Footer buttons
                  MobileFormRow(
                    children: [
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor:
                                Tone.bg(Colors.grey).withValues(alpha: 0.1),
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  isPhoneLayout(context) ? 32 : 8),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Tone.fg(Colors.black87),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: Constants.ctaColorLight,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  isPhoneLayout(context) ? 32 : 8),
                            ),
                          ),
                          onPressed: deviceList.isEmpty
                              ? null
                              : () async {
                                  if (companyId != widget.companyId) {
                                    Navigator.pop(context);
                                    return;
                                  }
                                  Navigator.pop(context);
                                  setState(() {
                                    isGenerating = true;
                                    selectedReportType = kind;
                                  });

                                  try {
                                    // Fetch real device data
                                    await _generateDevicePerformanceReport(
                                      companyId: companyId,
                                      selectedDevice: selectedDevice,
                                      selectedMetric: selectedMetric,
                                      includeCharts: includeCharts,
                                      includeRawData: includeRawData,
                                      deviceList: deviceList,
                                      reportKind: kind,
                                    );
                                    if (mounted)
                                      _showPDFPreviewDialog(
                                          title, pdfTypeFor(kind));
                                  } catch (e) {
                                    if (mounted)
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(
                                              SnackBar(content: Text('$e')));
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        isGenerating = false;
                                      });
                                    }
                                  }
                                },
                          child: Text(
                            'Generate Report',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Tone.fg(Colors.white),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showTemperatureAnalyticsDialog() async {
    String selectedDevice = 'all';
    String temperatureRange = 'all';
    bool includeAnomalies = true;
    List<DeviceModel3> deviceList = [];
    bool isLoadingDevices = true;
    DateTime startDate = DateTime.now().subtract(Duration(days: 7));
    DateTime endDate = DateTime.now();

    // Fetch devices
    try {
      deviceList =
          await DevicePerformanceApiService.getDevices(widget.companyId);
      isLoadingDevices = false;
    } catch (e) {
      isLoadingDevices = false;
    }

    showMobileDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return MobileDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: Tone.bg(Colors.white),
            child: Container(
              padding: EdgeInsets.all(24),
              constraints: BoxConstraints(maxWidth: 600),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.white),
                borderRadius: BorderRadius.circular(16),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Tone.bg(Color(0xFFE94B3C))
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            FontAwesomeIcons.temperatureHalf,
                            color: Tone.fg(Color(0xFFE94B3C)),
                            size: 24,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Temperature Analytics Report',
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Tone.fg(Colors.black87),
                                ),
                              ),
                              Text(
                                'Configure temperature analysis',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: Tone.fg(Colors.black54),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(CupertinoIcons.xmark, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    SizedBox(height: 24),

                    // Device Selection
                    Text(
                      'Select Device',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.black87),
                      ),
                    ),
                    SizedBox(height: 8),
                    _ReportFormSurface(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: Tone.bg(Colors.grey.shade300)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: isLoadingDevices
                          ? Center(child: CircularProgressIndicator())
                          : DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isDense: isPhoneLayout(context),
                                value: selectedDevice,
                                isExpanded: true,
                                icon: Icon(Icons.keyboard_arrow_down,
                                    color: Constants.ctaColorLight),
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: Tone.fg(Colors.black87),
                                ),
                                items: [
                                  DropdownMenuItem(
                                      value: 'all', child: Text('All Devices')),
                                  ...deviceList
                                      .map((device) => DropdownMenuItem(
                                            value: device.deviceId,
                                            child: Text(
                                                '${device.name} (${device.deviceId})'),
                                          )),
                                ],
                                onChanged: (value) {
                                  setDialogState(() {
                                    selectedDevice = value!;
                                  });
                                },
                              ),
                            ),
                    ),
                    SizedBox(height: 16),

                    // Date Range Selection
                    Text(
                      'Date Range',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.black87),
                      ),
                    ),
                    SizedBox(height: 8),
                    MobileFormRow(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: startDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now(),
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  startDate = picked;
                                });
                              }
                            },
                            child: _ReportFormSurface(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: Tone.bg(Colors.grey.shade300)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  if (!isPhoneLayout(context))
                                    Icon(Icons.calendar_today,
                                        size: 16,
                                        color: Constants.ctaColorLight),
                                  if (!isPhoneLayout(context))
                                    SizedBox(width: 8),
                                  Text(
                                    DateFormat('MMM dd, yyyy')
                                        .format(startDate),
                                    style: GoogleFonts.inter(fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('to', style: GoogleFonts.inter()),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: endDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now(),
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  endDate = picked;
                                });
                              }
                            },
                            child: _ReportFormSurface(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: Tone.bg(Colors.grey.shade300)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  if (!isPhoneLayout(context))
                                    Icon(Icons.calendar_today,
                                        size: 16,
                                        color: Constants.ctaColorLight),
                                  if (!isPhoneLayout(context))
                                    SizedBox(width: 8),
                                  Text(
                                    DateFormat('MMM dd, yyyy').format(endDate),
                                    style: GoogleFonts.inter(fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),

                    // Temperature Range
                    Text(
                      'Temperature Range',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.black87),
                      ),
                    ),
                    SizedBox(height: 8),
                    _ReportFormSurface(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        border:
                            Border.all(color: Tone.bg(Colors.grey.shade300)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isDense: isPhoneLayout(context),
                          value: temperatureRange,
                          isExpanded: true,
                          icon: Icon(Icons.keyboard_arrow_down,
                              color: Constants.ctaColorLight),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: Tone.fg(Colors.black87),
                          ),
                          items: [
                            DropdownMenuItem(
                                value: 'all', child: Text('All Temperatures')),
                            DropdownMenuItem(
                                value: 'normal',
                                child: Text('Normal Range Only')),
                            DropdownMenuItem(
                                value: 'high', child: Text('Above Threshold')),
                            DropdownMenuItem(
                                value: 'low', child: Text('Below Threshold')),
                          ],
                          onChanged: (value) {
                            setDialogState(() {
                              temperatureRange = value!;
                            });
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: 16),

                    // Options
                    _ReportOptionSurface(
                        child: CheckboxListTile(
                      title: Text(
                        'Highlight Temperature Anomalies',
                        style: GoogleFonts.inter(fontSize: 14),
                      ),
                      value: includeAnomalies,
                      onChanged: (value) {
                        setDialogState(() {
                          includeAnomalies = value!;
                        });
                      },
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                    )),
                    SizedBox(height: 24),

                    // Footer buttons
                    MobileFormRow(
                      children: [
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.1),
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    isPhoneLayout(context) ? 32 : 8),
                              ),
                            ),
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Tone.fg(Colors.black87),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: Constants.ctaColorLight,
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    isPhoneLayout(context) ? 32 : 8),
                              ),
                            ),
                            onPressed: deviceList.isEmpty
                                ? null
                                : () async {
                                    Navigator.pop(context);
                                    setState(() {
                                      isGenerating = true;
                                      selectedReportType =
                                          'temperature_analytics';
                                    });

                                    final startDateStr = startDate
                                        .toIso8601String()
                                        .split('T')[0];
                                    final endDateStr =
                                        endDate.toIso8601String().split('T')[0];

                                    await _generateTemperatureAnalysisReportWithDates(
                                      selectedDevice: selectedDevice,
                                      deviceList: deviceList,
                                      startDate: startDateStr,
                                      endDate: endDateStr,
                                    );

                                    if (mounted) {
                                      setState(() {
                                        isGenerating = false;
                                      });
                                      _showPDFPreviewDialog(
                                          'Temperature Analysis Report',
                                          'temperature_analysis');
                                    }
                                  },
                            child: Text(
                              'Generate Report',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Tone.fg(Colors.white),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _generateTemperatureAnalysisReportWithDates({
    required String selectedDevice,
    required List<DeviceModel3> deviceList,
    required String startDate,
    required String endDate,
  }) async {
    List<TemperatureAnalysisData> reportData = [];

    if (selectedDevice == 'all') {
      for (var device in deviceList) {
        try {
          final data =
              await TemperatureAnalysisApiService.getTemperatureAnalysis(
            deviceId: device.deviceId,
            deviceName: device.name,
            startDate: startDate,
            endDate: endDate,
          );
          reportData.add(data);
        } catch (e) {}
      }
    } else {
      final device = deviceList.firstWhere(
        (d) => d.deviceId == selectedDevice,
        orElse: () => DeviceModel3(
          id: 0,
          deviceId: selectedDevice,
          name: 'Unknown',
          deviceType: 'Unknown',
          isActive: false,
          isOnline: false,
          isInRepairMode: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          currentStatus: 'Unknown',
          latitude: '0',
          longitude: '0',
        ),
      );
      try {
        final data = await TemperatureAnalysisApiService.getTemperatureAnalysis(
          deviceId: device.deviceId,
          deviceName: device.name,
          startDate: startDate,
          endDate: endDate,
        );
        reportData.add(data);
      } catch (e) {}
    }

    // Store the generated report data
    setState(() {
      _includeReportCharts = true;
      _includeReportSourceData = false;
      lastGeneratedTempReportData = reportData;
      lastGeneratedTempReportDevice = selectedDevice;
      lastGeneratedTempReportStartDate = startDate;
      lastGeneratedTempReportEndDate = endDate;
      lastGeneratedTempReportPeriod = 'Custom Range';
    });
    final snapshot = _currentReportSnapshot('temperature_analysis');
    try {
      await ReportApiService.saveReport(
          reportType: 'temperature_analysis',
          reportName: 'Temperature analysis - $startDate to $endDate',
          businessId: widget.companyId,
          deviceIds: reportData.map((d) => d.deviceId).toList(),
          startDate: startDate,
          endDate: endDate,
          period: 'Custom Range',
          includeCharts: true,
          includeRawData: false,
          reportData: reportMap(snapshot['report_data']),
          generatedBy: Constants.myDisplayname);
      await _loadReportHistory();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('PDF is available, but history could not be saved.')));
    }
  }

  // ==========================================================================
  // GAS CYLINDER REPORTS
  // ==========================================================================

  int _periodDays(String period) => switch (period) {
        'Last 30 Days' => 30,
        'Last 3 Months' => 90,
        'Last 6 Months' => 180,
        'Last Year' => 365,
        _ => 7,
      };

  Future<void> _showGasReportDialog() async {
    final companyId = widget.companyId;
    List<DeviceModel3> cylinders = [];
    String? loadError;
    try {
      cylinders = (await DevicePerformanceApiService.getDevices(companyId))
          .where((d) => isGasCylinderType(d.deviceType))
          .toList();
    } catch (e) {
      loadError = 'Gas cylinders could not be loaded: $e';
    }
    if (!mounted || companyId != widget.companyId) return;
    if (loadError == null && cylinders.isEmpty) {
      showMobileDialog(
        context: context,
        builder: (dialogContext) => MobileDialog(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const AppEmptyState(
                title: 'No gas cylinders linked',
                message:
                    'Add a gas scale from Equipment to start recording gas use. Gas reports will appear here once it reports.',
              ),
              const SizedBox(height: 12),
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Close')),
            ]),
          ),
        ),
      );
      return;
    }
    String selected = 'all';
    String period = selectedPeriod;
    bool working = false;
    String? error = loadError;
    showMobileDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Widget field(String label, Widget child) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Tone.fg(Colors.black87))),
                      const SizedBox(height: 8),
                      _ReportFormSurface(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          border:
                              Border.all(color: Tone.bg(Colors.grey.shade300)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(child: child),
                      ),
                    ]),
              );
          return MobileDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            backgroundColor: Tone.bg(Colors.white),
            child: Container(
              padding: const EdgeInsets.all(24),
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8833A).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(FontAwesomeIcons.fireFlameSimple,
                          color: Color(0xFFE8833A), size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Gas cylinders report',
                                style: GoogleFonts.inter(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Tone.fg(Colors.black87))),
                            Text(
                                'Gas used per day, cost, refills and gas remaining',
                                style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: Tone.fg(Colors.black54))),
                          ]),
                    ),
                    IconButton(
                      icon: const Icon(CupertinoIcons.xmark, size: 20),
                      onPressed:
                          working ? null : () => Navigator.pop(dialogContext),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  field(
                    'Cylinder',
                    DropdownButton<String>(
                      key: const ValueKey('gas-report-cylinder'),
                      isDense: isPhoneLayout(dialogContext),
                      isExpanded: true,
                      value: selected,
                      items: [
                        DropdownMenuItem(
                            value: 'all',
                            child: Text(
                                'All gas cylinders (${cylinders.length})')),
                        for (final c in cylinders)
                          DropdownMenuItem(
                              value: c.deviceId,
                              child: Text('${c.name} · ${c.deviceId}',
                                  overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: working
                          ? null
                          : (v) => setDialogState(() => selected = v ?? 'all'),
                    ),
                  ),
                  field(
                    'Period',
                    DropdownButton<String>(
                      key: const ValueKey('gas-report-period'),
                      isDense: isPhoneLayout(dialogContext),
                      isExpanded: true,
                      value: period,
                      items: [
                        for (final p in periods)
                          DropdownMenuItem(value: p, child: Text(p)),
                      ],
                      onChanged: working
                          ? null
                          : (v) => setDialogState(() => period = v ?? period),
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(error!,
                          style: GoogleFonts.inter(
                              fontSize: 12, color: Tone.fg(Colors.red))),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const ValueKey('gas-report-generate'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Constants.ctaColorLight,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(32)),
                      ),
                      icon: working
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.picture_as_pdf_outlined),
                      label:
                          Text(working ? 'Preparing report…' : 'Generate PDF'),
                      onPressed: working || cylinders.isEmpty
                          ? null
                          : () async {
                              setDialogState(() {
                                working = true;
                                error = null;
                              });
                              try {
                                await _generateGasReport(
                                    selected == 'all'
                                        ? cylinders
                                        : cylinders
                                            .where(
                                                (c) => c.deviceId == selected)
                                            .toList(),
                                    period);
                                if (dialogContext.mounted) {
                                  Navigator.pop(dialogContext);
                                }
                              } catch (e) {
                                setDialogState(() {
                                  working = false;
                                  error = e
                                      .toString()
                                      .replaceFirst('Exception: ', '');
                                });
                              }
                            },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Loads each cylinder's readings, builds one PDF and saves the report
  /// (with the shared gas data) to history.
  Future<void> _generateGasReport(
      List<DeviceModel3> cylinders, String period) async {
    final companyId = widget.companyId;
    final days = _periodDays(period);
    final end = DateTime.now();
    final payloads = <Map<String, dynamic>>[];
    final failed = <String>[];
    for (final c in cylinders) {
      try {
        final r = await GasApi.load(
            deviceId: c.id, demoKey: c.deviceId, days: days + 2);
        payloads.add(gasReportPayload(
            deviceId: c.deviceId,
            deviceName: c.name,
            spec: r.data.spec,
            pricePerKg: r.data.pricePerKg,
            readings: r.data.readings,
            rangeDays: days,
            now: end));
      } catch (_) {
        failed.add(c.name);
      }
    }
    if (payloads.isEmpty) {
      throw Exception(
          'Gas readings could not be loaded. Check your connection and retry.');
    }
    if (!mounted || companyId != widget.companyId) return;
    final inputs = [
      for (final p in payloads)
        gasInputFromPayload(p, rangeDays: days, end: end)
    ];
    final bytes = await buildGasCylindersPdf(inputs, now: end);
    final stamp = DateFormat('yyyyMMdd').format(end);
    await deliverGasPdf(bytes, 'gas-cylinders-report-$stamp.pdf');
    final startDay = DateTime(end.year, end.month, end.day)
        .subtract(Duration(days: days - 1));
    final fmt = DateFormat('yyyy-MM-dd');
    try {
      await ReportApiService.saveReport(
        reportType: 'gas_consumption',
        reportName:
            'Gas cylinders report - ${DateFormat('yyyy-MM-dd HH:mm').format(end)}',
        businessId: companyId,
        deviceIds: [for (final p in payloads) p['device_id'].toString()],
        startDate: fmt.format(startDay),
        endDate: fmt.format(end),
        period: period,
        includeCharts: true,
        includeRawData: false,
        reportData: {
          'summary': {'report_kind': 'gas_consumption', 'period': period},
          'gas_report': {
            'version': 1,
            'start': fmt.format(startDay),
            'end': fmt.format(end),
            'cylinders': payloads,
          },
        },
        generatedBy: Constants.myDisplayname.isNotEmpty
            ? Constants.myDisplayname
            : 'User',
      );
      if (mounted && companyId == widget.companyId) _loadReportHistory();
    } catch (_) {
      // The PDF was delivered; history is best effort.
    }
    if (failed.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Not included (readings could not be loaded): ${failed.join(', ')}'),
      ));
    }
  }

  /// Re-opens a saved gas report (made here or on the website) from the gas
  /// data stored with it, for its original period.
  Future<void> _openSavedGasReport(Map<String, dynamic> reportData) async {
    final data = reportData['report_data'];
    final gas = data is Map ? data['gas_report'] : null;
    final cylinders = gas is Map ? gas['cylinders'] : null;
    if (gas is! Map || cylinders is! List || cylinders.isEmpty) {
      throw Exception('This gas report has no saved readings to rebuild it.');
    }
    final start = DateTime.tryParse(gas['start']?.toString() ?? '');
    final endDay = DateTime.tryParse(gas['end']?.toString() ?? '');
    if (start == null || endDay == null) {
      throw Exception('This gas report has no saved period.');
    }
    final end = DateTime(endDay.year, endDay.month, endDay.day, 23, 59, 59);
    final days = endDay.difference(start).inDays + 1;
    final inputs = [
      for (final c in cylinders)
        if (c is Map)
          gasInputFromPayload(Map<String, dynamic>.from(c),
              rangeDays: days, end: end)
    ];
    final bytes = await buildGasCylindersPdf(inputs, now: end);
    await deliverGasPdf(bytes,
        'gas-cylinders-report-${DateFormat('yyyyMMdd').format(endDay)}.pdf');
  }

  void _showAlertsSummaryDialog() {
    _showGenericReportDialog(
      'Alerts Summary Report',
      'Configure alert filters',
      FontAwesomeIcons.bellConcierge,
      Tone.auto(Color(0xFFF5A623)),
      'alerts_summary',
      [
        {
          'label': 'Alert Severity',
          'options': ['All Severities']
        },
        {
          'label': 'Alert Type',
          'options': ['All Types']
        },
      ],
    );
  }

  void _showMaintenanceHistoryDialog() {
    _showGenericReportDialog(
      'Maintenance History Report',
      'Configure maintenance records',
      FontAwesomeIcons.screwdriverWrench,
      Tone.auto(Color(0xFF7B68EE)),
      'maintenance_report', // Changed from 'maintenance_history' to 'maintenance_report'
      [
        {
          'label': 'Maintenance Type',
          'options': ['All Types', 'Preventive', 'Corrective', 'Emergency']
        },
        {
          'label': 'Status',
          'options': ['All Status']
        },
      ],
    );
  }

  void _showEnergyConsumptionDialog() =>
      _showDevicePerformanceDialog(initialMetric: 'power');

  void _showComplianceReportDialog() => _showAlertsSummaryDialog();

  void _showGenericReportDialog(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    String reportId,
    List<Map<String, dynamic>> dropdowns,
  ) {
    Map<String, String> selectedValues = {};
    for (var dropdown in dropdowns) {
      selectedValues[dropdown['label']] = dropdown['options'][0];
    }

    showMobileDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return MobileDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: Tone.bg(Colors.white),
            child: Container(
              padding: EdgeInsets.all(24),
              constraints: BoxConstraints(maxWidth: 600),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.white),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(icon, color: color, size: 24),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Tone.fg(Colors.black87),
                              ),
                            ),
                            Text(
                              subtitle,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Tone.fg(Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(CupertinoIcons.xmark, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  SizedBox(height: 24),

                  // Dynamic Dropdowns
                  ...dropdowns.map((dropdown) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dropdown['label'],
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Tone.fg(Colors.black87),
                          ),
                        ),
                        SizedBox(height: 8),
                        _ReportFormSurface(
                          padding:
                              EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: Tone.bg(Colors.grey.shade300)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isDense: isPhoneLayout(context),
                              value: selectedValues[dropdown['label']],
                              isExpanded: true,
                              icon: Icon(Icons.keyboard_arrow_down,
                                  color: Constants.ctaColorLight),
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Tone.fg(Colors.black87),
                              ),
                              items: (dropdown['options'] as List<String>)
                                  .map((option) => DropdownMenuItem(
                                        value: option,
                                        child: Text(option),
                                      ))
                                  .toList(),
                              onChanged: (value) {
                                setDialogState(() {
                                  selectedValues[dropdown['label']] = value!;
                                });
                              },
                            ),
                          ),
                        ),
                        SizedBox(height: 16),
                      ],
                    );
                  }).toList(),

                  SizedBox(height: 8),

                  // Footer buttons
                  MobileFormRow(
                    children: [
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor:
                                Tone.bg(Colors.grey).withValues(alpha: 0.1),
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  isPhoneLayout(context) ? 32 : 8),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Tone.fg(Colors.black87),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: Constants.ctaColorLight,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  isPhoneLayout(context) ? 32 : 8),
                            ),
                          ),
                          onPressed: () async {
                            Navigator.pop(context);
                            setState(() {
                              isGenerating = true;
                              selectedReportType = reportId;
                            });

                            // Generate the appropriate report based on reportId
                            if (reportId == 'alerts_summary') {
                              try {
                                await _generateAlertsSummaryReport(
                                    selectedPeriod: selectedPeriod);
                                if (mounted)
                                  _showPDFPreviewDialog(title, reportId);
                              } catch (_) {
                                if (mounted)
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(const SnackBar(
                                          content: Text(
                                              'Could not load alert data. Please retry.')));
                              } finally {
                                if (mounted)
                                  setState(() => isGenerating = false);
                              }
                            } else if (reportId == 'maintenance_report') {
                              try {
                                await _generateMaintenanceReport(
                                    selectedPeriod: selectedPeriod);
                                if (mounted)
                                  _showPDFPreviewDialog(title, reportId);
                              } catch (_) {
                                if (mounted)
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(const SnackBar(
                                          content: Text(
                                              'Unable to generate maintenance report. Please retry.')));
                              } finally {
                                if (mounted)
                                  setState(() => isGenerating = false);
                              }
                            } else {
                              if (mounted) {
                                setState(() => isGenerating = false);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Choose a supported report type.')));
                              }
                            }
                          },
                          child: Text(
                            'Generate Report',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Tone.fg(Colors.white),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showScheduledReportsDialog() {
    showMobileDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          int totalPages = (scheduledReports.length / itemsPerPage).ceil();
          int startIndex = currentPage * itemsPerPage;
          int endIndex = (startIndex + itemsPerPage < scheduledReports.length)
              ? startIndex + itemsPerPage
              : scheduledReports.length;
          List<ScheduledReport> currentPageReports =
              scheduledReports.sublist(startIndex, endIndex);

          return MobileDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: Tone.bg(Colors.white),
            child: Container(
              padding: EdgeInsets.all(24),
              constraints: BoxConstraints(maxWidth: 800, maxHeight: 700),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.white),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  Tone.bg(Colors.purple).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              CupertinoIcons.time,
                              color: Tone.fg(Colors.purple),
                              size: 24,
                            ),
                          ),
                          SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Scheduled Reports',
                                style: GoogleFonts.inter(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: Tone.fg(Colors.black87),
                                ),
                              ),
                              Text(
                                '${scheduledReports.length} total schedules',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: Tone.fg(Colors.black54),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(CupertinoIcons.xmark, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  SizedBox(height: 24),

                  // Report List
                  Expanded(
                    child: ListView.builder(
                      itemCount: currentPageReports.length,
                      itemBuilder: (context, index) {
                        final report = currentPageReports[index];
                        return Container(
                          margin: EdgeInsets.only(bottom: 12),
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Tone.bg(Colors.grey).withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              // Icon
                              Container(
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: report.color.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  report.icon,
                                  color: report.color,
                                  size: 20,
                                ),
                              ),
                              SizedBox(width: 16),

                              // Report Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            report.name,
                                            style: GoogleFonts.inter(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Tone.fg(Colors.black87),
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: report.isActive
                                                ? Tone.bg(Colors.green)
                                                    .withValues(alpha: 0.1)
                                                : Tone.bg(Colors.grey)
                                                    .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            report.isActive
                                                ? 'Active'
                                                : 'Inactive',
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: report.isActive
                                                  ? Tone.fg(Colors.green)
                                                  : Tone.fg(Colors.grey),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.clock,
                                          size: 12,
                                          color: Tone.fg(Colors.black54),
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          report.frequency,
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: Tone.fg(Colors.black54),
                                          ),
                                        ),
                                        SizedBox(width: 16),
                                        Icon(
                                          CupertinoIcons.arrow_right_circle,
                                          size: 12,
                                          color: Tone.fg(Colors.black54),
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          report.nextRun,
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: Tone.fg(Colors.black54),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.doc,
                                          size: 12,
                                          color: Tone.fg(Colors.black54),
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Format: ${report.format}',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: Tone.fg(Colors.black54),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              // Actions
                              Row(
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      CupertinoIcons.pencil,
                                      size: 18,
                                      color: Tone.fg(Colors.blue),
                                    ),
                                    onPressed: () {},
                                    tooltip: 'Edit',
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      CupertinoIcons.trash,
                                      size: 18,
                                      color: Tone.fg(Colors.red),
                                    ),
                                    onPressed: () {},
                                    tooltip: 'Delete',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Pagination
                  if (totalPages > 1) ...[
                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Showing ${startIndex + 1}-$endIndex of ${scheduledReports.length}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Tone.fg(Colors.black54),
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                CupertinoIcons.chevron_left,
                                size: 18,
                              ),
                              onPressed: currentPage > 0
                                  ? () {
                                      setDialogState(() {
                                        currentPage--;
                                      });
                                    }
                                  : null,
                            ),
                            ...List.generate(totalPages, (index) {
                              return GestureDetector(
                                onTap: () {
                                  setDialogState(() {
                                    currentPage = index;
                                  });
                                },
                                child: Container(
                                  margin: EdgeInsets.symmetric(horizontal: 4),
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: currentPage == index
                                        ? Constants.ctaColorLight
                                        : Tone.bg(Colors.grey)
                                            .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${index + 1}',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: currentPage == index
                                          ? Tone.fg(Colors.white)
                                          : Tone.fg(Colors.black54),
                                    ),
                                  ),
                                ),
                              );
                            }),
                            IconButton(
                              icon: Icon(
                                CupertinoIcons.chevron_right,
                                size: 18,
                              ),
                              onPressed: currentPage < totalPages - 1
                                  ? () {
                                      setDialogState(() {
                                        currentPage++;
                                      });
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],

                  // Footer buttons
                  SizedBox(height: 16),
                  MobileFormRow(
                    children: [
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor:
                                Tone.bg(Colors.grey).withValues(alpha: 0.1),
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  isPhoneLayout(context) ? 32 : 8),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            'Close',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Tone.fg(Colors.black87),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: Constants.ctaColorLight,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  isPhoneLayout(context) ? 32 : 8),
                            ),
                          ),
                          onPressed: () {
                            // Add create new schedule logic here
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                CupertinoIcons.add,
                                size: 16,
                                color: Tone.fg(Colors.white),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Create New',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: Tone.fg(Colors.white),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).then((_) {
      // Reset page when dialog closes
      setState(() {
        currentPage = 0;
      });
    });
  }

  bool _showUnavailableReportLibrary() {
    if (!_reportHistoryFailed && !isLoadingReports) return false;
    showMobileDialog(
        context: context,
        builder: (dialogContext) => MobileAlertDialog(
              title: const Text('Report library'),
              content: SizedBox(
                  width: 360,
                  child: isLoadingReports
                      ? const Padding(
                          padding: EdgeInsets.all(32),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Loading reports…'),
                          ]))
                      : AppEmptyState(
                          kind: AppEmptyStateKind.offline,
                          compact: true,
                          title: 'Reports could not be loaded',
                          message:
                              'Check your internet connection and try again.',
                          actionLabel: 'Try again',
                          onAction: () {
                            Navigator.of(dialogContext).pop();
                            _loadReportHistory();
                          })),
            ));
    return true;
  }

  void _showDownloadsDialog() => _showReportLibraryDialog('All reports');

  void _showGeneratedReportsDialog() =>
      _showReportLibraryDialog('Generated reports');

  /// Every saved report, grouped by type, with a type filter. Updates while
  /// open when the history reloads (retry, delete, new report).
  void _showReportLibraryDialog(String title) {
    String? filter; // a saved report type id, or null for all types
    const preview = 5;
    showMobileDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => ValueListenableBuilder<int>(
          valueListenable: _historyRevision,
          builder: (dialogContext, _, __) {
            final phone = isPhoneLayout(dialogContext);
            final groups = groupSavedReports(downloadedReports);
            if (filter != null && !groups.any((g) => g.id == filter)) {
              filter = null;
            }
            final shown = filter == null
                ? groups
                : groups.where((g) => g.id == filter).toList();
            Widget row(dynamic r) => phone
                ? _phoneRecentReportRow(dialogContext, r)
                : _buildModernReportItem(r);
            Widget chip(String label, String? id) => Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 8),
                  child: ChoiceChip(
                    key: ValueKey('report-library-filter-${id ?? 'all'}'),
                    label: Text(label),
                    selected: filter == id,
                    onSelected: (_) => setDialogState(() => filter = id),
                  ),
                );
            final Widget body;
            if (isLoadingReports && downloadedReports.isEmpty) {
              body = const Center(child: CircularProgressIndicator());
            } else if (_reportHistoryFailed) {
              body = SingleChildScrollView(child: _buildReportHistoryError());
            } else if (downloadedReports.isEmpty) {
              body = const SingleChildScrollView(
                child: AppEmptyState(
                  kind: AppEmptyStateKind.records,
                  compact: true,
                  title: 'No reports generated yet',
                  message: 'Reports you create appear here, grouped by type.',
                ),
              );
            } else {
              body = ListView(children: [
                for (final g in shown) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                    child: Row(children: [
                      Expanded(
                        child: Text(g.title,
                            style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Tone.fg(const Color(0xFF1E293B)))),
                      ),
                      Text(
                          '${g.reports.length} ${g.reports.length == 1 ? 'report' : 'reports'}',
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Tone.fg(const Color(0xFF64748B)))),
                    ]),
                  ),
                  for (final entry in (filter == null
                          ? g.reports.take(preview).toList()
                          : g.reports)
                      .asMap()
                      .entries) ...[
                    if (entry.key > 0)
                      Divider(
                          height: 1, color: Tone.bg(const Color(0xFFE2E8F0))),
                    row(entry.value),
                  ],
                  if (filter == null && g.reports.length > preview)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setDialogState(() => filter = g.id),
                        child: Text('Show all ${g.reports.length}'),
                      ),
                    ),
                ],
              ]);
            }
            return MobileDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              backgroundColor: Tone.bg(Colors.white),
              child: Container(
                padding: const EdgeInsets.all(20),
                constraints: BoxConstraints(
                    maxWidth: 900,
                    maxHeight: MediaQuery.of(dialogContext).size.height * .85),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: GoogleFonts.inter(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Tone.fg(Colors.black87))),
                              Text(
                                  '${downloadedReports.length} saved reports, grouped by type',
                                  style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: Tone.fg(Colors.black54))),
                            ]),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(CupertinoIcons.xmark, size: 20),
                        onPressed: () => Navigator.pop(dialogContext),
                      ),
                    ]),
                    if (groups.length > 1) ...[
                      const SizedBox(height: 12),
                      Wrap(children: [
                        chip('All (${downloadedReports.length})', null),
                        for (final g in groups)
                          chip('${g.title} (${g.reports.length})', g.id),
                      ]),
                    ],
                    const SizedBox(height: 4),
                    Flexible(child: body),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showSuccessDialog(String reportName) {
    showMobileDialog(
      context: context,
      builder: (context) => MobileDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        backgroundColor: Tone.bg(Colors.white),
        child: Container(
          padding: EdgeInsets.all(24),
          constraints: BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.green).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle,
                  color: Tone.fg(Colors.green),
                  size: 48,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Report Generated',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.black87),
                ),
              ),
              SizedBox(height: 8),
              Text(
                '$reportName has been generated successfully.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Tone.fg(Colors.black54),
                ),
              ),
              SizedBox(height: 24),
              MobileFormRow(
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor:
                            Tone.bg(Colors.grey).withValues(alpha: 0.1),
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              isPhoneLayout(context) ? 32 : 8),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Close',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: Tone.fg(Colors.black87),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: Tone.bg(Colors.blue),
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              isPhoneLayout(context) ? 32 : 8),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        _showPDFPreviewDialog(reportName);
                      },
                      child: Text(
                        'Preview',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: Tone.fg(Colors.white),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: Constants.ctaColorLight,
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              isPhoneLayout(context) ? 32 : 8),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        _showDownloadDialog(
                          reportName,
                          onGenerate: () =>
                              _generateAndSavePDF('temperature_analysis'),
                        );
                      },
                      child: Text(
                        'Download',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: Tone.fg(Colors.white),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPDFPreviewDialog(String reportName,
      [String? reportType, Map<String, dynamic>? snapshot]) {
    // Build the actual PDF document based on report type
    final pw.Document pdfDoc = snapshot != null
        ? buildModernReportPdf(snapshot)
        : _buildPDFDocumentForType(reportType ?? 'device_performance');

    showMobileDialog(
      context: context,
      builder: (context) {
        return MobileDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Tone.bg(Colors.white),
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.9,
            decoration: BoxDecoration(
              color: Tone.bg(Colors.white),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.white),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                    border: Border(
                      bottom: BorderSide(
                        color: Tone.bg(Colors.grey).withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.doc_text_fill,
                        color: Constants.ctaColorLight,
                        size: 24,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reportName,
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Tone.fg(Colors.black87),
                              ),
                            ),
                            Text(
                              'PDF Preview',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Tone.fg(Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Download button
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          backgroundColor: Constants.ctaColorLight,
                          padding:
                              EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                isPhoneLayout(context) ? 32 : 8),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _showDownloadDialog(
                            reportName,
                            onGenerate: () => _generateAndSavePDF(
                                reportType ?? 'device_performance',
                                snapshot: snapshot),
                          );
                        },
                        icon: Icon(CupertinoIcons.cloud_download,
                            size: 16, color: Tone.fg(Colors.white)),
                        label: Text(
                          'Download',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Tone.fg(Colors.white),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      IconButton(
                        icon: Icon(CupertinoIcons.xmark, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                // Real PDF Preview using printing package
                Expanded(
                  child: PdfPreview(
                    build: (format) => pdfDoc.save(),
                    canChangeOrientation: false,
                    canChangePageFormat: false,
                    canDebug: false,
                    pdfFileName:
                        '${reportType ?? "report"}_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPageContent(int pageNumber, double zoomLevel, String reportName,
      [String? reportType]) {
    // Alerts Summary Report pages
    if (reportType == 'alerts_summary') {
      if (lastGeneratedAlertsReportData == null) {
        return _buildPlaceholderContent(pageNumber, zoomLevel);
      }

      switch (pageNumber) {
        case 1:
          return _buildAlertsSummaryOverviewPage(zoomLevel);
        case 2:
          return _buildAlertsBySeverityPage(zoomLevel);
        case 3:
          return _buildAlertsByDevicePage(zoomLevel);
        case 4:
          return _buildAlertsTrendsPage(zoomLevel);
        case 5:
          return _buildActiveAlertsPage(zoomLevel);
        default:
          return _buildPlaceholderContent(pageNumber, zoomLevel);
      }
    }

    // Temperature Analysis Report pages
    if (reportType == 'temperature_analysis') {
      if (lastGeneratedTempReportData == null ||
          lastGeneratedTempReportData!.isEmpty) {
        return _buildPlaceholderContent(pageNumber, zoomLevel);
      }

      switch (pageNumber) {
        case 1:
          return _buildTempAnalysisSummaryPage(zoomLevel);
        case 2:
          return _buildTempSensorComparisonPage(zoomLevel);
        case 3:
          return _buildTempDailyTrendsPage(zoomLevel);
        case 4:
          return _buildTempDistributionPage(zoomLevel);
        case 5:
          return _buildTempViolationsPage(zoomLevel);
        case 6:
          return _buildTempRangeAnalysisPage(zoomLevel);
        case 7:
          return _buildTempDetailedStatsPage(zoomLevel);
        case 8:
          return _buildTempRecommendationsPage(zoomLevel);
        default:
          return _buildPlaceholderContent(pageNumber, zoomLevel);
      }
    }

    // Maintenance Report pages
    if (reportType == 'maintenance_report') {
      if (lastGeneratedMaintenanceReportData == null) {
        return _buildPlaceholderContent(pageNumber, zoomLevel);
      }

      switch (pageNumber) {
        case 1:
          return _buildMaintenanceSummaryPage(zoomLevel);
        case 2:
          return _buildMaintenanceByTypePage(zoomLevel);
        case 3:
          return _buildMaintenanceByDevicePage(zoomLevel);
        case 4:
          return _buildMaintenanceCostAnalysisPage(zoomLevel);
        case 5:
          return _buildMaintenanceTrendsPage(zoomLevel);
        case 6:
          return _buildRecentCompletedMaintenancePage(zoomLevel);
        case 7:
          return _buildUpcomingMaintenancePage(zoomLevel);
        case 8:
          return _buildOverdueMaintenancePage(zoomLevel);
        default:
          return _buildPlaceholderContent(pageNumber, zoomLevel);
      }
    }

    // Device Performance Report pages (default)
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(pageNumber, zoomLevel);
    }

    switch (pageNumber) {
      case 1:
        return _buildExecutiveSummaryPage(zoomLevel);
      case 2:
        return _buildDetailedMetricsTablePage(zoomLevel);
      case 3:
        return _buildTemperatureAnalyticsPage(zoomLevel);
      case 4:
        return _buildPowerConsumptionPage(zoomLevel);
      case 5:
        return _buildOperationalMetricsPage(zoomLevel);
      case 6:
        return _buildDeviceComparisonPage(zoomLevel);
      case 7:
        return _buildHealthScorePage(zoomLevel);
      case 8:
        return _buildDailyAveragesPage(zoomLevel);
      case 9:
        return _buildDailyTrendsChartsPage(zoomLevel);
      case 10:
        return _buildRecommendationsPage(zoomLevel);
      default:
        return _buildPlaceholderContent(pageNumber, zoomLevel);
    }
  }

  Widget _buildExecutiveSummaryPage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(1, zoomLevel);
    }

    // Calculate comprehensive statistics
    final avgTemp = lastGeneratedReportData!
            .map((d) => d.avgTemperature)
            .reduce((a, b) => a + b) /
        lastGeneratedReportData!.length;
    final avgUptime =
        lastGeneratedReportData!.map((d) => d.uptime).reduce((a, b) => a + b) /
            lastGeneratedReportData!.length;
    final totalPower = lastGeneratedReportData!
        .map((d) => d.powerConsumption)
        .reduce((a, b) => a + b);
    final avgPower = totalPower / lastGeneratedReportData!.length;
    final totalDoors = lastGeneratedReportData!
        .map((d) => d.doorOpenCount)
        .reduce((a, b) => a + b);
    final avgPressure = lastGeneratedReportData!
            .map((d) => d.avgPressure)
            .reduce((a, b) => a + b) /
        lastGeneratedReportData!.length;

    // Best and worst performers
    final bestUptime =
        lastGeneratedReportData!.reduce((a, b) => a.uptime > b.uptime ? a : b);
    final worstUptime =
        lastGeneratedReportData!.reduce((a, b) => a.uptime < b.uptime ? a : b);
    final highestPower = lastGeneratedReportData!
        .reduce((a, b) => a.powerConsumption > b.powerConsumption ? a : b);

    // Health distribution
    final healthCounts = <String, int>{};
    for (var device in lastGeneratedReportData!) {
      healthCounts[device.healthGrade] =
          (healthCounts[device.healthGrade] ?? 0) + 1;
    }
    final healthyDevices = (healthCounts['A'] ?? 0) + (healthCounts['B'] ?? 0);
    final criticalDevices = (healthCounts['D'] ?? 0) + (healthCounts['F'] ?? 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Executive Summary',
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 6 * zoomLevel),
        Text(
          'This comprehensive report analyzes ${lastGeneratedReportData!.length} device${lastGeneratedReportData!.length > 1 ? "s" : ""} over the specified period, providing detailed insights into performance, efficiency, and operational health.',
          style: GoogleFonts.inter(
            fontSize: 9 * zoomLevel,
            color: Tone.fg(Colors.black54),
            height: 1.4,
          ),
        ),

        SizedBox(height: 12 * zoomLevel),

        // Key Findings Box
        Container(
          padding: EdgeInsets.all(10 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.blue).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
            border:
                Border.all(color: Tone.bg(Colors.blue).withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lightbulb_outline,
                      size: 12 * zoomLevel, color: Tone.fg(Colors.blue)),
                  SizedBox(width: 6 * zoomLevel),
                  Text(
                    'Key Findings',
                    style: GoogleFonts.inter(
                      fontSize: 11 * zoomLevel,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.blue.shade700),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6 * zoomLevel),
              _buildFindingItem(
                  'Fleet Health: $healthyDevices/${lastGeneratedReportData!.length} devices in good condition',
                  avgUptime > 85 ? Icons.check_circle : Icons.warning,
                  avgUptime > 85
                      ? Tone.auto(Colors.green)
                      : Tone.auto(Colors.orange),
                  zoomLevel),
              _buildFindingItem(
                  'Average Uptime: ${avgUptime.toStringAsFixed(1)}% ${avgUptime > 90 ? "(Excellent)" : avgUptime > 80 ? "(Good)" : "(Needs Attention)"}',
                  Icons.access_time,
                  avgUptime > 85
                      ? Tone.auto(Colors.green)
                      : Tone.auto(Colors.orange),
                  zoomLevel),
              _buildFindingItem(
                  'Total Power Consumption: ${totalPower.toStringAsFixed(1)} kWh across all devices',
                  Icons.bolt,
                  Tone.auto(Colors.orange),
                  zoomLevel),
              if (criticalDevices > 0)
                _buildFindingItem(
                    '$criticalDevices device${criticalDevices > 1 ? "s" : ""} require immediate attention',
                    Icons.error_outline,
                    Tone.auto(Colors.red),
                    zoomLevel),
            ],
          ),
        ),

        SizedBox(height: 10 * zoomLevel),

        // Performance Metrics Grid
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                  'Devices',
                  '${lastGeneratedReportData!.length}',
                  Icons.devices,
                  Tone.auto(Colors.blue),
                  zoomLevel),
            ),
            SizedBox(width: 8 * zoomLevel),
            Expanded(
              child: _buildMetricCard(
                  'Avg Temp',
                  '${avgTemp.toStringAsFixed(1)}°C',
                  Icons.thermostat,
                  Tone.auto(Colors.cyan),
                  zoomLevel),
            ),
            SizedBox(width: 8 * zoomLevel),
            Expanded(
              child: _buildMetricCard(
                  'Uptime',
                  '${avgUptime.toStringAsFixed(0)}%',
                  Icons.trending_up,
                  Tone.auto(Colors.green),
                  zoomLevel),
            ),
            SizedBox(width: 8 * zoomLevel),
            Expanded(
              child: _buildMetricCard(
                  'Power',
                  '${avgPower.toStringAsFixed(1)}kW',
                  Icons.bolt,
                  Tone.auto(Colors.orange),
                  zoomLevel),
            ),
          ],
        ),

        SizedBox(height: 10 * zoomLevel),

        // Performance Highlights Table
        Container(
          decoration: BoxDecoration(
            border:
                Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(8 * zoomLevel),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.grey).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(4),
                  ),
                ),
                child: Text('Performance Highlights',
                    style: GoogleFonts.inter(
                        fontSize: 10 * zoomLevel, fontWeight: FontWeight.w600)),
              ),
              _buildTableRow(
                  'Best Uptime',
                  bestUptime.deviceName,
                  '${bestUptime.uptime.toStringAsFixed(1)}%',
                  Tone.auto(Colors.green),
                  zoomLevel),
              _buildTableRow(
                  'Lowest Uptime',
                  worstUptime.deviceName,
                  '${worstUptime.uptime.toStringAsFixed(1)}%',
                  Tone.auto(Colors.orange),
                  zoomLevel),
              _buildTableRow(
                  'Highest Power Usage',
                  highestPower.deviceName,
                  '${highestPower.powerConsumption.toStringAsFixed(1)} kWh',
                  Tone.auto(Colors.red),
                  zoomLevel),
              _buildTableRow('Total Door Operations', 'All Devices',
                  '$totalDoors', Tone.auto(Colors.blue), zoomLevel),
            ],
          ),
        ),

        SizedBox(height: 10 * zoomLevel),

        // Quick Recommendations
        Container(
          padding: EdgeInsets.all(8 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.green).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
            border:
                Border.all(color: Tone.bg(Colors.green).withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '💡 Quick Recommendations',
                style: GoogleFonts.inter(
                  fontSize: 10 * zoomLevel,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.green.shade700),
                ),
              ),
              SizedBox(height: 6 * zoomLevel),
              if (avgUptime < 85)
                _buildRecommendationBullet(
                    'Focus on improving uptime for devices below 80%',
                    zoomLevel),
              if (criticalDevices > 0)
                _buildRecommendationBullet(
                    'Schedule immediate maintenance for $criticalDevices critical device${criticalDevices > 1 ? "s" : ""}',
                    zoomLevel),
              if (totalPower > lastGeneratedReportData!.length * 20)
                _buildRecommendationBullet(
                    'Review energy efficiency - power consumption is above normal',
                    zoomLevel),
              _buildRecommendationBullet(
                  'Review detailed analytics on pages 2-7 for specific insights',
                  zoomLevel),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFindingItem(
      String text, IconData icon, Color color, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4 * zoomLevel),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 10 * zoomLevel, color: color),
          SizedBox(width: 6 * zoomLevel),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                  fontSize: 8 * zoomLevel,
                  color: Tone.fg(Colors.black87),
                  height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon,
      Color color, double zoomLevel) {
    return Container(
      padding: EdgeInsets.all(8 * zoomLevel),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16 * zoomLevel, color: color),
          SizedBox(height: 4 * zoomLevel),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: Tone.fg(Colors.black87),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
                fontSize: 7 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(String label, String device, String value, Color color,
      double zoomLevel) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: 8 * zoomLevel, vertical: 6 * zoomLevel),
      decoration: BoxDecoration(
        border: Border(
            bottom:
                BorderSide(color: Tone.bg(Colors.grey).withValues(alpha: 0.2))),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(label,
                style: GoogleFonts.inter(
                    fontSize: 8 * zoomLevel, fontWeight: FontWeight.w500)),
          ),
          Expanded(
            flex: 2,
            child: Text(device,
                style: GoogleFonts.inter(
                    fontSize: 8 * zoomLevel, color: Tone.fg(Colors.black54))),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(value,
                style: GoogleFonts.inter(
                    fontSize: 8 * zoomLevel,
                    fontWeight: FontWeight.w600,
                    color: color)),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationBullet(String text, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.only(bottom: 3 * zoomLevel),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ',
              style: GoogleFonts.inter(
                  fontSize: 8 * zoomLevel,
                  color: Tone.fg(Colors.green.shade700))),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                  fontSize: 8 * zoomLevel, color: Tone.fg(Colors.black87)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedMetricsTablePage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(2, zoomLevel);
    }

    // Calculate statistics
    final totalPower = lastGeneratedReportData!
        .map((d) => d.powerConsumption)
        .reduce((a, b) => a + b);
    final avgUptime =
        lastGeneratedReportData!.map((d) => d.uptime).reduce((a, b) => a + b) /
            lastGeneratedReportData!.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detailed Device Metrics',
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 8 * zoomLevel),

        // Summary stats row
        Row(
          children: [
            Expanded(
              child: Container(
                padding: EdgeInsets.all(6 * zoomLevel),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.blue).withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  children: [
                    Text('${lastGeneratedReportData!.length}',
                        style: GoogleFonts.inter(
                            fontSize: 12 * zoomLevel,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.blue))),
                    Text('Total Devices',
                        style: GoogleFonts.inter(
                            fontSize: 7 * zoomLevel,
                            color: Tone.fg(Colors.black54))),
                  ],
                ),
              ),
            ),
            SizedBox(width: 6 * zoomLevel),
            Expanded(
              child: Container(
                padding: EdgeInsets.all(6 * zoomLevel),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.green).withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  children: [
                    Text('${avgUptime.toStringAsFixed(1)}%',
                        style: GoogleFonts.inter(
                            fontSize: 12 * zoomLevel,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.green))),
                    Text('Avg Uptime',
                        style: GoogleFonts.inter(
                            fontSize: 7 * zoomLevel,
                            color: Tone.fg(Colors.black54))),
                  ],
                ),
              ),
            ),
            SizedBox(width: 6 * zoomLevel),
            Expanded(
              child: Container(
                padding: EdgeInsets.all(6 * zoomLevel),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.orange).withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  children: [
                    Text('${totalPower.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                            fontSize: 12 * zoomLevel,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.orange))),
                    Text('Total kWh',
                        style: GoogleFonts.inter(
                            fontSize: 7 * zoomLevel,
                            color: Tone.fg(Colors.black54))),
                  ],
                ),
              ),
            ),
          ],
        ),

        SizedBox(height: 10 * zoomLevel),

        // Main metrics table
        Container(
          decoration: BoxDecoration(
            border:
                Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              // Table Header
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 6 * zoomLevel, vertical: 6 * zoomLevel),
                decoration: BoxDecoration(
                  color: Constants.ctaColorLight.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(4),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                        flex: 2,
                        child: Text('Device',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600))),
                    Expanded(
                        child: Text('Temp',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Expanded(
                        child: Text('Uptime',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Expanded(
                        child: Text('Power',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Expanded(
                        child: Text('Health',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                  ],
                ),
              ),
              // Table Rows
              ...lastGeneratedReportData!.map((device) => Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 6 * zoomLevel, vertical: 5 * zoomLevel),
                    decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              color:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.1))),
                      color: device.uptime < 80
                          ? Tone.bg(Colors.red).withValues(alpha: 0.02)
                          : null,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            device.deviceName,
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '${device.avgTemperature.toStringAsFixed(1)}°C',
                            style: GoogleFonts.inter(fontSize: 7 * zoomLevel),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: device.uptime > 90
                                  ? Tone.bg(Colors.green).withValues(alpha: 0.1)
                                  : device.uptime > 80
                                      ? Tone.bg(Colors.orange)
                                          .withValues(alpha: 0.1)
                                      : Tone.bg(Colors.red)
                                          .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              '${device.uptime.toStringAsFixed(0)}%',
                              style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                fontWeight: FontWeight.w600,
                                color: device.uptime > 90
                                    ? Tone.fg(Colors.green)
                                    : device.uptime > 80
                                        ? Tone.fg(Colors.orange)
                                        : Tone.fg(Colors.red),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '${device.powerConsumption.toStringAsFixed(1)}',
                            style: GoogleFonts.inter(fontSize: 7 * zoomLevel),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getHealthColor(device.healthGrade)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              device.healthGrade,
                              style: GoogleFonts.inter(
                                  fontSize: 7 * zoomLevel,
                                  fontWeight: FontWeight.w600,
                                  color: _getHealthColor(device.healthGrade)),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),

        SizedBox(height: 10 * zoomLevel),

        // Additional details table
        Container(
          decoration: BoxDecoration(
            border:
                Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(6 * zoomLevel),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.grey).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(4),
                  ),
                ),
                child: Text('Operational Details',
                    style: GoogleFonts.inter(
                        fontSize: 9 * zoomLevel, fontWeight: FontWeight.w600)),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 6 * zoomLevel, vertical: 4 * zoomLevel),
                child: Row(
                  children: [
                    Expanded(
                        flex: 2,
                        child: Text('Device',
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                fontWeight: FontWeight.w600))),
                    Expanded(
                        child: Text('Min T',
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Expanded(
                        child: Text('Max T',
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Expanded(
                        child: Text('Pressure',
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Expanded(
                        child: Text('Doors',
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                  ],
                ),
              ),
              ...lastGeneratedReportData!.map((device) => Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 6 * zoomLevel, vertical: 4 * zoomLevel),
                    decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              color:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.1))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                            flex: 2,
                            child: Text(device.deviceName,
                                style:
                                    GoogleFonts.inter(fontSize: 7 * zoomLevel),
                                overflow: TextOverflow.ellipsis)),
                        Expanded(
                            child: Text(
                                '${device.minTemperature.toStringAsFixed(1)}°',
                                style: GoogleFonts.inter(
                                    fontSize: 7 * zoomLevel,
                                    color: Tone.fg(Colors.blue)),
                                textAlign: TextAlign.center)),
                        Expanded(
                            child: Text(
                                '${device.maxTemperature.toStringAsFixed(1)}°',
                                style: GoogleFonts.inter(
                                    fontSize: 7 * zoomLevel,
                                    color: Tone.fg(Colors.red)),
                                textAlign: TextAlign.center)),
                        Expanded(
                            child: Text(
                                '${device.avgPressure.toStringAsFixed(0)}',
                                style:
                                    GoogleFonts.inter(fontSize: 7 * zoomLevel),
                                textAlign: TextAlign.center)),
                        Expanded(
                            child: Text('${device.doorOpenCount}',
                                style:
                                    GoogleFonts.inter(fontSize: 7 * zoomLevel),
                                textAlign: TextAlign.center)),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTemperatureAnalyticsPage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(3, zoomLevel);
    }

    final minTemp = lastGeneratedReportData!
        .map((d) => d.minTemperature)
        .reduce((a, b) => a < b ? a : b);
    final maxTemp = lastGeneratedReportData!
        .map((d) => d.maxTemperature)
        .reduce((a, b) => a > b ? a : b);
    final avgTemp = lastGeneratedReportData!
            .map((d) => d.avgTemperature)
            .reduce((a, b) => a + b) /
        lastGeneratedReportData!.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Temperature Analytics',
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 12 * zoomLevel),

        // Line Chart
        Container(
          height: 200 * zoomLevel,
          padding: EdgeInsets.all(12 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.blue).withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(4),
            border:
                Border.all(color: Tone.bg(Colors.blue).withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Temperature Trends',
                  style: GoogleFonts.inter(
                      fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600)),
              SizedBox(height: 8 * zoomLevel),
              Expanded(
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(show: true, drawVerticalLine: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30 * zoomLevel,
                          getTitlesWidget: (value, meta) => Text(
                            '${value.toInt()}°C',
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                color: Tone.fg(Colors.black54)),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 20 * zoomLevel,
                          getTitlesWidget: (value, meta) {
                            if (value.toInt() <
                                lastGeneratedReportData!.length) {
                              return Text(
                                'D${value.toInt() + 1}',
                                style: GoogleFonts.inter(
                                    fontSize: 7 * zoomLevel,
                                    color: Tone.fg(Colors.black54)),
                              );
                            }
                            return Text('');
                          },
                        ),
                      ),
                      topTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(
                        show: true,
                        border: Border.all(
                            color:
                                Tone.bg(Colors.grey).withValues(alpha: 0.2))),
                    lineBarsData: [
                      // Average temperature line
                      LineChartBarData(
                        spots: lastGeneratedReportData!
                            .asMap()
                            .entries
                            .map((e) => FlSpot(
                                e.key.toDouble(), e.value.avgTemperature))
                            .toList(),
                        isCurved: true,
                        color: Tone.auto(Colors.blue),
                        barWidth: 2,
                        dotData: FlDotData(show: true),
                        belowBarData: BarAreaData(
                            show: true,
                            color:
                                Tone.auto(Colors.blue).withValues(alpha: 0.1)),
                      ),
                      // Max temperature line
                      LineChartBarData(
                        spots: lastGeneratedReportData!
                            .asMap()
                            .entries
                            .map((e) => FlSpot(
                                e.key.toDouble(), e.value.maxTemperature))
                            .toList(),
                        isCurved: true,
                        color: Tone.auto(Colors.red),
                        barWidth: 1.5,
                        dotData: FlDotData(show: false),
                        dashArray: [5, 5],
                      ),
                      // Min temperature line
                      LineChartBarData(
                        spots: lastGeneratedReportData!
                            .asMap()
                            .entries
                            .map((e) => FlSpot(
                                e.key.toDouble(), e.value.minTemperature))
                            .toList(),
                        isCurved: true,
                        color: Tone.auto(Colors.cyan),
                        barWidth: 1.5,
                        dotData: FlDotData(show: false),
                        dashArray: [5, 5],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 8 * zoomLevel),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem('Avg', Tone.auto(Colors.blue), zoomLevel),
                  SizedBox(width: 12 * zoomLevel),
                  _buildLegendItem('Max', Tone.auto(Colors.red), zoomLevel),
                  SizedBox(width: 12 * zoomLevel),
                  _buildLegendItem('Min', Tone.auto(Colors.cyan), zoomLevel),
                ],
              ),
            ],
          ),
        ),

        SizedBox(height: 12 * zoomLevel),
        Container(
          padding: EdgeInsets.all(10 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.grey).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              _buildMetricRow('Minimum Temperature',
                  '${minTemp.toStringAsFixed(1)}°C', zoomLevel),
              _buildMetricRow('Maximum Temperature',
                  '${maxTemp.toStringAsFixed(1)}°C', zoomLevel),
              _buildMetricRow('Average Temperature',
                  '${avgTemp.toStringAsFixed(1)}°C', zoomLevel),
              _buildMetricRow('Temperature Range',
                  '${(maxTemp - minTemp).toStringAsFixed(1)}°C', zoomLevel),
            ],
          ),
        ),

        SizedBox(height: 12 * zoomLevel),
        Text(
          'Device Temperature Distribution',
          style: GoogleFonts.inter(
            fontSize: 11 * zoomLevel,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 8 * zoomLevel),
        ...lastGeneratedReportData!.map((device) => Padding(
              padding: EdgeInsets.only(bottom: 6 * zoomLevel),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(device.deviceName,
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel)),
                  ),
                  Expanded(
                    flex: 3,
                    child: Stack(
                      children: [
                        Container(
                          height: 12 * zoomLevel,
                          decoration: BoxDecoration(
                            color: Tone.bg(Colors.grey).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor:
                              (device.avgTemperature.abs() / 30).clamp(0, 1),
                          child: Container(
                            height: 12 * zoomLevel,
                            decoration: BoxDecoration(
                              color:
                                  _getTemperatureColor(device.avgTemperature),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8 * zoomLevel),
                  Text('${device.avgTemperature.toStringAsFixed(1)}°C',
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildPowerConsumptionPage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(4, zoomLevel);
    }

    final totalPower = lastGeneratedReportData!
        .map((d) => d.powerConsumption)
        .reduce((a, b) => a + b);
    final avgPower = totalPower / lastGeneratedReportData!.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Power Consumption Analytics',
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 12 * zoomLevel),

        // Pie Chart
        Container(
          height: 250 * zoomLevel,
          padding: EdgeInsets.all(12 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.orange).withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
                color: Tone.bg(Colors.orange).withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Text('Power Distribution by Device',
                  style: GoogleFonts.inter(
                      fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600)),
              SizedBox(height: 8 * zoomLevel),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 40 * zoomLevel,
                          sections:
                              lastGeneratedReportData!.asMap().entries.map((e) {
                            final percentage =
                                (e.value.powerConsumption / totalPower * 100);
                            return PieChartSectionData(
                              color: _getPowerColor(e.key),
                              value: e.value.powerConsumption,
                              title: '${percentage.toStringAsFixed(1)}%',
                              radius: 50 * zoomLevel,
                              titleStyle: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.bold,
                                color: Tone.fg(Colors.white),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    SizedBox(width: 12 * zoomLevel),
                    Expanded(
                      flex: 2,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: lastGeneratedReportData!
                              .asMap()
                              .entries
                              .map((e) => Padding(
                                    padding:
                                        EdgeInsets.only(bottom: 6 * zoomLevel),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 10 * zoomLevel,
                                          height: 10 * zoomLevel,
                                          decoration: BoxDecoration(
                                            color: _getPowerColor(e.key),
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                        SizedBox(width: 6 * zoomLevel),
                                        Expanded(
                                          child: Text(
                                            e.value.deviceName,
                                            style: GoogleFonts.inter(
                                                fontSize: 7 * zoomLevel),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 12 * zoomLevel),
        Container(
          padding: EdgeInsets.all(10 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.grey).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              _buildMetricRow('Total Power Consumption',
                  '${totalPower.toStringAsFixed(1)} kWh', zoomLevel),
              _buildMetricRow('Average per Device',
                  '${avgPower.toStringAsFixed(1)} kWh', zoomLevel),
              _buildMetricRow('Number of Devices',
                  '${lastGeneratedReportData!.length}', zoomLevel),
            ],
          ),
        ),

        SizedBox(height: 12 * zoomLevel),
        Text(
          'Power Consumption by Device',
          style: GoogleFonts.inter(
            fontSize: 11 * zoomLevel,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 8 * zoomLevel),
        ...lastGeneratedReportData!.map((device) => Padding(
              padding: EdgeInsets.only(bottom: 6 * zoomLevel),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(device.deviceName,
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel)),
                  ),
                  Expanded(
                    flex: 3,
                    child: Stack(
                      children: [
                        Container(
                          height: 12 * zoomLevel,
                          decoration: BoxDecoration(
                            color: Tone.bg(Colors.grey).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: (device.powerConsumption / totalPower)
                              .clamp(0, 1),
                          child: Container(
                            height: 12 * zoomLevel,
                            decoration: BoxDecoration(
                              color: Tone.bg(Colors.orange),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8 * zoomLevel),
                  Text('${device.powerConsumption.toStringAsFixed(1)} kWh',
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildOperationalMetricsPage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(5, zoomLevel);
    }

    final avgUptime =
        lastGeneratedReportData!.map((d) => d.uptime).reduce((a, b) => a + b) /
            lastGeneratedReportData!.length;
    final totalDoors = lastGeneratedReportData!
        .map((d) => d.doorOpenCount)
        .reduce((a, b) => a + b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Operational Metrics',
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 12 * zoomLevel),

        // Bar Chart for Uptime
        Container(
          height: 220 * zoomLevel,
          padding: EdgeInsets.all(12 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.green).withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(4),
            border:
                Border.all(color: Tone.bg(Colors.green).withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Device Uptime Comparison',
                  style: GoogleFonts.inter(
                      fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600)),
              SizedBox(height: 8 * zoomLevel),
              Expanded(
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: 100,
                    barTouchData: BarTouchData(enabled: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30 * zoomLevel,
                          getTitlesWidget: (value, meta) => Text(
                            '${value.toInt()}%',
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                color: Tone.fg(Colors.black54)),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30 * zoomLevel,
                          getTitlesWidget: (value, meta) {
                            if (value.toInt() <
                                lastGeneratedReportData!.length) {
                              return Padding(
                                padding: EdgeInsets.only(top: 4 * zoomLevel),
                                child: Text(
                                  'D${value.toInt() + 1}',
                                  style: GoogleFonts.inter(
                                      fontSize: 7 * zoomLevel,
                                      color: Tone.fg(Colors.black54)),
                                ),
                              );
                            }
                            return Text('');
                          },
                        ),
                      ),
                      topTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    gridData: FlGridData(show: true, drawVerticalLine: false),
                    borderData: FlBorderData(
                        show: true,
                        border: Border.all(
                            color:
                                Tone.bg(Colors.grey).withValues(alpha: 0.2))),
                    barGroups:
                        lastGeneratedReportData!.asMap().entries.map((e) {
                      return BarChartGroupData(
                        x: e.key,
                        barRods: [
                          BarChartRodData(
                            toY: e.value.uptime,
                            color: e.value.uptime > 80
                                ? Tone.auto(Colors.green)
                                : Tone.auto(Colors.orange),
                            width: 16 * zoomLevel,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(4),
                              topRight: Radius.circular(4),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 12 * zoomLevel),
        Container(
          padding: EdgeInsets.all(10 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.grey).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              _buildMetricRow('Average Uptime',
                  '${avgUptime.toStringAsFixed(1)}%', zoomLevel),
              _buildMetricRow(
                  'Total Door Operations', '$totalDoors', zoomLevel),
              _buildMetricRow(
                  'Avg Pressure',
                  '${(lastGeneratedReportData!.map((d) => d.avgPressure).reduce((a, b) => a + b) / lastGeneratedReportData!.length).toStringAsFixed(1)}',
                  zoomLevel),
            ],
          ),
        ),

        SizedBox(height: 12 * zoomLevel),
        Text(
          'Device Status Details',
          style: GoogleFonts.inter(
            fontSize: 11 * zoomLevel,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 8 * zoomLevel),
        ...lastGeneratedReportData!.map((device) => Padding(
              padding: EdgeInsets.only(bottom: 6 * zoomLevel),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(device.deviceName,
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel)),
                  ),
                  Expanded(
                    flex: 3,
                    child: Stack(
                      children: [
                        Container(
                          height: 12 * zoomLevel,
                          decoration: BoxDecoration(
                            color: Tone.bg(Colors.grey).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: (device.uptime / 100).clamp(0, 1),
                          child: Container(
                            height: 12 * zoomLevel,
                            decoration: BoxDecoration(
                              color: device.uptime > 80
                                  ? Tone.bg(Colors.green)
                                  : Tone.bg(Colors.orange),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8 * zoomLevel),
                  Text('${device.uptime.toStringAsFixed(1)}%',
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildDeviceComparisonPage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(6, zoomLevel);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Device Comparison',
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 12 * zoomLevel),
        Text(
          'This page compares all devices across key performance metrics.',
          style: GoogleFonts.inter(
            fontSize: 10 * zoomLevel,
            color: Tone.fg(Colors.black54),
            height: 1.5,
          ),
        ),
        SizedBox(height: 16 * zoomLevel),
        ...lastGeneratedReportData!.map((device) => Container(
              margin: EdgeInsets.only(bottom: 12 * zoomLevel),
              padding: EdgeInsets.all(10 * zoomLevel),
              decoration: BoxDecoration(
                border: Border.all(
                    color: Tone.bg(Colors.grey).withValues(alpha: 0.2)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(device.deviceName,
                          style: GoogleFonts.inter(
                              fontSize: 11 * zoomLevel,
                              fontWeight: FontWeight.w600)),
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getHealthColor(device.healthGrade)
                              .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(device.healthGrade,
                            style: GoogleFonts.inter(
                                fontSize: 9 * zoomLevel,
                                fontWeight: FontWeight.w600,
                                color: _getHealthColor(device.healthGrade))),
                      ),
                    ],
                  ),
                  SizedBox(height: 8 * zoomLevel),
                  Row(
                    children: [
                      Expanded(
                          child: _buildSmallMetric(
                              'Temp',
                              '${device.avgTemperature.toStringAsFixed(1)}°C',
                              zoomLevel)),
                      Expanded(
                          child: _buildSmallMetric(
                              'Uptime',
                              '${device.uptime.toStringAsFixed(1)}%',
                              zoomLevel)),
                      Expanded(
                          child: _buildSmallMetric(
                              'Power',
                              '${device.powerConsumption.toStringAsFixed(1)}kWh',
                              zoomLevel)),
                      Expanded(
                          child: _buildSmallMetric(
                              'Doors', '${device.doorOpenCount}', zoomLevel)),
                    ],
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildHealthScorePage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(7, zoomLevel);
    }

    final healthCounts = {'A': 0, 'B': 0, 'C': 0, 'D': 0, 'F': 0, 'N/A': 0};
    for (var device in lastGeneratedReportData!) {
      healthCounts[device.healthGrade] =
          (healthCounts[device.healthGrade] ?? 0) + 1;
    }
    final nonZeroHealthCounts =
        healthCounts.entries.where((e) => e.value > 0).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Device Health Scores',
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 12 * zoomLevel),

        // Health Pie Chart
        Container(
          height: 250 * zoomLevel,
          padding: EdgeInsets.all(12 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.purple).withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
                color: Tone.bg(Colors.purple).withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Text('Health Grade Distribution',
                  style: GoogleFonts.inter(
                      fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600)),
              SizedBox(height: 8 * zoomLevel),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 40 * zoomLevel,
                          sections: nonZeroHealthCounts.map((entry) {
                            final percentage = (entry.value /
                                lastGeneratedReportData!.length *
                                100);
                            return PieChartSectionData(
                              color: _getHealthColor(entry.key),
                              value: entry.value.toDouble(),
                              title: '${percentage.toStringAsFixed(0)}%',
                              radius: 50 * zoomLevel,
                              titleStyle: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.bold,
                                color: Tone.fg(Colors.white),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    SizedBox(width: 12 * zoomLevel),
                    Expanded(
                      flex: 2,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: nonZeroHealthCounts
                            .map((entry) => Padding(
                                  padding:
                                      EdgeInsets.only(bottom: 8 * zoomLevel),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 16 * zoomLevel,
                                        height: 16 * zoomLevel,
                                        decoration: BoxDecoration(
                                          color: _getHealthColor(entry.key),
                                          borderRadius:
                                              BorderRadius.circular(3),
                                        ),
                                        child: Center(
                                          child: Text(
                                            entry.key,
                                            style: GoogleFonts.inter(
                                              fontSize: 9 * zoomLevel,
                                              fontWeight: FontWeight.bold,
                                              color: Tone.fg(Colors.white),
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 8 * zoomLevel),
                                      Expanded(
                                        child: Text(
                                          '${entry.value} device${entry.value > 1 ? "s" : ""}',
                                          style: GoogleFonts.inter(
                                              fontSize: 8 * zoomLevel),
                                        ),
                                      ),
                                    ],
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 12 * zoomLevel),
        Container(
          padding: EdgeInsets.all(10 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.grey).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: nonZeroHealthCounts
                .map((entry) => _buildMetricRow(
                      'Grade ${entry.key}',
                      '${entry.value} device${entry.value > 1 ? "s" : ""} (${(entry.value / lastGeneratedReportData!.length * 100).toStringAsFixed(1)}%)',
                      zoomLevel,
                    ))
                .toList(),
          ),
        ),

        SizedBox(height: 12 * zoomLevel),
        Text(
          'Devices Requiring Attention',
          style: GoogleFonts.inter(
            fontSize: 11 * zoomLevel,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 8 * zoomLevel),
        ...lastGeneratedReportData!
            .where((d) => ['C', 'D', 'F'].contains(d.healthGrade))
            .map((device) => Container(
                  margin: EdgeInsets.only(bottom: 6 * zoomLevel),
                  padding: EdgeInsets.all(8 * zoomLevel),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.red).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                        color: Tone.bg(Colors.red).withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber,
                          size: 14 * zoomLevel, color: Tone.fg(Colors.orange)),
                      SizedBox(width: 8 * zoomLevel),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(device.deviceName,
                                style: GoogleFonts.inter(
                                    fontSize: 9 * zoomLevel,
                                    fontWeight: FontWeight.w600)),
                            Text(
                                'Health Grade: ${device.healthGrade} - Requires maintenance',
                                style: GoogleFonts.inter(
                                    fontSize: 8 * zoomLevel,
                                    color: Tone.fg(Colors.black54))),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
      ],
    );
  }

  Widget _buildDailyAveragesPage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(8, zoomLevel);
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily Averages',
            style: GoogleFonts.inter(
              fontSize: 14 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.black87),
            ),
          ),
          SizedBox(height: 12 * zoomLevel),

          // Daily Temperature Averages Table
          Text(
            'Daily Temperature Averages (°C)',
            style: GoogleFonts.inter(
              fontSize: 11 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.black87),
            ),
          ),
          SizedBox(height: 8 * zoomLevel),
          _buildDailyTemperatureTable(zoomLevel),

          SizedBox(height: 16 * zoomLevel),

          // Daily Door Operations Table
          Text(
            'Daily Door Operations',
            style: GoogleFonts.inter(
              fontSize: 11 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.black87),
            ),
          ),
          SizedBox(height: 8 * zoomLevel),
          _buildDailyDoorTable(zoomLevel),

          SizedBox(height: 16 * zoomLevel),

          // Daily Power Consumption Table
          Text(
            'Daily Power Consumption (kWh)',
            style: GoogleFonts.inter(
              fontSize: 11 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.black87),
            ),
          ),
          SizedBox(height: 8 * zoomLevel),
          _buildDailyPowerTable(zoomLevel),
        ],
      ),
    );
  }

  Widget _buildDailyTemperatureTable(double zoomLevel) {
    // Get all unique dates from all devices
    final allDailyData = <String, Map<String, dynamic>>{};

    for (var device in lastGeneratedReportData!) {
      if (device.dailyTemperatureData != null) {
        for (var dayData in device.dailyTemperatureData!) {
          final date = dayData['date'] ?? '';
          if (!allDailyData.containsKey(date)) {
            allDailyData[date] = {
              'avg': [],
              'min': [],
              'max': [],
            };
          }
          allDailyData[date]!['avg'].add(dayData['avg_temperature'] ?? 0.0);
          allDailyData[date]!['min'].add(dayData['min_temperature'] ?? 0.0);
          allDailyData[date]!['max'].add(dayData['max_temperature'] ?? 0.0);
        }
      }
    }

    if (allDailyData.isEmpty) {
      return Text('No daily temperature data available',
          style: GoogleFonts.inter(
              fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)));
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
                vertical: 8 * zoomLevel, horizontal: 12 * zoomLevel),
            decoration: BoxDecoration(
              color: Constants.ctaColorLight.withValues(alpha: 0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text('Date',
                      style: GoogleFonts.inter(
                          fontSize: 9 * zoomLevel,
                          fontWeight: FontWeight.w600)),
                ),
                Expanded(
                  child: Text('Avg',
                      style: GoogleFonts.inter(
                          fontSize: 9 * zoomLevel, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
                Expanded(
                  child: Text('Min',
                      style: GoogleFonts.inter(
                          fontSize: 9 * zoomLevel, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
                Expanded(
                  child: Text('Max',
                      style: GoogleFonts.inter(
                          fontSize: 9 * zoomLevel, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
          // Rows
          ...allDailyData.entries.take(10).map((entry) {
            final avgList = entry.value['avg'] as List;
            final minList = entry.value['min'] as List;
            final maxList = entry.value['max'] as List;

            final avgTemp = avgList.isEmpty
                ? 0.0
                : avgList.reduce((a, b) => a + b) / avgList.length;
            final minTemp =
                minList.isEmpty ? 0.0 : minList.reduce((a, b) => a < b ? a : b);
            final maxTemp =
                maxList.isEmpty ? 0.0 : maxList.reduce((a, b) => a > b ? a : b);

            return Container(
              padding: EdgeInsets.symmetric(
                  vertical: 6 * zoomLevel, horizontal: 12 * zoomLevel),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                      color: Tone.bg(Colors.grey).withValues(alpha: 0.2)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(entry.key,
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel)),
                  ),
                  Expanded(
                    child: Text('${avgTemp.toStringAsFixed(1)}°',
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel),
                        textAlign: TextAlign.center),
                  ),
                  Expanded(
                    child: Text('${minTemp.toStringAsFixed(1)}°',
                        style: GoogleFonts.inter(
                            fontSize: 8 * zoomLevel,
                            color: Tone.fg(Colors.blue)),
                        textAlign: TextAlign.center),
                  ),
                  Expanded(
                    child: Text('${maxTemp.toStringAsFixed(1)}°',
                        style: GoogleFonts.inter(
                            fontSize: 8 * zoomLevel,
                            color: Tone.fg(Colors.red)),
                        textAlign: TextAlign.center),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildDailyDoorTable(double zoomLevel) {
    // Get all unique dates from all devices
    final allDailyData = <String, int>{};

    for (var device in lastGeneratedReportData!) {
      if (device.dailyDoorData != null) {
        for (var dayData in device.dailyDoorData!) {
          final date = dayData['date'] ?? '';
          final operations = (dayData['door_operations'] ?? 0) as int;
          allDailyData[date] = (allDailyData[date] ?? 0) + operations;
        }
      }
    }

    if (allDailyData.isEmpty) {
      return Text('No daily door operations data available',
          style: GoogleFonts.inter(
              fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)));
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
                vertical: 8 * zoomLevel, horizontal: 12 * zoomLevel),
            decoration: BoxDecoration(
              color: Constants.ctaColorLight.withValues(alpha: 0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text('Date',
                      style: GoogleFonts.inter(
                          fontSize: 9 * zoomLevel,
                          fontWeight: FontWeight.w600)),
                ),
                Expanded(
                  child: Text('Operations',
                      style: GoogleFonts.inter(
                          fontSize: 9 * zoomLevel, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
          // Rows
          ...allDailyData.entries.take(10).map((entry) {
            return Container(
              padding: EdgeInsets.symmetric(
                  vertical: 6 * zoomLevel, horizontal: 12 * zoomLevel),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                      color: Tone.bg(Colors.grey).withValues(alpha: 0.2)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(entry.key,
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel)),
                  ),
                  Expanded(
                    child: Text('${entry.value}',
                        style: GoogleFonts.inter(
                            fontSize: 8 * zoomLevel,
                            fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildDailyPowerTable(double zoomLevel) {
    // Get all unique dates from all devices
    final allDailyData = <String, Map<String, double>>{};

    for (var device in lastGeneratedReportData!) {
      if (device.dailyPowerData != null) {
        for (var dayData in device.dailyPowerData!) {
          final date = dayData['date'] ?? '';
          if (!allDailyData.containsKey(date)) {
            allDailyData[date] = {
              'phase1': 0.0,
              'phase2': 0.0,
              'phase3': 0.0,
              'total': 0.0,
            };
          }
          allDailyData[date]!['phase1'] =
              (allDailyData[date]!['phase1'] ?? 0.0) +
                  (dayData['phase1_consumption'] ?? 0.0);
          allDailyData[date]!['phase2'] =
              (allDailyData[date]!['phase2'] ?? 0.0) +
                  (dayData['phase2_consumption'] ?? 0.0);
          allDailyData[date]!['phase3'] =
              (allDailyData[date]!['phase3'] ?? 0.0) +
                  (dayData['phase3_consumption'] ?? 0.0);
          allDailyData[date]!['total'] = (allDailyData[date]!['total'] ?? 0.0) +
              (dayData['total_consumption'] ?? 0.0);
        }
      }
    }

    if (allDailyData.isEmpty) {
      return Text('No daily power consumption data available',
          style: GoogleFonts.inter(
              fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)));
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
                vertical: 8 * zoomLevel, horizontal: 12 * zoomLevel),
            decoration: BoxDecoration(
              color: Constants.ctaColorLight.withValues(alpha: 0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text('Date',
                      style: GoogleFonts.inter(
                          fontSize: 9 * zoomLevel,
                          fontWeight: FontWeight.w600)),
                ),
                Expanded(
                  child: Text('Phase 1',
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
                Expanded(
                  child: Text('Phase 2',
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
                Expanded(
                  child: Text('Phase 3',
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
                Expanded(
                  child: Text('Total',
                      style: GoogleFonts.inter(
                          fontSize: 9 * zoomLevel, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
          // Rows
          ...allDailyData.entries.take(10).map((entry) {
            return Container(
              padding: EdgeInsets.symmetric(
                  vertical: 6 * zoomLevel, horizontal: 12 * zoomLevel),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                      color: Tone.bg(Colors.grey).withValues(alpha: 0.2)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(entry.key,
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel)),
                  ),
                  Expanded(
                    child: Text('${entry.value['phase1']!.toStringAsFixed(1)}',
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel),
                        textAlign: TextAlign.center),
                  ),
                  Expanded(
                    child: Text('${entry.value['phase2']!.toStringAsFixed(1)}',
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel),
                        textAlign: TextAlign.center),
                  ),
                  Expanded(
                    child: Text('${entry.value['phase3']!.toStringAsFixed(1)}',
                        style: GoogleFonts.inter(fontSize: 8 * zoomLevel),
                        textAlign: TextAlign.center),
                  ),
                  Expanded(
                    child: Text('${entry.value['total']!.toStringAsFixed(1)}',
                        style: GoogleFonts.inter(
                            fontSize: 8 * zoomLevel,
                            fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildDailyTrendsChartsPage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(9, zoomLevel);
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily Trends Visualization',
            style: GoogleFonts.inter(
              fontSize: 14 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.black87),
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Daily Temperature Trend Chart
          Container(
            height: 200 * zoomLevel,
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.white),
              border: Border.all(
                  color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily Temperature Trends',
                    style: GoogleFonts.inter(
                        fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600)),
                SizedBox(height: 8 * zoomLevel),
                Expanded(
                  child: _buildDailyTemperatureChart(zoomLevel),
                ),
              ],
            ),
          ),

          SizedBox(height: 16 * zoomLevel),

          // Daily Power Consumption Chart
          Container(
            height: 200 * zoomLevel,
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.white),
              border: Border.all(
                  color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily Power Consumption Trends',
                    style: GoogleFonts.inter(
                        fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600)),
                SizedBox(height: 8 * zoomLevel),
                Expanded(
                  child: _buildDailyPowerChart(zoomLevel),
                ),
              ],
            ),
          ),

          SizedBox(height: 16 * zoomLevel),

          // Daily Door Operations Chart
          Container(
            height: 180 * zoomLevel,
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.white),
              border: Border.all(
                  color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily Door Operations',
                    style: GoogleFonts.inter(
                        fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600)),
                SizedBox(height: 8 * zoomLevel),
                Expanded(
                  child: _buildDailyDoorChart(zoomLevel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyTemperatureChart(double zoomLevel) {
    // Collect all daily temperature data
    final dailyData = <String, Map<String, List<double>>>{};

    for (var device in lastGeneratedReportData!) {
      if (device.dailyTemperatureData != null) {
        for (var dayData in device.dailyTemperatureData!) {
          final date = dayData['date'] ?? '';
          if (!dailyData.containsKey(date)) {
            dailyData[date] = {'avg': [], 'min': [], 'max': []};
          }
          dailyData[date]!['avg']!.add(dayData['avg_temperature'] ?? 0.0);
          dailyData[date]!['min']!.add(dayData['min_temperature'] ?? 0.0);
          dailyData[date]!['max']!.add(dayData['max_temperature'] ?? 0.0);
        }
      }
    }

    if (dailyData.isEmpty) {
      return Center(
        child: Text('No daily temperature data available',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54))),
      );
    }

    final sortedEntries = dailyData.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 35 * zoomLevel,
              getTitlesWidget: (value, meta) => Text(
                '${value.toInt()}°',
                style: GoogleFonts.inter(
                    fontSize: 7 * zoomLevel, color: Tone.fg(Colors.black54)),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 25 * zoomLevel,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < sortedEntries.length) {
                  final date = sortedEntries[index].key;
                  return Padding(
                    padding: EdgeInsets.only(top: 4 * zoomLevel),
                    child: Text(
                      date.substring(5),
                      style: GoogleFonts.inter(
                          fontSize: 6 * zoomLevel,
                          color: Tone.fg(Colors.black54)),
                    ),
                  );
                }
                return Text('');
              },
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(
            show: true,
            border:
                Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.2))),
        lineBarsData: [
          // Average line
          LineChartBarData(
            spots: sortedEntries.asMap().entries.map((entry) {
              final avgList = entry.value.value['avg']!;
              final avg = avgList.reduce((a, b) => a + b) / avgList.length;
              return FlSpot(entry.key.toDouble(), avg);
            }).toList(),
            isCurved: true,
            color: Tone.auto(Colors.orange),
            barWidth: 2 * zoomLevel,
            dotData: FlDotData(show: false),
          ),
          // Min line
          LineChartBarData(
            spots: sortedEntries.asMap().entries.map((entry) {
              final minList = entry.value.value['min']!;
              final min = minList.reduce((a, b) => a < b ? a : b);
              return FlSpot(entry.key.toDouble(), min);
            }).toList(),
            isCurved: true,
            color: Tone.auto(Colors.blue),
            barWidth: 1.5 * zoomLevel,
            dotData: FlDotData(show: false),
          ),
          // Max line
          LineChartBarData(
            spots: sortedEntries.asMap().entries.map((entry) {
              final maxList = entry.value.value['max']!;
              final max = maxList.reduce((a, b) => a > b ? a : b);
              return FlSpot(entry.key.toDouble(), max);
            }).toList(),
            isCurved: true,
            color: Tone.auto(Colors.red),
            barWidth: 1.5 * zoomLevel,
            dotData: FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyPowerChart(double zoomLevel) {
    // Collect all daily power data
    final dailyData = <String, Map<String, double>>{};

    for (var device in lastGeneratedReportData!) {
      if (device.dailyPowerData != null) {
        for (var dayData in device.dailyPowerData!) {
          final date = dayData['date'] ?? '';
          if (!dailyData.containsKey(date)) {
            dailyData[date] = {
              'phase1': 0.0,
              'phase2': 0.0,
              'phase3': 0.0,
              'total': 0.0
            };
          }
          dailyData[date]!['phase1'] = (dailyData[date]!['phase1'] ?? 0.0) +
              (dayData['phase1_consumption'] ?? 0.0);
          dailyData[date]!['phase2'] = (dailyData[date]!['phase2'] ?? 0.0) +
              (dayData['phase2_consumption'] ?? 0.0);
          dailyData[date]!['phase3'] = (dailyData[date]!['phase3'] ?? 0.0) +
              (dayData['phase3_consumption'] ?? 0.0);
          dailyData[date]!['total'] = (dailyData[date]!['total'] ?? 0.0) +
              (dayData['total_consumption'] ?? 0.0);
        }
      }
    }

    if (dailyData.isEmpty) {
      return Center(
        child: Text('No daily power consumption data available',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54))),
      );
    }

    final sortedEntries = dailyData.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 35 * zoomLevel,
              getTitlesWidget: (value, meta) => Text(
                '${value.toInt()}',
                style: GoogleFonts.inter(
                    fontSize: 7 * zoomLevel, color: Tone.fg(Colors.black54)),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 25 * zoomLevel,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < sortedEntries.length) {
                  final date = sortedEntries[index].key;
                  return Padding(
                    padding: EdgeInsets.only(top: 4 * zoomLevel),
                    child: Text(
                      date.substring(5),
                      style: GoogleFonts.inter(
                          fontSize: 6 * zoomLevel,
                          color: Tone.fg(Colors.black54)),
                    ),
                  );
                }
                return Text('');
              },
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(
            show: true,
            border:
                Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.2))),
        lineBarsData: [
          // Total line
          LineChartBarData(
            spots: sortedEntries.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value.value['total']!);
            }).toList(),
            isCurved: true,
            color: Tone.auto(Colors.deepOrange),
            barWidth: 2 * zoomLevel,
            dotData: FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyDoorChart(double zoomLevel) {
    // Collect all daily door data
    final dailyData = <String, int>{};

    for (var device in lastGeneratedReportData!) {
      if (device.dailyDoorData != null) {
        for (var dayData in device.dailyDoorData!) {
          final date = dayData['date'] ?? '';
          final operations = (dayData['door_operations'] ?? 0) as int;
          dailyData[date] = (dailyData[date] ?? 0) + operations;
        }
      }
    }

    if (dailyData.isEmpty) {
      return Center(
        child: Text('No daily door operations data available',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54))),
      );
    }

    final sortedEntries = dailyData.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30 * zoomLevel,
              getTitlesWidget: (value, meta) => Text(
                '${value.toInt()}',
                style: GoogleFonts.inter(
                    fontSize: 7 * zoomLevel, color: Tone.fg(Colors.black54)),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 25 * zoomLevel,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < sortedEntries.length) {
                  final date = sortedEntries[index].key;
                  return Padding(
                    padding: EdgeInsets.only(top: 4 * zoomLevel),
                    child: Text(
                      date.substring(5),
                      style: GoogleFonts.inter(
                          fontSize: 6 * zoomLevel,
                          color: Tone.fg(Colors.black54)),
                    ),
                  );
                }
                return Text('');
              },
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(
            show: true,
            border:
                Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.2))),
        barGroups: sortedEntries.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value.value.toDouble(),
                color: Constants.ctaColorGreen,
                width: 12 * zoomLevel,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRecommendationsPage(double zoomLevel) {
    if (lastGeneratedReportData == null || lastGeneratedReportData!.isEmpty) {
      return _buildPlaceholderContent(10, zoomLevel);
    }

    final avgUptime =
        lastGeneratedReportData!.map((d) => d.uptime).reduce((a, b) => a + b) /
            lastGeneratedReportData!.length;
    final lowUptimeDevices =
        lastGeneratedReportData!.where((d) => d.uptime < 80).length;
    final highPowerDevices =
        lastGeneratedReportData!.where((d) => d.powerConsumption > 15).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recommendations',
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 12 * zoomLevel),
        if (avgUptime < 90)
          _buildRecommendationCard(
            'Improve Overall Uptime',
            'Average uptime is ${avgUptime.toStringAsFixed(1)}%. Consider investigating devices with low uptime.',
            Icons.trending_up,
            Tone.auto(Colors.orange),
            zoomLevel,
          ),
        if (lowUptimeDevices > 0)
          _buildRecommendationCard(
            'Address Low Uptime Devices',
            '$lowUptimeDevices device(s) have uptime below 80%. Schedule maintenance checks.',
            Icons.build,
            Tone.auto(Colors.red),
            zoomLevel,
          ),
        if (highPowerDevices > 0)
          _buildRecommendationCard(
            'Review Power Consumption',
            '$highPowerDevices device(s) show high power consumption. Review for efficiency improvements.',
            Icons.bolt,
            Tone.auto(Colors.amber),
            zoomLevel,
          ),
        _buildRecommendationCard(
          'Regular Maintenance',
          'Schedule regular maintenance checks for all devices to maintain optimal performance.',
          Icons.schedule,
          Tone.auto(Colors.blue),
          zoomLevel,
        ),
        _buildRecommendationCard(
          'Monitor Temperature',
          'Continue monitoring temperature trends to prevent equipment failure.',
          Icons.thermostat,
          Tone.auto(Colors.cyan),
          zoomLevel,
        ),
      ],
    );
  }

  Widget _buildRecommendationCard(String title, String description,
      IconData icon, Color color, double zoomLevel) {
    return Container(
      margin: EdgeInsets.only(bottom: 10 * zoomLevel),
      padding: EdgeInsets.all(10 * zoomLevel),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20 * zoomLevel, color: color),
          SizedBox(width: 10 * zoomLevel),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.inter(
                        fontSize: 11 * zoomLevel,
                        fontWeight: FontWeight.w600,
                        color: color)),
                SizedBox(height: 4 * zoomLevel),
                Text(description,
                    style: GoogleFonts.inter(
                        fontSize: 9 * zoomLevel,
                        color: Tone.fg(Colors.black54),
                        height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallMetric(String label, String value, double zoomLevel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 8 * zoomLevel, color: Tone.fg(Colors.black54))),
        SizedBox(height: 2 * zoomLevel),
        Text(value,
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildPlaceholderContent(int pageNumber, double zoomLevel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(20 * zoomLevel),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.orange).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: Tone.bg(Colors.orange).withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline,
                      color: Tone.fg(Colors.orange), size: 24 * zoomLevel),
                  SizedBox(width: 12 * zoomLevel),
                  Expanded(
                    child: Text(
                      'No Data Available',
                      style: GoogleFonts.inter(
                        fontSize: 14 * zoomLevel,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.black87),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12 * zoomLevel),
              Text(
                'This page does not have data to display. This could be because:',
                style: GoogleFonts.inter(
                  fontSize: 10 * zoomLevel,
                  color: Tone.fg(Colors.black87),
                ),
              ),
              SizedBox(height: 8 * zoomLevel),
              _buildBulletPoint(
                  'No devices were selected for the report', zoomLevel),
              _buildBulletPoint(
                  'The selected devices have no data in the specified date range',
                  zoomLevel),
              _buildBulletPoint(
                  'There was an error fetching data from the server',
                  zoomLevel),
              SizedBox(height: 12 * zoomLevel),
              Text(
                'Please try:',
                style: GoogleFonts.inter(
                  fontSize: 10 * zoomLevel,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.black87),
                ),
              ),
              SizedBox(height: 6 * zoomLevel),
              _buildBulletPoint('Selecting a different date range', zoomLevel),
              _buildBulletPoint('Choosing different devices', zoomLevel),
              _buildBulletPoint('Checking your network connection', zoomLevel),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBulletPoint(String text, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.only(left: 12 * zoomLevel, bottom: 4 * zoomLevel),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ',
              style: GoogleFonts.inter(
                  fontSize: 10 * zoomLevel, color: Tone.fg(Colors.black54))),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                  fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
            ),
          ),
        ],
      ),
    );
  }

  Color _getHealthColor(String grade) {
    switch (grade) {
      case 'A':
        return Tone.auto(Colors.green);
      case 'B':
        return Tone.auto(Colors.lightGreen);
      case 'C':
        return Tone.auto(Colors.orange);
      case 'D':
        return Tone.auto(Colors.deepOrange);
      case 'F':
        return Tone.auto(Colors.red);
      default:
        return Tone.auto(Colors.grey);
    }
  }

  Color _getTemperatureColor(double temp) {
    if (temp < -20) return Tone.auto(Colors.blue);
    if (temp < -10) return Tone.auto(Colors.lightBlue);
    if (temp < 0) return Tone.auto(Colors.cyan);
    if (temp < 10) return Tone.auto(Colors.orange);
    return Tone.auto(Colors.red);
  }

  Color _getPowerColor(int index) {
    final colors = [
      Tone.auto(Colors.orange),
      Tone.auto(Colors.deepOrange),
      Tone.auto(Colors.amber),
      Tone.auto(Colors.orangeAccent),
      Tone.auto(Colors.deepOrangeAccent),
      Tone.auto(Colors.yellow.shade700),
      Tone.auto(Colors.orange.shade300),
      Tone.auto(Colors.deepOrange.shade300),
    ];
    return colors[index % colors.length];
  }

  Widget _buildLegendItem(String label, Color color, double zoomLevel) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12 * zoomLevel,
          height: 3 * zoomLevel,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        SizedBox(width: 4 * zoomLevel),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 8 * zoomLevel,
            color: Tone.fg(Colors.black54),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricRow(String label, String value, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4 * zoomLevel),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10 * zoomLevel,
              color: Tone.fg(Colors.black54),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 10 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Future<String> _generateAndSavePDF(String reportType,
      {Map<String, dynamic>? snapshot}) async {
    final now = DateTime.now();
    String filename =
        '${reportType}_${DateFormat('yyyyMMdd_HHmmss').format(now)}.pdf';

    // Build the full PDF document
    final pdf = snapshot != null
        ? buildModernReportPdf(snapshot)
        : _buildPDFDocumentForType(reportType);

    // Generate PDF bytes
    final bytes = await pdf.save();

    if (kIsWeb) {
      // Web: trigger download
      final blob = html.Blob([bytes], 'application/pdf');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.document.createElement('a') as html.AnchorElement
        ..href = url
        ..style.display = 'none'
        ..download = filename;
      html.document.body?.children.add(anchor);
      anchor.click();
      html.document.body?.children.remove(anchor);
      html.Url.revokeObjectUrl(url);

      return 'Downloads/$filename';
    } else {
      Directory? directory;
      if (Platform.isAndroid) {
        directory = await getExternalStorageDirectory();
      } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        directory = await getDownloadsDirectory();
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (directory != null) {
        final String path = '${directory.path}/$filename';
        final File file = File(path);
        await file.writeAsBytes(bytes);
        return path;
      } else {
        throw Exception('Could not determine download directory');
      }
    }
  }

  // ============================================================================
  // PDF DOCUMENT BUILDER - Routes to correct report type
  // ============================================================================

  pw.Document _buildPDFDocumentForType(String reportType) =>
      buildModernReportPdf(_currentReportSnapshot(reportType));

  Map<String, dynamic> _currentReportSnapshot(String type) {
    Map<String, dynamic> data = {};
    String? start, end;
    if (type == 'alerts_summary') {
      final d = lastGeneratedAlertsReportData;
      start = lastGeneratedAlertsReportStartDate;
      end = lastGeneratedAlertsReportEndDate;
      if (d != null)
        data = {
          'overall_statistics': d.overallStats,
          'alerts_by_severity': d.alertsBySeverity,
          'alerts_by_device': d.alertsByDevice,
          'alerts_by_type': d.alertsByType,
          'daily_trend': d.dailyTrend,
          'recent_active_alerts': d.recentActiveAlerts
        };
    } else if (type == 'maintenance_report') {
      final d = lastGeneratedMaintenanceReportData;
      start = lastGeneratedMaintenanceReportStartDate;
      end = lastGeneratedMaintenanceReportEndDate;
      if (d != null)
        data = {
          'overall_statistics': d.overallStats,
          'monthly_trend': d.monthlyTrend,
          'maintenance_by_device': d.maintenanceByDevice,
          'maintenance_by_type': d.maintenanceByType,
          'maintenance_by_priority': d.maintenanceByPriority,
          'cost_analysis': d.costAnalysis,
          'overdue_maintenance': d.overdueMaintenance,
          'upcoming_maintenance': d.upcomingMaintenance,
          'recent_completed': d.recentCompleted
        };
    } else if (type == 'temperature_analysis' ||
        type == 'temperature_analytics') {
      start = lastGeneratedTempReportStartDate;
      end = lastGeneratedTempReportEndDate;
      data = {
        'devices': (lastGeneratedTempReportData ?? [])
            .map((d) => {
                  'device_id': d.deviceId,
                  'device_name': d.deviceName,
                  'avg_temperature': d.avgTemperature,
                  'min_temperature': d.minTemperature,
                  'max_temperature': d.maxTemperature,
                  'total_readings': d.totalReadings,
                  'daily_trends': d.dailyTrends,
                  'sensor_statistics': d.sensorStats
                })
            .toList()
      };
    } else {
      start = lastGeneratedReportStartDate;
      end = lastGeneratedReportEndDate;
      data = {
        'summary': {
          'metric': lastGeneratedReportMetric ?? 'all',
          'report_kind': lastGeneratedReportKind,
        },
        'devices': (lastGeneratedReportData ?? [])
            .map((d) => {
                  'device_id': d.deviceId,
                  'device_name': d.deviceName,
                  'analytics': d.analytics,
                  if (d.dataError != null) 'data_error': d.dataError
                })
            .toList()
      };
    }
    return {
      'report_type': type,
      'report_name': type == 'ice_production' ||
              (type == 'device_performance' &&
                  lastGeneratedReportKind == 'ice_production')
          ? 'Ice production report'
          : _formatReportType(type),
      'business_id': widget.companyId,
      'start_date': start,
      'end_date': end,
      'generated_by': Constants.myDisplayname,
      'include_charts': _includeReportCharts,
      'include_raw_data': _includeReportSourceData,
      'report_data': data
    };
  }

  void _showDownloadDialog(String reportName,
      {String? filePath, Future<String>? Function()? onGenerate}) {
    double progress = 0.0;
    String status = 'Preparing download...';
    bool isCompleted = false;
    String? savedFilePath = filePath;

    showMobileDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          if (progress == 0.0) {
            // If onGenerate is provided, actually generate the file
            if (onGenerate != null) {
              Future.delayed(Duration(milliseconds: 100), () async {
                if (!context.mounted) return;

                try {
                  // Update status to generating
                  setDialogState(() {
                    progress = 0.2;
                    status = 'Generating PDF...';
                  });

                  // Generate the file and get the path
                  final path = await onGenerate();

                  if (!context.mounted) return;

                  // Update to show saving
                  setDialogState(() {
                    progress = 0.8;
                    status = 'Saving file...';
                    savedFilePath = path;
                  });

                  await Future.delayed(Duration(milliseconds: 500));

                  if (!context.mounted) return;

                  // Complete
                  setDialogState(() {
                    progress = 1.0;
                    status = 'Download complete!';
                    isCompleted = true;
                  });
                } catch (e) {
                  if (context.mounted) {
                    setDialogState(() {
                      status = 'Error: $e';
                      isCompleted = false;
                    });
                  }
                }
              });
            } else {
              // Fallback: Simulate download progress if no generator provided
              Future.delayed(Duration(milliseconds: 500), () {
                if (context.mounted) {
                  Timer.periodic(Duration(milliseconds: 100), (timer) {
                    if (!context.mounted) {
                      timer.cancel();
                      return;
                    }
                    setDialogState(() {
                      progress += 0.05;
                      if (progress < 0.3) {
                        status = 'Preparing download...';
                      } else if (progress < 0.7) {
                        status = 'Downloading...';
                      } else if (progress < 1.0) {
                        status = 'Finalizing...';
                      } else {
                        progress = 1.0;
                        status = 'Download complete!';
                        isCompleted = true;
                        timer.cancel();
                      }
                    });
                  });
                }
              });
            }
          }

          return MobileDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: Tone.bg(Colors.white),
            child: Container(
              padding: EdgeInsets.all(24),
              constraints: BoxConstraints(maxWidth: 500),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.white),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? Tone.bg(Colors.green).withValues(alpha: 0.1)
                              : Constants.ctaColorLight.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isCompleted
                              ? CupertinoIcons.check_mark_circled
                              : CupertinoIcons.cloud_download,
                          color: isCompleted
                              ? Tone.fg(Colors.green)
                              : Constants.ctaColorLight,
                          size: 24,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCompleted
                                  ? 'Download Complete'
                                  : 'Downloading Report',
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Tone.fg(Colors.black87),
                              ),
                            ),
                            Text(
                              reportName,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Tone.fg(Colors.black54),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 24),

                  // Progress Bar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            status,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Tone.fg(Colors.black87),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${(progress * 100).toInt()}%',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Constants.ctaColorLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor:
                              Tone.bg(Colors.grey).withValues(alpha: 0.2),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isCompleted
                                ? Tone.fg(Colors.green)
                                : Constants.ctaColorLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 24),

                  // File Info
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Tone.bg(Colors.grey).withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.doc_text,
                          size: 20,
                          color: Tone.fg(Colors.black54),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'report_${DateTime.now().millisecondsSinceEpoch}.pdf',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Tone.fg(Colors.black87),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'PDF document • Recorded data',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Tone.fg(Colors.black54),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (isCompleted) ...[
                    SizedBox(height: 16),
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Tone.bg(Colors.green).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Tone.bg(Colors.green).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_alt_circle,
                            size: 20,
                            color: Tone.fg(Colors.green),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'File saved to Downloads folder',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Tone.fg(Colors.green.shade700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: 24),

                  // Footer Buttons
                  MobileFormRow(
                    children: [
                      if (!isCompleted)
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.1),
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    isPhoneLayout(context) ? 32 : 8),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Tone.fg(Colors.black87),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      if (isCompleted) ...[
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.1),
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    isPhoneLayout(context) ? 32 : 8),
                              ),
                            ),
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'Close',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Tone.fg(Colors.black87),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: Constants.ctaColorLight,
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    isPhoneLayout(context) ? 32 : 8),
                              ),
                            ),
                            onPressed: () async {
                              if (savedFilePath != null) {
                                try {
                                  if (kIsWeb) {
                                    // For web, download the file again or show in new tab
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'File has been downloaded to your Downloads folder'),
                                        backgroundColor: Tone.bg(Colors.blue),
                                      ),
                                    );
                                  } else {
                                    // For desktop/mobile, open the file
                                    final result =
                                        await OpenFile.open(savedFilePath);
                                    if (result.type != ResultType.done) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                'Could not open file: ${result.message}'),
                                            backgroundColor:
                                                Tone.bg(Colors.orange),
                                          ),
                                        );
                                      }
                                    }
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error opening file: $e'),
                                        backgroundColor: Tone.bg(Colors.red),
                                      ),
                                    );
                                  }
                                }
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('File path not available'),
                                    backgroundColor: Tone.bg(Colors.orange),
                                  ),
                                );
                              }
                            },
                            child: Text(
                              'Open File',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Tone.fg(Colors.white),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isPhoneLayout(context)) return _buildPhoneReports(context);
    final isMobile = _isMobile(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      decoration: mobileFlatDecoration(
          context,
          BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Tone.auto(Color(0xFFF8FAFC)),
                Tone.auto(Color(0xFFEEF2FF)),
                Tone.auto(Color(0xFFF8FAFC)),
              ],
            ),
          )),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Modern Header with Gradient
            Container(
              width: double.infinity,
              decoration: mobileFlatDecoration(
                  context,
                  BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Tone.auto(Color(0xFF1E3A5F)),
                        Tone.auto(Color(0xFF2563EB)),
                        Tone.auto(Color(0xFF3B82F6)),
                      ],
                    ),
                  )),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 20 : 32,
                  isMobile ? 24 : 32,
                  isMobile ? 20 : 32,
                  isMobile ? 60 : 80,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Reports Center",
                                style: GoogleFonts.inter(
                                  fontSize: isMobile ? 28 : 36,
                                  color: Tone.fg(Colors.white),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                "Generate, analyze, and export comprehensive system reports",
                                style: GoogleFonts.inter(
                                  fontSize: isMobile ? 14 : 16,
                                  color: Tone.fg(Colors.white)
                                      .withValues(alpha: 0.85),
                                  fontWeight: FontWeight.w400,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isMobile) ...[
                          SizedBox(width: 24),
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color:
                                  Tone.bg(Colors.white).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Tone.bg(Colors.white)
                                    .withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.calendar,
                                  size: 18,
                                  color: Tone.fg(Colors.white),
                                ),
                                SizedBox(width: 10),
                                DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedPeriod,
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: Tone.fg(Colors.white),
                                      size: 20,
                                    ),
                                    dropdownColor: Tone.bg(Color(0xFF1E3A5F)),
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: Tone.fg(Colors.white),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    items: periods.map((String period) {
                                      return DropdownMenuItem<String>(
                                        value: period,
                                        child: Text(period),
                                      );
                                    }).toList(),
                                    onChanged: (String? newValue) {
                                      if (newValue != null) {
                                        setState(() {
                                          selectedPeriod = newValue;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (isMobile) ...[
                      SizedBox(height: 16),
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Tone.bg(Colors.white).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Tone.bg(Colors.white).withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.calendar,
                              size: 16,
                              color: Tone.fg(Colors.white),
                            ),
                            SizedBox(width: 8),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selectedPeriod,
                                icon: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Tone.fg(Colors.white),
                                  size: 18,
                                ),
                                dropdownColor: Tone.bg(Color(0xFF1E3A5F)),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: Tone.fg(Colors.white),
                                  fontWeight: FontWeight.w500,
                                ),
                                items: periods.map((String period) {
                                  return DropdownMenuItem<String>(
                                    value: period,
                                    child: Text(period),
                                  );
                                }).toList(),
                                onChanged: (String? newValue) {
                                  if (newValue != null) {
                                    setState(() {
                                      selectedPeriod = newValue;
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Stats Cards - Floating over header
            Transform.translate(
              offset: Offset(0, isMobile ? -40 : -50),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 32),
                child: isMobile
                    ? Column(
                        children: [
                          _buildModernStatCard(
                            icon: CupertinoIcons.doc_text_fill,
                            iconColor: Tone.fg(Color(0xFF3B82F6)),
                            bgGradient: [
                              Tone.auto(Color(0xFF3B82F6)),
                              Tone.auto(Color(0xFF2563EB))
                            ],
                            value: '${generatedReports.length}',
                            label: 'Reports Generated',
                            onTap: _showGeneratedReportsDialog,
                          ),
                          SizedBox(height: 12),
                          _buildModernStatCard(
                            icon: CupertinoIcons.arrow_down_circle_fill,
                            iconColor: Tone.fg(Color(0xFF10B981)),
                            bgGradient: [
                              Tone.auto(Color(0xFF10B981)),
                              Tone.auto(Color(0xFF059669))
                            ],
                            value: '${downloadedReports.length}',
                            label: 'Total Downloads',
                            onTap: _showDownloadsDialog,
                          ),
                          SizedBox(height: 12),
                          _buildModernStatCard(
                            icon: CupertinoIcons.clock_fill,
                            iconColor: Tone.fg(Color(0xFF8B5CF6)),
                            bgGradient: [
                              Tone.auto(Color(0xFF8B5CF6)),
                              Tone.auto(Color(0xFF7C3AED))
                            ],
                            value: '${scheduledReports.length}',
                            label: 'Scheduled',
                            onTap: _showScheduledReportsDialog,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: _buildModernStatCard(
                              icon: CupertinoIcons.doc_text_fill,
                              iconColor: Tone.fg(Color(0xFF3B82F6)),
                              bgGradient: [
                                Tone.auto(Color(0xFF3B82F6)),
                                Tone.auto(Color(0xFF2563EB))
                              ],
                              value: '${generatedReports.length}',
                              label: 'Reports Generated',
                              onTap: _showGeneratedReportsDialog,
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: _buildModernStatCard(
                              icon: CupertinoIcons.arrow_down_circle_fill,
                              iconColor: Tone.fg(Color(0xFF10B981)),
                              bgGradient: [
                                Tone.auto(Color(0xFF10B981)),
                                Tone.auto(Color(0xFF059669))
                              ],
                              value: '${downloadedReports.length}',
                              label: 'Total Downloads',
                              onTap: _showDownloadsDialog,
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: _buildModernStatCard(
                              icon: CupertinoIcons.clock_fill,
                              iconColor: Tone.fg(Color(0xFF8B5CF6)),
                              bgGradient: [
                                Tone.auto(Color(0xFF8B5CF6)),
                                Tone.auto(Color(0xFF7C3AED))
                              ],
                              value: '${scheduledReports.length}',
                              label: 'Scheduled',
                              onTap: _showScheduledReportsDialog,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            // Main Content
            Padding(
              padding: EdgeInsets.fromLTRB(
                isMobile ? 16 : 32,
                0,
                isMobile ? 16 : 32,
                24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Report Types Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Generate Reports",
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 20 : 24,
                              fontWeight: FontWeight.w700,
                              color: Tone.fg(Color(0xFF1E293B)),
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "Select a report type to get started",
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Tone.fg(Color(0xFF64748B)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 20),

                  // Report type cards, grouped (Operations, Equipment)
                  for (final group in groupedReportTypes) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10, top: 4),
                      child: Text(group.$1,
                          style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .4,
                              color: Tone.fg(Colors.black54))),
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            isMobile ? 1 : (screenWidth > 1200 ? 3 : 2),
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: isMobile ? 2.8 : 2.2,
                      ),
                      itemCount: group.$2.length,
                      itemBuilder: (context, index) {
                        final reportType = group.$2[index];
                        final isGeneratingThis =
                            isGenerating && selectedReportType == reportType.id;

                        return _buildModernReportTypeCard(
                          reportType: reportType,
                          isGenerating: isGeneratingThis,
                          onTap: isGenerating
                              ? null
                              : () => _generateReport(reportType),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                  SizedBox(height: 32),

                  // Recent Reports Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Recent Reports",
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 20 : 24,
                              fontWeight: FontWeight.w700,
                              color: Tone.fg(Color(0xFF1E293B)),
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "Your recently generated reports",
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Tone.fg(Color(0xFF64748B)),
                            ),
                          ),
                        ],
                      ),
                      if (downloadedReports.isNotEmpty)
                        TextButton.icon(
                          onPressed: _showDownloadsDialog,
                          icon: Text(
                            'View All',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Tone.fg(Color(0xFF3B82F6)),
                            ),
                          ),
                          label: Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: Tone.fg(Color(0xFF3B82F6)),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 16),

                  // Modern Recent Reports Card
                  Container(
                    decoration: BoxDecoration(
                      color: Tone.bg(Colors.white),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Tone.bg(Color(0xFF1E293B))
                              .withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: isLoadingReports
                          ? Container(
                              padding: EdgeInsets.all(48),
                              child: Center(
                                child: Column(
                                  children: [
                                    SizedBox(
                                      width: 40,
                                      height: 40,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3,
                                        color: Tone.fg(Color(0xFF3B82F6)),
                                      ),
                                    ),
                                    SizedBox(height: 16),
                                    Text(
                                      'Loading reports...',
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: Tone.fg(Color(0xFF64748B)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : _reportHistoryFailed
                              ? _buildReportHistoryError()
                              : downloadedReports.isEmpty
                                  ? Container(
                                      padding: EdgeInsets.all(48),
                                      child: Center(
                                        child: Column(
                                          children: [
                                            Container(
                                              padding: EdgeInsets.all(20),
                                              decoration: BoxDecoration(
                                                color:
                                                    Tone.bg(Color(0xFFF1F5F9)),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                FontAwesomeIcons.folderOpen,
                                                size: 32,
                                                color:
                                                    Tone.fg(Color(0xFF94A3B8)),
                                              ),
                                            ),
                                            SizedBox(height: 16),
                                            Text(
                                              'No reports yet',
                                              style: GoogleFonts.inter(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color:
                                                    Tone.fg(Color(0xFF475569)),
                                              ),
                                            ),
                                            SizedBox(height: 8),
                                            Text(
                                              'Generate your first report using the options above',
                                              style: GoogleFonts.inter(
                                                fontSize: 14,
                                                color:
                                                    Tone.fg(Color(0xFF94A3B8)),
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : Column(
                                      children: [
                                        // Saved reports grouped by type
                                        for (final group in groupSavedReports(
                                            downloadedReports)) ...[
                                          Container(
                                            key: ValueKey(
                                                'report-history-group-${group.id}'),
                                            width: double.infinity,
                                            padding: const EdgeInsets.fromLTRB(
                                                20, 14, 20, 8),
                                            color: Tone.bg(Color(0xFFF8FAFC)),
                                            child: Row(children: [
                                              Expanded(
                                                child: Text(group.title,
                                                    style: GoogleFonts.inter(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Tone.fg(Color(
                                                            0xFF1E293B)))),
                                              ),
                                              Text(
                                                  '${group.reports.length} ${group.reports.length == 1 ? 'report' : 'reports'}',
                                                  style: GoogleFonts.inter(
                                                      fontSize: 12,
                                                      color: Tone.fg(
                                                          Color(0xFF64748B)))),
                                            ]),
                                          ),
                                          for (final entry
                                              in (_expandedHistoryGroups
                                                          .contains(group.id)
                                                      ? group.reports
                                                      : group.reports
                                                          .take(_historyPreview)
                                                          .toList())
                                                  .asMap()
                                                  .entries) ...[
                                            if (entry.key > 0)
                                              Divider(
                                                  height: 1,
                                                  color: Tone.bg(
                                                      Color(0xFFE2E8F0))),
                                            _buildModernReportItem(entry.value),
                                          ],
                                          if (group.reports.length >
                                              _historyPreview)
                                            Align(
                                              alignment: Alignment.centerLeft,
                                              child: TextButton(
                                                onPressed: () => setState(() =>
                                                    _expandedHistoryGroups
                                                            .contains(group.id)
                                                        ? _expandedHistoryGroups
                                                            .remove(group.id)
                                                        : _expandedHistoryGroups
                                                            .add(group.id)),
                                                child: Text(_expandedHistoryGroups
                                                        .contains(group.id)
                                                    ? 'Show fewer'
                                                    : 'Show all ${group.reports.length}'),
                                              ),
                                            ),
                                        ],
                                      ],
                                    ),
                    ),
                  ),
                  SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneReports(BuildContext context) {
    final visibleReports = downloadedReports
        .where((r) => '${r['report_name']} ${r['report_type']}'
            .toLowerCase()
            .contains(_reportSearch.toLowerCase()))
        .toList();
    return ColoredBox(
      color: GasPalette.page,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const MobileScreenHeader(
              title: 'Reports', padding: EdgeInsets.fromLTRB(0, 0, 0, 16)),
          DropdownButtonFormField<String>(
            initialValue: selectedPeriod,
            isExpanded: true,
            decoration: mobileInputDecoration(
                context, const InputDecoration(labelText: 'Reporting period')),
            items: periods
                .map((period) =>
                    DropdownMenuItem(value: period, child: Text(period)))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => selectedPeriod = value);
            },
          ),
          const SizedBox(height: 16),
          GPanel(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Make every reading useful',
                  style: gasTitle(context).copyWith(fontSize: 21)),
              const SizedBox(height: 8),
              Text(
                  'Compare trends, investigate alerts and share a clear PDF with your team.',
                  style: gasBody(context)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 6, children: [
                Chip(label: const Text('Trend graphs')),
                Chip(label: const Text('Detailed records')),
                Chip(label: const Text('Print & share')),
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          Text('New report',
              style: gasTitle(context)
                  .copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
          for (final group in groupedReportTypes) ...[
            const SizedBox(height: 10),
            Text(group.$1.toUpperCase(),
                style: gasSmall(context).copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .6)),
            const SizedBox(height: 6),
            GPanel(
                padding: EdgeInsets.zero,
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(children: [
                    for (final entry in group.$2.asMap().entries) ...[
                      if (entry.key > 0)
                        Divider(height: 1, color: GasPalette.border),
                      InkWell(
                        key: ValueKey('configure-report-${entry.value.id}'),
                        onTap: isGenerating
                            ? null
                            : () => _generateReport(entry.value),
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(entry.value.icon,
                                      size: 18, color: GasPalette.ink2),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text(entry.value.name,
                                          style: gasTitle(context).copyWith(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 3),
                                      Text(
                                          isGenerating &&
                                                  selectedReportType ==
                                                      entry.value.id
                                              ? 'Generating…'
                                              : entry.value.description,
                                          style: gasSmall(context).copyWith(
                                              height: 1.4, fontSize: 13)),
                                    ])),
                                const SizedBox(width: 8),
                                Icon(Icons.chevron_right_rounded,
                                    size: 20, color: GasPalette.ink2),
                              ]),
                        ),
                      ),
                    ],
                  ]),
                )),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: Text('Recent reports',
                    style: gasTitle(context)
                        .copyWith(fontSize: 14, fontWeight: FontWeight.w600))),
            TextButton(
                onPressed: _showDownloadsDialog, child: const Text('View all')),
          ]),
          const SizedBox(height: 8),
          TextField(
            decoration: mobileInputDecoration(context,
                const InputDecoration(labelText: 'Search report history')),
            onChanged: (value) => setState(() {
              _reportSearch = value;
              currentReportPage = 0;
            }),
          ),
          const SizedBox(height: 12),
          if (isLoadingReports)
            GPanel(
                child: Column(children: [
              CircularProgressIndicator(color: GasPalette.primary),
              const SizedBox(height: 16),
              Text('Loading reports…', style: gasBody(context)),
            ]))
          else if (_reportHistoryFailed)
            GPanel(child: _buildReportHistoryError())
          else if (visibleReports.isEmpty)
            const GPanel(
                child: AppEmptyState(
              kind: AppEmptyStateKind.records,
              compact: true,
              title: 'No reports yet',
              message:
                  'Create a report above to explore your device readings and activity.',
            ))
          else ...[
            for (final group in groupSavedReports(visibleReports)) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 2),
                child: Row(children: [
                  Expanded(
                      child: Text(group.title,
                          style: gasTitle(context).copyWith(
                              fontSize: 13, fontWeight: FontWeight.w600))),
                  Text(
                      '${group.reports.length} ${group.reports.length == 1 ? 'report' : 'reports'}',
                      style: gasSmall(context)),
                ]),
              ),
              Builder(builder: (context) {
                final all = _reportSearch.isNotEmpty ||
                    _expandedHistoryGroups.contains(group.id);
                final rows = all
                    ? group.reports
                    : group.reports.take(_historyPreview).toList();
                return GPanel(
                    key: ValueKey('report-history-group-${group.id}'),
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      for (final entry in rows.asMap().entries) ...[
                        if (entry.key > 0)
                          Divider(height: 1, color: GasPalette.border),
                        _phoneRecentReportRow(context, entry.value),
                      ],
                      if (_reportSearch.isEmpty &&
                          group.reports.length > _historyPreview) ...[
                        Divider(height: 1, color: GasPalette.border),
                        TextButton(
                          onPressed: () => setState(() => all
                              ? _expandedHistoryGroups.remove(group.id)
                              : _expandedHistoryGroups.add(group.id)),
                          child: Text(all
                              ? 'Show fewer'
                              : 'Show all ${group.reports.length}'),
                        ),
                      ],
                    ]));
              }),
              const SizedBox(height: 14),
            ],
          ],
          const SizedBox(height: 24),
        ]),
      ),
    );
  }

  Widget _phoneReportLibraryRow(
      BuildContext context, String title, String value, VoidCallback onTap) {
    return Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(32),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
            child: Column(children: [
              Text(value, style: gasData(context, size: 20)),
              const SizedBox(height: 4),
              Text(title,
                  style: gasSmall(context).copyWith(fontSize: 10.5),
                  textAlign: TextAlign.center),
            ]),
          ),
        ));
  }

  Widget _phoneRecentReportRow(BuildContext context, dynamic report) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(report['report_name'] ?? 'Untitled report',
                    style: gasTitle(context)
                        .copyWith(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(_formatDateTime(report['generated_at']),
                    style: gasSmall(context)),
              ])),
          PopupMenuButton<String>(
            tooltip: 'Report actions',
            icon: Icon(Icons.more_horiz, color: GasPalette.ink2),
            onSelected: (action) {
              if (action == 'view') _viewReport(report);
              if (action == 'download') _downloadReport(report);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'view', child: Text('View report')),
              PopupMenuItem(value: 'download', child: Text('Download report')),
            ],
          ),
        ]),
      );

  Widget _buildModernStatCard({
    required IconData icon,
    required Color iconColor,
    required List<Color> bgGradient,
    required String value,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Tone.bg(Color(0xFF1E293B)).withValues(alpha: 0.1),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: mobileFlatDecoration(
                    context,
                    BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: bgGradient,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    )),
                child: Icon(
                  icon,
                  color: Tone.fg(Colors.white),
                  size: 24,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      value,
                      style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Tone.fg(Color(0xFF1E293B)),
                        letterSpacing: -1,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Tone.fg(Color(0xFF64748B)),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: Tone.fg(Color(0xFFCBD5E1)),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernReportTypeCard({
    required ReportType reportType,
    required bool isGenerating,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Tone.bg(Color(0xFFE2E8F0)),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Tone.bg(Color(0xFF1E293B)).withValues(alpha: 0.04),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: reportType.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      reportType.icon,
                      color: reportType.color,
                      size: 22,
                    ),
                  ),
                  if (isGenerating)
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: reportType.color,
                      ),
                    )
                  else
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Tone.bg(Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: Tone.fg(Color(0xFF64748B)),
                        size: 16,
                      ),
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reportType.name,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Color(0xFF1E293B)),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    reportType.description,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Tone.fg(Color(0xFF64748B)),
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernReportItem(dynamic report) {
    final reportTypeConfig = {
      'device_performance': {
        'icon': FontAwesomeIcons.chartLine,
        'color': Tone.auto(Color(0xFF3B82F6)),
        'bgColor': Tone.auto(Color(0xFFEFF6FF)),
      },
      'ice_production': {
        'icon': FontAwesomeIcons.snowflake,
        'color': Tone.auto(Color(0xFF138575)),
        'bgColor': Tone.auto(Color(0xFFE8F7F4)),
      },
      'temperature_analysis': {
        'icon': FontAwesomeIcons.temperatureHalf,
        'color': Tone.auto(Color(0xFFEF4444)),
        'bgColor': Tone.auto(Color(0xFFFEF2F2)),
      },
      'alerts_summary': {
        'icon': FontAwesomeIcons.bellConcierge,
        'color': Tone.auto(Color(0xFFF59E0B)),
        'bgColor': Tone.auto(Color(0xFFFFFBEB)),
      },
      'maintenance_report': {
        'icon': FontAwesomeIcons.wrench,
        'color': Tone.auto(Color(0xFF8B5CF6)),
        'bgColor': Tone.auto(Color(0xFFF5F3FF)),
      },
      'energy_consumption': {
        'icon': FontAwesomeIcons.bolt,
        'color': Tone.auto(Color(0xFF10B981)),
        'bgColor': Tone.auto(Color(0xFFECFDF5)),
      },
      'compliance_report': {
        'icon': FontAwesomeIcons.clipboardCheck,
        'color': Tone.auto(Color(0xFF06B6D4)),
        'bgColor': Tone.auto(Color(0xFFECFEFF)),
      },
    };

    final config = reportTypeConfig[report['report_type']] ??
        {
          'icon': FontAwesomeIcons.chartLine,
          'color': Tone.auto(Color(0xFF3B82F6)),
          'bgColor': Tone.auto(Color(0xFFEFF6FF)),
        };

    String formattedDate = 'Unknown date';
    String timeAgo = '';
    try {
      final generatedAt = DateTime.parse(report['generated_at']);
      formattedDate = DateFormat('MMM dd, yyyy').format(generatedAt);
      final difference = DateTime.now().difference(generatedAt);
      if (difference.inDays > 0) {
        timeAgo = '${difference.inDays}d ago';
      } else if (difference.inHours > 0) {
        timeAgo = '${difference.inHours}h ago';
      } else {
        timeAgo = '${difference.inMinutes}m ago';
      }
    } catch (e) {}

    return Container(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: config['bgColor'] as Color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              config['icon'] as IconData,
              color: config['color'] as Color,
              size: 20,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report['report_name'] ?? 'Untitled Report',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(Color(0xFF1E293B)),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      formattedDate,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Tone.fg(Color(0xFF94A3B8)),
                      ),
                    ),
                    if (timeAgo.isNotEmpty) ...[
                      Container(
                        margin: EdgeInsets.symmetric(horizontal: 8),
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Tone.bg(Color(0xFFCBD5E1)),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Text(
                        timeAgo,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Tone.fg(Color(0xFF94A3B8)),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildActionButton(
                icon: CupertinoIcons.eye,
                tooltip: 'View',
                onTap: () => _viewReport(report),
              ),
              SizedBox(width: 8),
              _buildActionButton(
                icon: CupertinoIcons.cloud_download,
                tooltip: 'Download',
                color: Tone.auto(Color(0xFF3B82F6)),
                onTap: () => _downloadReport(report),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Tooltip(
          message: tooltip,
          child: Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (color ?? Tone.auto(Color(0xFF64748B)))
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: color ?? Tone.fg(Color(0xFF64748B)),
              size: 18,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaginationButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: enabled
                ? Tone.bg(Color(0xFFF1F5F9))
                : Tone.bg(Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: enabled
                  ? Tone.bg(Color(0xFFE2E8F0))
                  : Tone.bg(Color(0xFFF1F5F9)),
            ),
          ),
          child: Icon(
            icon,
            color: enabled
                ? Tone.fg(Color(0xFF475569))
                : Tone.fg(Color(0xFFCBD5E1)),
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildRecentReportItem(
    String title,
    String date,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: color,
            size: 20,
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Tone.fg(Colors.black87),
                ),
              ),
              SizedBox(height: 4),
              Text(
                date,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Tone.fg(Colors.black54),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(
                CupertinoIcons.eye,
                color: Tone.fg(Colors.black54),
                size: 20,
              ),
              onPressed: () {},
              tooltip: 'View',
            ),
            IconButton(
              icon: Icon(
                CupertinoIcons.cloud_download,
                color: Constants.ctaColorLight,
                size: 20,
              ),
              onPressed: () {},
              tooltip: 'Download',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentReportItemFromData(dynamic report) {
    // Map report types to icons and colors
    final reportTypeConfig = {
      'temperature_analysis': {
        'icon': FontAwesomeIcons.temperatureHalf,
        'color': Tone.auto(Color(0xFFE94B3C)),
      },
      'alerts_summary': {
        'icon': FontAwesomeIcons.bellConcierge,
        'color': Tone.auto(Color(0xFFF5A623)),
      },
      'maintenance_report': {
        'icon': FontAwesomeIcons.wrench,
        'color': Tone.auto(Color(0xFF9B59B6)),
      },
      'energy_consumption': {
        'icon': FontAwesomeIcons.bolt,
        'color': Tone.auto(Color(0xFF27AE60)),
      },
      'compliance_report': {
        'icon': FontAwesomeIcons.clipboardCheck,
        'color': Tone.auto(Color(0xFF3498DB)),
      },
    };

    final config = reportTypeConfig[report['report_type']] ??
        {
          'icon': FontAwesomeIcons.chartLine,
          'color': Tone.auto(Color(0xFF4A90E2)),
        };

    // Format date
    String formattedDate = 'Unknown date';
    try {
      final generatedAt = DateTime.parse(report['generated_at']);
      formattedDate =
          'Generated on ${DateFormat('MMM dd, yyyy').format(generatedAt)}';
    } catch (e) {}

    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: (config['color'] as Color).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            config['icon'] as IconData,
            color: config['color'] as Color,
            size: 20,
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                report['report_name'] ?? 'Untitled Report',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Tone.fg(Colors.black87),
                ),
              ),
              SizedBox(height: 4),
              Text(
                formattedDate,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Tone.fg(Colors.black54),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(
                CupertinoIcons.eye,
                color: Tone.fg(Colors.black54),
                size: 20,
              ),
              onPressed: () => _viewReport(report),
              tooltip: 'View',
            ),
            IconButton(
              icon: Icon(
                CupertinoIcons.cloud_download,
                color: Constants.ctaColorLight,
                size: 20,
              ),
              onPressed: () => _downloadReport(report),
              tooltip: 'Download',
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================================
  // REPORT VIEW AND DOWNLOAD METHODS
  // ============================================================================

  Future<void> _viewReport(dynamic report) async {
    bool loadingDialogShown = false;

    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading report...', style: GoogleFonts.inter()),
                ],
              ),
            ),
          ),
        ),
      );
      loadingDialogShown = true;

      // Fetch full report data from backend
      final reportData =
          await ReportApiService.getReportDetail(report['report_id']);

      if (!mounted) return;

      // Close loading dialog
      if (loadingDialogShown) {
        Navigator.pop(context);
        loadingDialogShown = false;
      }

      if (reportData['report_type']?.toString() == 'gas_consumption') {
        await _openSavedGasReport(Map<String, dynamic>.from(reportData));
        return;
      }
      _showPDFPreviewDialog(
        reportData['report_name']?.toString() ?? 'Report',
        reportData['report_type']?.toString(),
        Map<String, dynamic>.from(reportData),
      );
    } catch (e) {
      if (mounted) {
        // Close loading dialog if it's still open
        if (loadingDialogShown) {
          try {
            Navigator.pop(context);
          } catch (navError) {}
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading report: $e'),
            backgroundColor: Tone.bg(Colors.red),
          ),
        );
      }
    }
  }

  Future<void> _showBasicReportDetails(dynamic report) async {
    if (report == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Report data not available'),
            backgroundColor: Tone.bg(Colors.red)),
      );
      return;
    }

    // Safely extract values with null checks
    final reportName = report['report_name']?.toString() ?? 'Report Details';
    final reportType = report['report_type']?.toString();
    final generatedBy = report['generated_by']?.toString() ?? 'Unknown';
    final generatedAt = report['generated_at']?.toString();
    final period = report['period']?.toString() ?? 'N/A';
    final startDate = report['start_date']?.toString();
    final endDate = report['end_date']?.toString();
    final pageCount = report['page_count'] ?? 0;
    final fileSize = report['file_size']?.toString() ?? 'N/A';
    final downloadCount = report['download_count'] ?? 0;
    final deviceIds = report['device_ids'];
    final deviceCount = (deviceIds is List) ? deviceIds.length : 0;

    return showMobileDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return MobileAlertDialog(
          title: Row(
            children: [
              Icon(FontAwesomeIcons.fileLines,
                  size: 20, color: Constants.ctaColorLight),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  reportName,
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildReportDetailRow(
                    'Report Type', _formatReportType(reportType)),
                _buildReportDetailRow('Generated By', generatedBy),
                _buildReportDetailRow(
                    'Generated At', _formatDateTime(generatedAt)),
                _buildReportDetailRow('Period', period),
                _buildReportDetailRow('Start Date', _formatDate(startDate)),
                _buildReportDetailRow('End Date', _formatDate(endDate)),
                _buildReportDetailRow('Page Count', '$pageCount pages'),
                _buildReportDetailRow('File Size', fileSize),
                _buildReportDetailRow('Download Count', '$downloadCount times'),
                if (deviceCount > 0)
                  _buildReportDetailRow('Devices', '$deviceCount device(s)'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Close',
                  style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600]))),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _downloadReport(report);
              },
              icon: Icon(Icons.download, size: 16),
              label: Text('Download', style: GoogleFonts.inter(fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPhoneLayout(context)
                    ? GasPalette.primary
                    : Constants.ctaColorLight,
                foregroundColor: Tone.fg(Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReportDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Tone.fg(Colors.black87),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Tone.fg(Colors.black54),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatReportType(String? type) {
    if (type == null || type.isEmpty) return 'Unknown';
    try {
      return type
          .split('_')
          .where((word) => word.isNotEmpty)
          .map((word) => word[0].toUpperCase() + word.substring(1))
          .join(' ');
    } catch (e) {
      return type;
    }
  }

  String _formatDateTime(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('MMM dd, yyyy hh:mm a').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  Future<void> _downloadReport(dynamic report) async {
    try {
      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Tone.fg(Colors.white)),
                  ),
                ),
                SizedBox(width: 16),
                Text('Preparing report for download...'),
              ],
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Fetch full report data if not already available
      final reportData =
          await ReportApiService.getReportDetail(report['report_id']);

      if (!mounted) return;

      if (reportData['report_type']?.toString() == 'gas_consumption') {
        await _openSavedGasReport(Map<String, dynamic>.from(reportData));
        return;
      }
      _showDownloadDialog(
        reportData['report_name']?.toString() ?? 'Report',
        onGenerate: () => _generateAndSavePDF(
          reportData['report_type']?.toString() ?? 'report',
          snapshot: Map<String, dynamic>.from(reportData),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error downloading report: $e'),
            backgroundColor: Tone.bg(Colors.red),
          ),
        );
      }
    }
  }

  // ============================================================================
  // VIEW REPORT METHODS BY TYPE
  // ============================================================================

  Future<void> _viewTemperatureReport(dynamic reportData) async {
    _showPDFPreviewDialog(
        'Temperature Analysis Report', 'temperature_analysis');
  }

  Future<void> _viewAlertsReport(dynamic reportData) async {
    _showPDFPreviewDialog('Alerts Summary Report', 'alerts_summary');
  }

  Future<void> _viewMaintenanceReport(dynamic reportData) async {
    _showPDFPreviewDialog('Maintenance Report', 'maintenance_report');
  }

  // ============================================================================
  // DOWNLOAD PDF METHODS BY TYPE
  // ============================================================================

  Future<void> _downloadTemperatureReportPDF(dynamic reportData) async {
    try {
      _showDownloadDialog(
        'Temperature Analysis Report',
        onGenerate: () => _generateAndSavePDF('temperature_analysis'),
      );
    } catch (e) {}
  }

  Future<void> _downloadAlertsReportPDF(dynamic reportData) async {
    try {
      _showDownloadDialog(
        'Alerts Summary Report',
        onGenerate: () => _generateAndSavePDF('alerts_summary'),
      );
    } catch (e) {}
  }

  Future<void> _downloadMaintenanceReportPDF(dynamic reportData) async {
    try {
      _showDownloadDialog(
        'Maintenance Report',
        onGenerate: () => _generateAndSavePDF('maintenance_report'),
      );
    } catch (e) {}
  }

  // ============================================================================
  // COMMON HELPER WIDGETS FOR ALL REPORTS
  // ============================================================================

  Widget _buildTableHeader(String text, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.all(6 * zoomLevel),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 8 * zoomLevel,
          fontWeight: FontWeight.w600,
          color: Tone.fg(Colors.black87),
        ),
      ),
    );
  }

  Widget _buildTableCell(String text, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.all(6 * zoomLevel),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 7 * zoomLevel,
          color: Tone.fg(Colors.black87),
        ),
      ),
    );
  }

  Widget _buildMetricRow2(String label, String value, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3 * zoomLevel),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 7 * zoomLevel,
              color: Tone.fg(Colors.black54),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 7 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem2(String label, Color color, double zoomLevel) {
    return Row(
      children: [
        Container(
          width: 12 * zoomLevel,
          height: 12 * zoomLevel,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: 4 * zoomLevel),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 7 * zoomLevel,
            color: Tone.fg(Colors.black87),
          ),
        ),
      ],
    );
  }

  // ============================================================================
  // TEMPERATURE ANALYSIS REPORT PAGE BUILDERS (8 pages)
  // ============================================================================

  Widget _buildTempAnalysisSummaryPage(double zoomLevel) {
    if (lastGeneratedTempReportData == null ||
        lastGeneratedTempReportData!.isEmpty) {
      return Center(child: Text('No temperature data available'));
    }

    // Calculate summary statistics across all devices
    double totalAvg = lastGeneratedTempReportData!
            .map((d) => d.avgTemperature)
            .reduce((a, b) => a + b) /
        lastGeneratedTempReportData!.length;
    double overallMin = lastGeneratedTempReportData!
        .map((d) => d.minTemperature)
        .reduce((a, b) => a < b ? a : b);
    double overallMax = lastGeneratedTempReportData!
        .map((d) => d.maxTemperature)
        .reduce((a, b) => a > b ? a : b);
    int totalReadings = lastGeneratedTempReportData!
        .map((d) => d.totalReadings)
        .reduce((a, b) => a + b);

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'Temperature Analysis Report',
            style: GoogleFonts.inter(
                fontSize: 18 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            'Executive Summary',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 2 * zoomLevel),
          Text(
            'Period: ${lastGeneratedTempReportPeriod ?? "N/A"}',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          Text(
            'Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Key Metrics Grid
          Container(
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Constants.ctaColorLight.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: Constants.ctaColorLight.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryMetric(
                          'Total Devices',
                          '${lastGeneratedTempReportData!.length}',
                          Icons.devices,
                          zoomLevel),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildSummaryMetric('Total Readings',
                          '$totalReadings', Icons.analytics, zoomLevel),
                    ),
                  ],
                ),
                SizedBox(height: 8 * zoomLevel),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryMetric(
                          'Avg Temperature',
                          '${totalAvg.toStringAsFixed(1)}°C',
                          Icons.thermostat,
                          zoomLevel),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildSummaryMetric(
                          'Temperature Range',
                          '${overallMin.toStringAsFixed(1)}°C to ${overallMax.toStringAsFixed(1)}°C',
                          Icons.trending_up,
                          zoomLevel),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 16 * zoomLevel),

          // Device Summary Table
          Text(
            'Device Temperature Summary',
            style: GoogleFonts.inter(
                fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8 * zoomLevel),
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                  color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Table(
              columnWidths: {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1.5),
                2: FlexColumnWidth(1.5),
                3: FlexColumnWidth(1.5),
                4: FlexColumnWidth(1),
              },
              border: TableBorder.symmetric(
                inside: BorderSide(
                    color: Tone.bg(Colors.grey).withValues(alpha: 0.2)),
              ),
              children: [
                TableRow(
                  decoration: BoxDecoration(
                      color: Tone.bg(Colors.grey).withValues(alpha: 0.1)),
                  children: [
                    _buildTableHeader('Device Name', zoomLevel),
                    _buildTableHeader('Avg (°C)', zoomLevel),
                    _buildTableHeader('Min (°C)', zoomLevel),
                    _buildTableHeader('Max (°C)', zoomLevel),
                    _buildTableHeader('Status', zoomLevel),
                  ],
                ),
                ...lastGeneratedTempReportData!.map((device) {
                  String status =
                      device.avgTemperature > -18 ? 'Warning' : 'Normal';
                  Color statusColor = device.avgTemperature > -18
                      ? Tone.auto(Colors.orange)
                      : Tone.auto(Colors.green);

                  return TableRow(
                    children: [
                      _buildTableCell(device.deviceName, zoomLevel),
                      _buildTableCell(
                          device.avgTemperature.toStringAsFixed(1), zoomLevel),
                      _buildTableCell(
                          device.minTemperature.toStringAsFixed(1), zoomLevel),
                      _buildTableCell(
                          device.maxTemperature.toStringAsFixed(1), zoomLevel),
                      Padding(
                        padding: EdgeInsets.all(6 * zoomLevel),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6 * zoomLevel,
                              vertical: 2 * zoomLevel),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            status,
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                color: statusColor,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ],
            ),
          ),

          SizedBox(height: 16 * zoomLevel),

          // Key Findings
          Text(
            'Key Findings',
            style: GoogleFonts.inter(
                fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8 * zoomLevel),
          Container(
            padding: EdgeInsets.all(10 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.blue).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                  color: Tone.bg(Colors.blue).withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFindingItem(
                    'Overall temperature performance is ${totalAvg > -18 ? "above" : "within"} the recommended range (-18°C)',
                    Icons.thermostat,
                    Tone.auto(Colors.blue),
                    zoomLevel),
                _buildFindingItem(
                    '${lastGeneratedTempReportData!.where((d) => d.avgTemperature > -18).length} device(s) showing temperature warnings',
                    Icons.warning,
                    Tone.auto(Colors.orange),
                    zoomLevel),
                _buildFindingItem(
                    'Temperature range spans ${(overallMax - overallMin).toStringAsFixed(1)}°C across all devices',
                    Icons.trending_up,
                    Tone.auto(Colors.blue),
                    zoomLevel),
                _buildFindingItem(
                    'Total of $totalReadings temperature readings analyzed in this period',
                    Icons.analytics,
                    Tone.auto(Colors.blue),
                    zoomLevel),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTempSensorComparisonPage(double zoomLevel) {
    if (lastGeneratedTempReportData == null ||
        lastGeneratedTempReportData!.isEmpty) {
      return Center(child: Text('No temperature data available'));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sensor Comparison Analysis',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            'Air, Coil, and Drain Temperature Sensors',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Sensor comparison for each device
          ...lastGeneratedTempReportData!.map((device) {
            final sensorStats = device.sensorStats;
            final airTemp = (sensorStats['air']?['average'] ?? 0.0).toDouble();
            final coilTemp =
                (sensorStats['coil']?['average'] ?? 0.0).toDouble();
            final drainTemp =
                (sensorStats['drain']?['average'] ?? 0.0).toDouble();

            return Container(
              margin: EdgeInsets.only(bottom: 16 * zoomLevel),
              padding: EdgeInsets.all(12 * zoomLevel),
              decoration: BoxDecoration(
                border: Border.all(
                    color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.deviceName,
                    style: GoogleFonts.inter(
                        fontSize: 10 * zoomLevel, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 12 * zoomLevel),

                  // Bar chart comparison
                  SizedBox(
                    height: 120 * zoomLevel,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: 5,
                        minY: -25,
                        gridData:
                            FlGridData(show: true, drawVerticalLine: false),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 30 * zoomLevel,
                              getTitlesWidget: (value, meta) => Text(
                                '${value.toInt()}°C',
                                style:
                                    GoogleFonts.inter(fontSize: 7 * zoomLevel),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                switch (value.toInt()) {
                                  case 0:
                                    return Text('Air',
                                        style: GoogleFonts.inter(
                                            fontSize: 8 * zoomLevel));
                                  case 1:
                                    return Text('Coil',
                                        style: GoogleFonts.inter(
                                            fontSize: 8 * zoomLevel));
                                  case 2:
                                    return Text('Drain',
                                        style: GoogleFonts.inter(
                                            fontSize: 8 * zoomLevel));
                                  default:
                                    return Text('');
                                }
                              },
                            ),
                          ),
                          topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: true),
                        barGroups: [
                          BarChartGroupData(x: 0, barRods: [
                            BarChartRodData(
                                toY: airTemp,
                                color: Tone.auto(Colors.blue),
                                width: 20 * zoomLevel)
                          ]),
                          BarChartGroupData(x: 1, barRods: [
                            BarChartRodData(
                                toY: coilTemp,
                                color: Tone.auto(Colors.orange),
                                width: 20 * zoomLevel)
                          ]),
                          BarChartGroupData(x: 2, barRods: [
                            BarChartRodData(
                                toY: drainTemp,
                                color: Tone.auto(Colors.teal),
                                width: 20 * zoomLevel)
                          ]),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 12 * zoomLevel),

                  // Sensor statistics table
                  Table(
                    columnWidths: {
                      0: FlexColumnWidth(1.5),
                      1: FlexColumnWidth(1),
                      2: FlexColumnWidth(1),
                      3: FlexColumnWidth(1),
                    },
                    border: TableBorder.all(
                        color: Tone.bg(Colors.grey).withValues(alpha: 0.2)),
                    children: [
                      TableRow(
                        decoration: BoxDecoration(
                            color: Tone.bg(Colors.grey).withValues(alpha: 0.1)),
                        children: [
                          _buildTableHeader('Sensor', zoomLevel),
                          _buildTableHeader('Avg (°C)', zoomLevel),
                          _buildTableHeader('Min (°C)', zoomLevel),
                          _buildTableHeader('Max (°C)', zoomLevel),
                        ],
                      ),
                      _buildSensorRow('Air', sensorStats['air'], zoomLevel),
                      _buildSensorRow('Coil', sensorStats['coil'], zoomLevel),
                      _buildSensorRow('Drain', sensorStats['drain'], zoomLevel),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTempDailyTrendsPage(double zoomLevel) {
    if (lastGeneratedTempReportData == null ||
        lastGeneratedTempReportData!.isEmpty) {
      return Center(child: Text('No temperature data available'));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily Temperature Trends',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          SizedBox(height: 16 * zoomLevel),
          ...lastGeneratedTempReportData!.map((device) {
            final dailyTrends = device.dailyTrends;

            return Container(
              margin: EdgeInsets.only(bottom: 20 * zoomLevel),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.deviceName,
                    style: GoogleFonts.inter(
                        fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 8 * zoomLevel),

                  Container(
                    height: 180 * zoomLevel,
                    padding: EdgeInsets.all(12 * zoomLevel),
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: LineChart(
                      LineChartData(
                        gridData:
                            FlGridData(show: true, drawVerticalLine: false),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 35 * zoomLevel,
                              getTitlesWidget: (value, meta) => Text(
                                '${value.toInt()}°C',
                                style:
                                    GoogleFonts.inter(fontSize: 7 * zoomLevel),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              getTitlesWidget: (value, meta) {
                                if (value.toInt() >= 0 &&
                                    value.toInt() < dailyTrends.length) {
                                  final date =
                                      dailyTrends[value.toInt()]['date'] ?? '';
                                  return Text(
                                    date.split('T')[0].substring(5), // MM-DD
                                    style: GoogleFonts.inter(
                                        fontSize: 6 * zoomLevel),
                                  );
                                }
                                return Text('');
                              },
                            ),
                          ),
                          topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: true),
                        lineBarsData: [
                          LineChartBarData(
                            spots: dailyTrends.asMap().entries.map((e) {
                              return FlSpot(
                                  e.key.toDouble(),
                                  (e.value['average_temperature'] ?? 0.0)
                                      .toDouble());
                            }).toList(),
                            isCurved: true,
                            color: Constants.ctaColorLight,
                            barWidth: 2,
                            dotData: FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: Constants.ctaColorLight
                                  .withValues(alpha: 0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 12 * zoomLevel),

                  // Daily statistics table
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Table(
                      columnWidths: {
                        0: FlexColumnWidth(2),
                        1: FlexColumnWidth(1.5),
                        2: FlexColumnWidth(1.5),
                        3: FlexColumnWidth(1.5),
                      },
                      border: TableBorder.symmetric(
                          inside: BorderSide(
                              color:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.2))),
                      children: [
                        TableRow(
                          decoration: BoxDecoration(
                              color:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.1)),
                          children: [
                            _buildTableHeader('Date', zoomLevel),
                            _buildTableHeader('Avg (°C)', zoomLevel),
                            _buildTableHeader('Min (°C)', zoomLevel),
                            _buildTableHeader('Max (°C)', zoomLevel),
                          ],
                        ),
                        ...dailyTrends.take(7).map((day) {
                          return TableRow(
                            children: [
                              _buildTableCell(
                                  day['date']?.toString().split('T')[0] ?? '',
                                  zoomLevel),
                              _buildTableCell(
                                  (day['average_temperature'] ?? 0.0)
                                      .toStringAsFixed(1),
                                  zoomLevel),
                              _buildTableCell(
                                  (day['min_temperature'] ?? 0.0)
                                      .toStringAsFixed(1),
                                  zoomLevel),
                              _buildTableCell(
                                  (day['max_temperature'] ?? 0.0)
                                      .toStringAsFixed(1),
                                  zoomLevel),
                            ],
                          );
                        }).toList(),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTempDistributionPage(double zoomLevel) {
    if (lastGeneratedTempReportData == null ||
        lastGeneratedTempReportData!.isEmpty) {
      return Center(child: Text('No temperature data available'));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Temperature Distribution Analysis',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          SizedBox(height: 16 * zoomLevel),
          ...lastGeneratedTempReportData!.map((device) {
            return Container(
              margin: EdgeInsets.only(bottom: 20 * zoomLevel),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.deviceName,
                    style: GoogleFonts.inter(
                        fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 12 * zoomLevel),
                  Row(
                    children: [
                      // Statistical metrics
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: EdgeInsets.all(12 * zoomLevel),
                          decoration: BoxDecoration(
                            color: Tone.bg(Colors.blue).withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Tone.bg(Colors.blue)
                                    .withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Statistical Summary',
                                style: GoogleFonts.inter(
                                    fontSize: 9 * zoomLevel,
                                    fontWeight: FontWeight.w600),
                              ),
                              SizedBox(height: 8 * zoomLevel),
                              _buildMetricRow(
                                  'Mean',
                                  '${device.avgTemperature.toStringAsFixed(2)}°C',
                                  zoomLevel),
                              _buildMetricRow(
                                  'Std Deviation',
                                  '${device.stdDeviation.toStringAsFixed(2)}°C',
                                  zoomLevel),
                              _buildMetricRow(
                                  'Minimum',
                                  '${device.minTemperature.toStringAsFixed(2)}°C',
                                  zoomLevel),
                              _buildMetricRow(
                                  'Maximum',
                                  '${device.maxTemperature.toStringAsFixed(2)}°C',
                                  zoomLevel),
                              _buildMetricRow(
                                  'Range',
                                  '${(device.maxTemperature - device.minTemperature).toStringAsFixed(2)}°C',
                                  zoomLevel),
                              _buildMetricRow('Total Readings',
                                  '${device.totalReadings}', zoomLevel),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(width: 12 * zoomLevel),

                      // Distribution visualization (simplified histogram)
                      Expanded(
                        flex: 3,
                        child: Container(
                          height: 160 * zoomLevel,
                          padding: EdgeInsets.all(12 * zoomLevel),
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: Tone.bg(Colors.grey)
                                    .withValues(alpha: 0.3)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Temperature Distribution',
                                style: GoogleFonts.inter(
                                    fontSize: 8 * zoomLevel,
                                    fontWeight: FontWeight.w600),
                              ),
                              SizedBox(height: 8 * zoomLevel),
                              Expanded(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _buildDistributionBar('< -25°C', 0.1,
                                        Tone.auto(Colors.blue[900]), zoomLevel),
                                    _buildDistributionBar('-25 to -20°C', 0.3,
                                        Tone.auto(Colors.blue[700]), zoomLevel),
                                    _buildDistributionBar('-20 to -18°C', 0.6,
                                        Tone.auto(Colors.blue), zoomLevel),
                                    _buildDistributionBar('-18 to -15°C', 0.8,
                                        Tone.auto(Colors.orange), zoomLevel),
                                    _buildDistributionBar('> -15°C', 0.4,
                                        Tone.auto(Colors.red), zoomLevel),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTempViolationsPage(double zoomLevel) {
    if (lastGeneratedTempReportData == null ||
        lastGeneratedTempReportData!.isEmpty) {
      return Center(child: Text('No temperature data available'));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Temperature Violations & Alerts',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            'Threshold: -18°C (recommended cold storage temperature)',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Violations summary
          ...lastGeneratedTempReportData!.map((device) {
            final violations = device.violations;
            final violationCount = violations['count'] ?? 0;
            final violationPercentage =
                (violations['percentage'] ?? 0.0).toDouble();
            final avgViolationTemp =
                (violations['average_temp'] ?? 0.0).toDouble();
            final maxViolationTemp = (violations['max_temp'] ?? 0.0).toDouble();

            Color severityColor = violationPercentage > 20
                ? Tone.auto(Colors.red)
                : (violationPercentage > 10
                    ? Tone.auto(Colors.orange)
                    : Tone.auto(Colors.green));

            return Container(
              margin: EdgeInsets.only(bottom: 16 * zoomLevel),
              padding: EdgeInsets.all(12 * zoomLevel),
              decoration: BoxDecoration(
                border: Border.all(color: severityColor.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(8),
                color: severityColor.withValues(alpha: 0.05),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          device.deviceName,
                          style: GoogleFonts.inter(
                              fontSize: 10 * zoomLevel,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8 * zoomLevel, vertical: 4 * zoomLevel),
                        decoration: BoxDecoration(
                          color: severityColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          violationPercentage > 20
                              ? 'Critical'
                              : (violationPercentage > 10
                                  ? 'Warning'
                                  : 'Normal'),
                          style: GoogleFonts.inter(
                              fontSize: 8 * zoomLevel,
                              color: Tone.fg(Colors.white),
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12 * zoomLevel),
                  Row(
                    children: [
                      Expanded(
                        child: _buildViolationMetric('Total Violations',
                            '$violationCount', Icons.warning_amber, zoomLevel),
                      ),
                      SizedBox(width: 8 * zoomLevel),
                      Expanded(
                        child: _buildViolationMetric(
                            'Violation Rate',
                            '${violationPercentage.toStringAsFixed(1)}%',
                            Icons.percent,
                            zoomLevel),
                      ),
                    ],
                  ),
                  SizedBox(height: 8 * zoomLevel),
                  Row(
                    children: [
                      Expanded(
                        child: _buildViolationMetric(
                            'Avg Violation Temp',
                            '${avgViolationTemp.toStringAsFixed(1)}°C',
                            Icons.thermostat,
                            zoomLevel),
                      ),
                      SizedBox(width: 8 * zoomLevel),
                      Expanded(
                        child: _buildViolationMetric(
                            'Max Violation Temp',
                            '${maxViolationTemp.toStringAsFixed(1)}°C',
                            Icons.trending_up,
                            zoomLevel),
                      ),
                    ],
                  ),
                  if (violationCount > 0) ...[
                    SizedBox(height: 12 * zoomLevel),
                    Container(
                      padding: EdgeInsets.all(8 * zoomLevel),
                      decoration: BoxDecoration(
                        color: Tone.bg(Colors.orange).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 12 * zoomLevel,
                              color: Tone.fg(Colors.orange[700])),
                          SizedBox(width: 6 * zoomLevel),
                          Expanded(
                            child: Text(
                              'This device has exceeded the -18°C threshold ${violationCount} times (${violationPercentage.toStringAsFixed(1)}% of readings)',
                              style: GoogleFonts.inter(
                                  fontSize: 7 * zoomLevel,
                                  color: Tone.fg(Colors.orange[900])),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTempRangeAnalysisPage(double zoomLevel) {
    if (lastGeneratedTempReportData == null ||
        lastGeneratedTempReportData!.isEmpty) {
      return Center(child: Text('No temperature data available'));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Temperature Range Analysis',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            'Time spent in different temperature ranges',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Range legend
          Container(
            padding: EdgeInsets.all(10 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.grey).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildRangeLegend('Ultra Cold', '< -25°C',
                    Tone.auto(Colors.blue[900]), zoomLevel),
                _buildRangeLegend('Optimal', '-25 to -18°C',
                    Tone.auto(Colors.green), zoomLevel),
                _buildRangeLegend('Acceptable', '-18 to -15°C',
                    Tone.auto(Colors.blue), zoomLevel),
                _buildRangeLegend('Warning', '-15 to -10°C',
                    Tone.auto(Colors.orange), zoomLevel),
                _buildRangeLegend(
                    'Critical', '> -10°C', Tone.auto(Colors.red), zoomLevel),
              ],
            ),
          ),

          SizedBox(height: 16 * zoomLevel),

          ...lastGeneratedTempReportData!.map((device) {
            final timeInRanges = device.timeInRanges;
            final ultraCold = (timeInRanges['ultra_cold'] is Map)
                ? ((timeInRanges['ultra_cold'] as Map)['percentage'] ?? 0.0)
                    .toDouble()
                : 0.0;
            final optimal = (timeInRanges['optimal'] is Map)
                ? ((timeInRanges['optimal'] as Map)['percentage'] ?? 0.0)
                    .toDouble()
                : 0.0;
            final acceptable = (timeInRanges['acceptable'] is Map)
                ? ((timeInRanges['acceptable'] as Map)['percentage'] ?? 0.0)
                    .toDouble()
                : 0.0;
            final warning = (timeInRanges['warning'] is Map)
                ? ((timeInRanges['warning'] as Map)['percentage'] ?? 0.0)
                    .toDouble()
                : 0.0;
            final critical = (timeInRanges['critical'] is Map)
                ? ((timeInRanges['critical'] as Map)['percentage'] ?? 0.0)
                    .toDouble()
                : 0.0;

            return Container(
              margin: EdgeInsets.only(bottom: 16 * zoomLevel),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.deviceName,
                    style: GoogleFonts.inter(
                        fontSize: 10 * zoomLevel, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 8 * zoomLevel),

                  // Stacked bar showing percentage distribution
                  Container(
                    height: 40 * zoomLevel,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        if (ultraCold > 0)
                          _buildRangeSegment(
                              ultraCold, Tone.auto(Colors.blue[900])),
                        if (optimal > 0)
                          _buildRangeSegment(optimal, Tone.auto(Colors.green)),
                        if (acceptable > 0)
                          _buildRangeSegment(
                              acceptable, Tone.auto(Colors.blue)),
                        if (warning > 0)
                          _buildRangeSegment(warning, Tone.auto(Colors.orange)),
                        if (critical > 0)
                          _buildRangeSegment(critical, Tone.auto(Colors.red)),
                      ],
                    ),
                  ),

                  SizedBox(height: 8 * zoomLevel),

                  // Percentage breakdown table
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Table(
                      columnWidths: {
                        0: FlexColumnWidth(2),
                        1: FlexColumnWidth(1),
                        2: FlexColumnWidth(1),
                      },
                      border: TableBorder.symmetric(
                          inside: BorderSide(
                              color:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.2))),
                      children: [
                        TableRow(
                          decoration: BoxDecoration(
                              color:
                                  Tone.bg(Colors.grey).withValues(alpha: 0.1)),
                          children: [
                            _buildTableHeader('Range', zoomLevel),
                            _buildTableHeader('Percentage', zoomLevel),
                            _buildTableHeader('Status', zoomLevel),
                          ],
                        ),
                        _buildRangeRow('Ultra Cold (< -25°C)', ultraCold,
                            Tone.auto(Colors.blue[900]), zoomLevel),
                        _buildRangeRow('Optimal (-25 to -18°C)', optimal,
                            Tone.auto(Colors.green), zoomLevel),
                        _buildRangeRow('Acceptable (-18 to -15°C)', acceptable,
                            Tone.auto(Colors.blue), zoomLevel),
                        _buildRangeRow('Warning (-15 to -10°C)', warning,
                            Tone.auto(Colors.orange), zoomLevel),
                        _buildRangeRow('Critical (> -10°C)', critical,
                            Tone.auto(Colors.red), zoomLevel),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTempDetailedStatsPage(double zoomLevel) {
    if (lastGeneratedTempReportData == null ||
        lastGeneratedTempReportData!.isEmpty) {
      return Center(child: Text('No temperature data available'));
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detailed Temperature Statistics',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Comprehensive statistics table for all devices
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                  color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Table(
              columnWidths: {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1.2),
                2: FlexColumnWidth(1.2),
                3: FlexColumnWidth(1.2),
                4: FlexColumnWidth(1.2),
                5: FlexColumnWidth(1),
              },
              border: TableBorder.symmetric(
                  inside: BorderSide(
                      color: Tone.bg(Colors.grey).withValues(alpha: 0.2))),
              children: [
                TableRow(
                  decoration: BoxDecoration(
                      color: Constants.ctaColorLight.withValues(alpha: 0.1)),
                  children: [
                    _buildTableHeader('Device', zoomLevel),
                    _buildTableHeader('Mean (°C)', zoomLevel),
                    _buildTableHeader('Median (°C)', zoomLevel),
                    _buildTableHeader('Std Dev', zoomLevel),
                    _buildTableHeader('Range (°C)', zoomLevel),
                    _buildTableHeader('Readings', zoomLevel),
                  ],
                ),
                ...lastGeneratedTempReportData!.map((device) {
                  // Approximate median as mean for now (would need actual data for precise median)
                  final median = device.avgTemperature;
                  final range = device.maxTemperature - device.minTemperature;

                  return TableRow(
                    children: [
                      _buildTableCell(device.deviceName, zoomLevel),
                      _buildTableCell(
                          device.avgTemperature.toStringAsFixed(2), zoomLevel),
                      _buildTableCell(median.toStringAsFixed(2), zoomLevel),
                      _buildTableCell(
                          device.stdDeviation.toStringAsFixed(2), zoomLevel),
                      _buildTableCell(range.toStringAsFixed(2), zoomLevel),
                      _buildTableCell('${device.totalReadings}', zoomLevel),
                    ],
                  );
                }).toList(),
              ],
            ),
          ),

          SizedBox(height: 20 * zoomLevel),

          // Advanced metrics
          Text(
            'Advanced Metrics',
            style: GoogleFonts.inter(
                fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8 * zoomLevel),

          ...lastGeneratedTempReportData!.map((device) {
            final cv = (device.stdDeviation / device.avgTemperature.abs()) *
                100; // Coefficient of variation
            final stability = cv < 5
                ? 'Excellent'
                : (cv < 10 ? 'Good' : (cv < 15 ? 'Fair' : 'Poor'));

            return Container(
              margin: EdgeInsets.only(bottom: 12 * zoomLevel),
              padding: EdgeInsets.all(10 * zoomLevel),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.blue).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                    color: Tone.bg(Colors.blue).withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.deviceName,
                    style: GoogleFonts.inter(
                        fontSize: 9 * zoomLevel, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 6 * zoomLevel),
                  Row(
                    children: [
                      Expanded(
                          child: _buildMetricRow('Coefficient of Variation',
                              '${cv.toStringAsFixed(2)}%', zoomLevel)),
                      SizedBox(width: 8 * zoomLevel),
                      Expanded(
                          child: _buildMetricRow(
                              'Stability Rating', stability, zoomLevel)),
                    ],
                  ),
                  _buildMetricRow(
                      'Data Completeness',
                      '${((device.totalReadings / (24 * 7)) * 100).toStringAsFixed(1)}%',
                      zoomLevel),
                  _buildMetricRow(
                      'Temperature Variance',
                      '${(device.stdDeviation * device.stdDeviation).toStringAsFixed(2)}',
                      zoomLevel),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTempRecommendationsPage(double zoomLevel) {
    if (lastGeneratedTempReportData == null ||
        lastGeneratedTempReportData!.isEmpty) {
      return Center(child: Text('No temperature data available'));
    }

    // Analyze devices and generate recommendations
    List<Map<String, dynamic>> recommendations = [];

    for (var device in lastGeneratedTempReportData!) {
      if (device.avgTemperature > -18) {
        recommendations.add({
          'device': device.deviceName,
          'severity': 'High',
          'issue': 'Average temperature above recommended threshold',
          'recommendation':
              'Check refrigeration system, ensure proper airflow, and verify thermostat settings. Consider scheduling maintenance.',
        });
      }

      final violationPercentage =
          device.violations['violation_percentage'] ?? 0.0;
      if (violationPercentage > 10) {
        recommendations.add({
          'device': device.deviceName,
          'severity': 'Medium',
          'issue':
              'Frequent temperature violations (${violationPercentage.toStringAsFixed(1)}%)',
          'recommendation':
              'Review door opening frequency, check door seals, and verify load patterns.',
        });
      }

      if (device.stdDeviation > 3.0) {
        recommendations.add({
          'device': device.deviceName,
          'severity': 'Medium',
          'issue': 'High temperature variability',
          'recommendation':
              'Investigate temperature cycling issues. Check compressor performance and defrost settings.',
        });
      }
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recommendations & Action Items',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          SizedBox(height: 16 * zoomLevel),

          if (recommendations.isEmpty) ...[
            Container(
              padding: EdgeInsets.all(16 * zoomLevel),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.green).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: Tone.bg(Colors.green).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle,
                      color: Tone.fg(Colors.green), size: 24 * zoomLevel),
                  SizedBox(width: 12 * zoomLevel),
                  Expanded(
                    child: Text(
                      'All devices are operating within normal parameters. No immediate action required.',
                      style: GoogleFonts.inter(
                          fontSize: 10 * zoomLevel,
                          color: Tone.fg(Colors.green[900])),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Recommendations list
            ...recommendations.asMap().entries.map((entry) {
              final index = entry.key;
              final rec = entry.value;
              final severity = rec['severity'];
              final severityColor = severity == 'High'
                  ? Colors.red
                  : (severity == 'Medium' ? Colors.orange : Colors.blue);

              return Container(
                margin: EdgeInsets.only(bottom: 12 * zoomLevel),
                padding: EdgeInsets.all(12 * zoomLevel),
                decoration: BoxDecoration(
                  border:
                      Border.all(color: severityColor.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(8),
                  color: severityColor.withValues(alpha: 0.05),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6 * zoomLevel,
                              vertical: 3 * zoomLevel),
                          decoration: BoxDecoration(
                            color: severityColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            severity,
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                color: Tone.fg(Colors.white),
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        SizedBox(width: 8 * zoomLevel),
                        Expanded(
                          child: Text(
                            rec['device'],
                            style: GoogleFonts.inter(
                                fontSize: 9 * zoomLevel,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8 * zoomLevel),
                    Text(
                      'Issue: ${rec['issue']}',
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel,
                          fontWeight: FontWeight.w500,
                          color: severityColor[700]),
                    ),
                    SizedBox(height: 4 * zoomLevel),
                    Text(
                      'Recommendation: ${rec['recommendation']}',
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel,
                          color: Tone.fg(Colors.black87)),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],

          SizedBox(height: 20 * zoomLevel),

          // Best practices
          Text(
            'General Best Practices',
            style: GoogleFonts.inter(
                fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8 * zoomLevel),

          Container(
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.blue).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: Tone.bg(Colors.blue).withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBestPracticeItem(
                    'Maintain temperature at or below -18°C for optimal cold storage',
                    zoomLevel),
                _buildBestPracticeItem(
                    'Perform regular maintenance checks on refrigeration equipment',
                    zoomLevel),
                _buildBestPracticeItem(
                    'Monitor and log temperature readings daily', zoomLevel),
                _buildBestPracticeItem(
                    'Minimize door opening frequency and duration', zoomLevel),
                _buildBestPracticeItem(
                    'Ensure proper air circulation and avoid overloading',
                    zoomLevel),
                _buildBestPracticeItem(
                    'Calibrate temperature sensors quarterly', zoomLevel),
              ],
            ),
          ),

          SizedBox(height: 20 * zoomLevel),

          // Summary footer
          Container(
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Constants.ctaColorLight.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline,
                    color: Constants.ctaColorLight, size: 16 * zoomLevel),
                SizedBox(width: 8 * zoomLevel),
                Expanded(
                  child: Text(
                    'For additional support or questions about this report, please contact your system administrator.',
                    style: GoogleFonts.inter(
                        fontSize: 8 * zoomLevel,
                        color: Tone.fg(Colors.black87)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper widgets for Temperature Analysis pages

  Widget _buildSummaryMetric(
      String label, String value, IconData icon, double zoomLevel) {
    return Container(
      padding: EdgeInsets.all(8 * zoomLevel),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16 * zoomLevel, color: Constants.ctaColorLight),
          SizedBox(height: 4 * zoomLevel),
          Text(
            value,
            style: GoogleFonts.inter(
                fontSize: 10 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Constants.ctaColorLight),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
                fontSize: 7 * zoomLevel, color: Tone.fg(Colors.black54)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  TableRow _buildSensorRow(
      String sensorName, Map<String, dynamic>? sensorData, double zoomLevel) {
    final avg = (sensorData?['average'] ?? 0.0).toDouble();
    final min = (sensorData?['min'] ?? 0.0).toDouble();
    final max = (sensorData?['max'] ?? 0.0).toDouble();

    return TableRow(
      children: [
        _buildTableCell(sensorName, zoomLevel),
        _buildTableCell(avg.toStringAsFixed(1), zoomLevel),
        _buildTableCell(min.toStringAsFixed(1), zoomLevel),
        _buildTableCell(max.toStringAsFixed(1), zoomLevel),
      ],
    );
  }

  Widget _buildDistributionBar(
      String label, double percentage, Color color, double zoomLevel) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            height: 100 * zoomLevel * percentage,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            label,
            style: GoogleFonts.inter(fontSize: 6 * zoomLevel),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildViolationMetric(
      String label, String value, IconData icon, double zoomLevel) {
    return Container(
      padding: EdgeInsets.all(8 * zoomLevel),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Tone.bg(Colors.grey).withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14 * zoomLevel, color: Constants.ctaColorLight),
          SizedBox(width: 6 * zoomLevel),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: GoogleFonts.inter(
                      fontSize: 9 * zoomLevel, fontWeight: FontWeight.bold),
                ),
                Text(
                  label,
                  style: GoogleFonts.inter(
                      fontSize: 7 * zoomLevel, color: Tone.fg(Colors.black54)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeLegend(
      String label, String range, Color color, double zoomLevel) {
    return Column(
      children: [
        Container(
          width: 12 * zoomLevel,
          height: 12 * zoomLevel,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(height: 4 * zoomLevel),
        Text(
          label,
          style: GoogleFonts.inter(
              fontSize: 7 * zoomLevel, fontWeight: FontWeight.w600),
        ),
        Text(
          range,
          style: GoogleFonts.inter(
              fontSize: 6 * zoomLevel, color: Tone.fg(Colors.black54)),
        ),
      ],
    );
  }

  Widget _buildRangeSegment(double percentage, Color color) {
    return Expanded(
      flex: (percentage * 100).toInt(),
      child: Container(
        color: color,
        child: Center(
          child: Text(
            '${percentage.toStringAsFixed(1)}%',
            style: GoogleFonts.inter(
                fontSize: 6,
                color: Tone.fg(Colors.white),
                fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  TableRow _buildRangeRow(
      String rangeName, double percentage, Color color, double zoomLevel) {
    return TableRow(
      children: [
        Padding(
          padding: EdgeInsets.all(6 * zoomLevel),
          child: Row(
            children: [
              Container(
                width: 10 * zoomLevel,
                height: 10 * zoomLevel,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 6 * zoomLevel),
              Text(rangeName,
                  style: GoogleFonts.inter(fontSize: 7 * zoomLevel)),
            ],
          ),
        ),
        _buildTableCell('${percentage.toStringAsFixed(1)}%', zoomLevel),
        Padding(
          padding: EdgeInsets.all(6 * zoomLevel),
          child: Container(
            height: 6 * zoomLevel,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: Tone.bg(Colors.grey).withValues(alpha: 0.2),
            ),
            child: FractionallySizedBox(
              widthFactor: percentage / 100,
              alignment: Alignment.centerLeft,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: color,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBestPracticeItem(String text, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6 * zoomLevel),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline,
              size: 12 * zoomLevel, color: Tone.fg(Colors.blue[700])),
          SizedBox(width: 6 * zoomLevel),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                  fontSize: 8 * zoomLevel, color: Tone.fg(Colors.black87)),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // ALERTS SUMMARY REPORT PAGE BUILDERS (5 pages)
  // ============================================================================

  Widget _buildAlertsSummaryOverviewPage(double zoomLevel) {
    if (lastGeneratedAlertsReportData == null) {
      return Center(child: Text('No alerts data available'));
    }

    final stats = lastGeneratedAlertsReportData!.overallStats;
    final totalAlerts = stats['total_alerts'] ?? 0;
    final activeAlerts = stats['active_alerts'] ?? 0;
    final resolvedAlerts = stats['resolved_alerts'] ?? 0;
    final criticalCount = stats['critical_count'] ?? 0;
    final highCount = stats['high_count'] ?? 0;
    final avgResolutionTime =
        (stats['avg_resolution_time_minutes'] ?? 0.0).toDouble();
    final affectedDevices = stats['affected_devices'] ?? 0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alerts Summary Report',
            style: GoogleFonts.inter(
                fontSize: 18 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Tone.fg(Color(0xFFF5A623))),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            'Executive Overview',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 2 * zoomLevel),
          Text(
            'Period: ${lastGeneratedAlertsReportPeriod ?? "N/A"}',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          Text(
            'Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Key Metrics Grid
          Container(
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Color(0xFFF5A623)).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: Tone.bg(Color(0xFFF5A623)).withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildAlertMetric(
                          'Total Alerts',
                          '$totalAlerts',
                          Icons.notifications,
                          Tone.auto(Color(0xFFF5A623)),
                          zoomLevel),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildAlertMetric('Active', '$activeAlerts',
                          Icons.warning, Tone.auto(Colors.red), zoomLevel),
                    ),
                  ],
                ),
                SizedBox(height: 8 * zoomLevel),
                Row(
                  children: [
                    Expanded(
                      child: _buildAlertMetric(
                          'Resolved',
                          '$resolvedAlerts',
                          Icons.check_circle,
                          Tone.auto(Colors.green),
                          zoomLevel),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildAlertMetric(
                          'Affected Devices',
                          '$affectedDevices',
                          Icons.devices,
                          Tone.auto(Colors.blue),
                          zoomLevel),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 16 * zoomLevel),

          // Critical Metrics
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: EdgeInsets.all(12 * zoomLevel),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.red).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Tone.bg(Colors.red).withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.crisis_alert,
                          color: Tone.fg(Colors.red), size: 24 * zoomLevel),
                      SizedBox(height: 6 * zoomLevel),
                      Text(
                        '$criticalCount',
                        style: GoogleFonts.inter(
                            fontSize: 18 * zoomLevel,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.red)),
                      ),
                      Text(
                        'Critical Alerts',
                        style: GoogleFonts.inter(
                            fontSize: 8 * zoomLevel,
                            color: Tone.fg(Colors.black54)),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12 * zoomLevel),
              Expanded(
                child: Container(
                  padding: EdgeInsets.all(12 * zoomLevel),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.orange).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Tone.bg(Colors.orange).withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.report_problem,
                          color: Tone.fg(Colors.orange), size: 24 * zoomLevel),
                      SizedBox(height: 6 * zoomLevel),
                      Text(
                        '$highCount',
                        style: GoogleFonts.inter(
                            fontSize: 18 * zoomLevel,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.orange)),
                      ),
                      Text(
                        'High Priority',
                        style: GoogleFonts.inter(
                            fontSize: 8 * zoomLevel,
                            color: Tone.fg(Colors.black54)),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12 * zoomLevel),
              Expanded(
                child: Container(
                  padding: EdgeInsets.all(12 * zoomLevel),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.blue).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Tone.bg(Colors.blue).withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.timer,
                          color: Tone.fg(Colors.blue), size: 24 * zoomLevel),
                      SizedBox(height: 6 * zoomLevel),
                      Text(
                        '${avgResolutionTime.toStringAsFixed(0)} min',
                        style: GoogleFonts.inter(
                            fontSize: 14 * zoomLevel,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.blue)),
                      ),
                      Text(
                        'Avg Response Time',
                        style: GoogleFonts.inter(
                            fontSize: 7 * zoomLevel,
                            color: Tone.fg(Colors.black54)),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 16 * zoomLevel),

          // Alert Status Breakdown
          Text(
            'Alert Distribution',
            style: GoogleFonts.inter(
                fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8 * zoomLevel),

          SizedBox(
            height: 120 * zoomLevel,
            child: Row(
              children: [
                // Pie chart representation (simplified)
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: EdgeInsets.all(12 * zoomLevel),
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStatusIndicator('Active', activeAlerts,
                                totalAlerts, Tone.auto(Colors.red), zoomLevel),
                            _buildStatusIndicator(
                                'Resolved',
                                resolvedAlerts,
                                totalAlerts,
                                Tone.auto(Colors.green),
                                zoomLevel),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 12 * zoomLevel),
                // Key insights
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: EdgeInsets.all(10 * zoomLevel),
                    decoration: BoxDecoration(
                      color: Tone.bg(Colors.blue).withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: Tone.bg(Colors.blue).withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Key Insights',
                          style: GoogleFonts.inter(
                              fontSize: 9 * zoomLevel,
                              fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 6 * zoomLevel),
                        _buildInsightItem(
                            '${((activeAlerts / (totalAlerts > 0 ? totalAlerts : 1)) * 100).toStringAsFixed(1)}% of alerts still active',
                            zoomLevel),
                        _buildInsightItem(
                            '${affectedDevices} devices generated alerts',
                            zoomLevel),
                        _buildInsightItem(
                            '${((criticalCount + highCount) / (totalAlerts > 0 ? totalAlerts : 1) * 100).toStringAsFixed(1)}% are high-severity',
                            zoomLevel),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsBySeverityPage(double zoomLevel) {
    if (lastGeneratedAlertsReportData == null) {
      return Center(child: Text('No alerts data available'));
    }

    final severityData = lastGeneratedAlertsReportData!.alertsBySeverity;

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alerts by Severity',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Tone.fg(Color(0xFFF5A623))),
          ),
          SizedBox(height: 16 * zoomLevel),
          ...severityData.map((severity) {
            final severityName = severity['severity'] ?? 'Unknown';
            final count = severity['count'] ?? 0;
            final resolvedCount = severity['resolved_count'] ?? 0;
            final activeCount = severity['active_count'] ?? 0;
            final avgResTime =
                (severity['avg_resolution_time_minutes'] ?? 0.0).toDouble();

            Color severityColor;
            IconData severityIcon;
            switch (severityName.toLowerCase()) {
              case 'critical':
                severityColor = Tone.auto(Colors.red);
                severityIcon = Icons.crisis_alert;
                break;
              case 'high':
                severityColor = Tone.auto(Colors.orange);
                severityIcon = Icons.report_problem;
                break;
              case 'medium':
                severityColor = Tone.auto(Colors.amber);
                severityIcon = Icons.warning;
                break;
              default:
                severityColor = Tone.auto(Colors.blue);
                severityIcon = Icons.info;
            }

            return Container(
              margin: EdgeInsets.only(bottom: 16 * zoomLevel),
              padding: EdgeInsets.all(12 * zoomLevel),
              decoration: BoxDecoration(
                border: Border.all(color: severityColor.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(8),
                color: severityColor.withValues(alpha: 0.05),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(severityIcon,
                          color: severityColor, size: 20 * zoomLevel),
                      SizedBox(width: 8 * zoomLevel),
                      Text(
                        '${severityName.toUpperCase()} Severity',
                        style: GoogleFonts.inter(
                            fontSize: 11 * zoomLevel,
                            fontWeight: FontWeight.bold,
                            color: severityColor),
                      ),
                    ],
                  ),
                  SizedBox(height: 12 * zoomLevel),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total',
                                style: GoogleFonts.inter(
                                    fontSize: 7 * zoomLevel,
                                    color: Tone.fg(Colors.black54))),
                            Text('$count',
                                style: GoogleFonts.inter(
                                    fontSize: 16 * zoomLevel,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Active',
                                style: GoogleFonts.inter(
                                    fontSize: 7 * zoomLevel,
                                    color: Tone.fg(Colors.black54))),
                            Text('$activeCount',
                                style: GoogleFonts.inter(
                                    fontSize: 16 * zoomLevel,
                                    fontWeight: FontWeight.bold,
                                    color: Tone.fg(Colors.red))),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Resolved',
                                style: GoogleFonts.inter(
                                    fontSize: 7 * zoomLevel,
                                    color: Tone.fg(Colors.black54))),
                            Text('$resolvedCount',
                                style: GoogleFonts.inter(
                                    fontSize: 16 * zoomLevel,
                                    fontWeight: FontWeight.bold,
                                    color: Tone.fg(Colors.green))),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Avg Time',
                                style: GoogleFonts.inter(
                                    fontSize: 7 * zoomLevel,
                                    color: Tone.fg(Colors.black54))),
                            Text('${avgResTime.toStringAsFixed(0)}m',
                                style: GoogleFonts.inter(
                                    fontSize: 14 * zoomLevel,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 8 * zoomLevel),

                  // Progress bar
                  Container(
                    height: 8 * zoomLevel,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: Tone.bg(Colors.grey).withValues(alpha: 0.2),
                    ),
                    child: FractionallySizedBox(
                      widthFactor: count > 0 ? (resolvedCount / count) : 0,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: Tone.bg(Colors.green),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 4 * zoomLevel),
                  Text(
                    '${count > 0 ? ((resolvedCount / count) * 100).toStringAsFixed(1) : "0"}% Resolved',
                    style: GoogleFonts.inter(
                        fontSize: 7 * zoomLevel,
                        color: Tone.fg(Colors.black54)),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildAlertsByDevicePage(double zoomLevel) {
    if (lastGeneratedAlertsReportData == null) {
      return Center(child: Text('No alerts data available'));
    }

    final deviceData = lastGeneratedAlertsReportData!.alertsByDevice;

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alerts by Device',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Tone.fg(Color(0xFFF5A623))),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            'Top ${deviceData.length} devices with most alerts',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          SizedBox(height: 16 * zoomLevel),
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                  color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Table(
              columnWidths: {
                0: FlexColumnWidth(2.5),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1),
                3: FlexColumnWidth(1),
                4: FlexColumnWidth(1),
              },
              border: TableBorder.symmetric(
                  inside: BorderSide(
                      color: Tone.bg(Colors.grey).withValues(alpha: 0.2))),
              children: [
                TableRow(
                  decoration: BoxDecoration(
                      color: Tone.bg(Color(0xFFF5A623)).withValues(alpha: 0.1)),
                  children: [
                    Padding(
                        padding: EdgeInsets.all(8 * zoomLevel),
                        child: Text('Device Name',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600))),
                    Padding(
                        padding: EdgeInsets.all(8 * zoomLevel),
                        child: Text('Total',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Padding(
                        padding: EdgeInsets.all(8 * zoomLevel),
                        child: Text('Critical',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Padding(
                        padding: EdgeInsets.all(8 * zoomLevel),
                        child: Text('High',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                    Padding(
                        padding: EdgeInsets.all(8 * zoomLevel),
                        child: Text('Active',
                            style: GoogleFonts.inter(
                                fontSize: 8 * zoomLevel,
                                fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center)),
                  ],
                ),
                ...deviceData.take(15).map((device) {
                  return TableRow(
                    children: [
                      Padding(
                          padding: EdgeInsets.all(8 * zoomLevel),
                          child: Text(device['device_name'] ?? 'Unknown',
                              style:
                                  GoogleFonts.inter(fontSize: 7 * zoomLevel))),
                      Padding(
                          padding: EdgeInsets.all(8 * zoomLevel),
                          child: Text('${device['total_alerts'] ?? 0}',
                              style: GoogleFonts.inter(fontSize: 7 * zoomLevel),
                              textAlign: TextAlign.center)),
                      Padding(
                        padding: EdgeInsets.all(8 * zoomLevel),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 4 * zoomLevel,
                              vertical: 2 * zoomLevel),
                          decoration: BoxDecoration(
                            color: Tone.bg(Colors.red).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('${device['critical_alerts'] ?? 0}',
                              style: GoogleFonts.inter(
                                  fontSize: 7 * zoomLevel,
                                  color: Tone.fg(Colors.red)),
                              textAlign: TextAlign.center),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.all(8 * zoomLevel),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 4 * zoomLevel,
                              vertical: 2 * zoomLevel),
                          decoration: BoxDecoration(
                            color:
                                Tone.bg(Colors.orange).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('${device['high_alerts'] ?? 0}',
                              style: GoogleFonts.inter(
                                  fontSize: 7 * zoomLevel,
                                  color: Tone.fg(Colors.orange)),
                              textAlign: TextAlign.center),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.all(8 * zoomLevel),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 4 * zoomLevel,
                              vertical: 2 * zoomLevel),
                          decoration: BoxDecoration(
                            color: Tone.bg(Colors.blue).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('${device['active_alerts'] ?? 0}',
                              style: GoogleFonts.inter(
                                  fontSize: 7 * zoomLevel,
                                  color: Tone.fg(Colors.blue)),
                              textAlign: TextAlign.center),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsTrendsPage(double zoomLevel) {
    if (lastGeneratedAlertsReportData == null) {
      return Center(child: Text('No alerts data available'));
    }

    final dailyTrend = lastGeneratedAlertsReportData!.dailyTrend;
    final hourlyDist = lastGeneratedAlertsReportData!.hourlyDistribution;

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Alert Trends & Patterns',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Tone.fg(Color(0xFFF5A623))),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Daily Trend
          Text(
            'Daily Alert Trend',
            style: GoogleFonts.inter(
                fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8 * zoomLevel),

          if (dailyTrend.isNotEmpty) ...[
            Container(
              height: 180 * zoomLevel,
              padding: EdgeInsets.all(12 * zoomLevel),
              decoration: BoxDecoration(
                border: Border.all(
                    color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30 * zoomLevel,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt()}',
                          style: GoogleFonts.inter(fontSize: 7 * zoomLevel),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 &&
                              value.toInt() < dailyTrend.length) {
                            final date =
                                dailyTrend[value.toInt()]['date']?.toString() ??
                                    '';
                            return Text(
                              date.split('T')[0].substring(5),
                              style: GoogleFonts.inter(fontSize: 6 * zoomLevel),
                            );
                          }
                          return Text('');
                        },
                      ),
                    ),
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: dailyTrend.asMap().entries.map((e) {
                        return FlSpot(e.key.toDouble(),
                            (e.value['total_alerts'] ?? 0).toDouble());
                      }).toList(),
                      isCurved: true,
                      color: Tone.auto(Color(0xFFF5A623)),
                      barWidth: 2,
                      dotData: FlDotData(show: true),
                      belowBarData: BarAreaData(
                          show: true,
                          color: Tone.auto(Color(0xFFF5A623))
                              .withValues(alpha: 0.1)),
                    ),
                  ],
                ),
              ),
            ),
          ],

          SizedBox(height: 20 * zoomLevel),

          // Hourly Distribution
          Text(
            'Hourly Alert Distribution',
            style: GoogleFonts.inter(
                fontSize: 11 * zoomLevel, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8 * zoomLevel),

          if (hourlyDist.isNotEmpty) ...[
            Container(
              height: 150 * zoomLevel,
              padding: EdgeInsets.all(12 * zoomLevel),
              decoration: BoxDecoration(
                border: Border.all(
                    color: Tone.bg(Colors.grey).withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  gridData: FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30 * zoomLevel,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt()}',
                          style: GoogleFonts.inter(fontSize: 7 * zoomLevel),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() % 4 == 0) {
                            return Text('${value.toInt()}h',
                                style:
                                    GoogleFonts.inter(fontSize: 6 * zoomLevel));
                          }
                          return Text('');
                        },
                      ),
                    ),
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  barGroups: hourlyDist.map((hour) {
                    final hourValue = (hour['hour'] ?? 0).toInt();
                    final count = (hour['count'] ?? 0).toDouble();
                    return BarChartGroupData(
                      x: hourValue,
                      barRods: [
                        BarChartRodData(
                            toY: count,
                            color: Tone.auto(Color(0xFFF5A623)),
                            width: 6 * zoomLevel)
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveAlertsPage(double zoomLevel) {
    if (lastGeneratedAlertsReportData == null) {
      return Center(child: Text('No alerts data available'));
    }

    final activeAlerts = lastGeneratedAlertsReportData!.recentActiveAlerts;

    return SingleChildScrollView(
      padding: EdgeInsets.all(20 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Active Alerts',
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Tone.fg(Color(0xFFF5A623))),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            'Most recent unresolved alerts requiring attention',
            style: GoogleFonts.inter(
                fontSize: 9 * zoomLevel, color: Tone.fg(Colors.black54)),
          ),
          SizedBox(height: 16 * zoomLevel),
          if (activeAlerts.isEmpty) ...[
            Container(
              padding: EdgeInsets.all(20 * zoomLevel),
              decoration: BoxDecoration(
                color: Tone.bg(Colors.green).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: Tone.bg(Colors.green).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle,
                      color: Tone.fg(Colors.green), size: 32 * zoomLevel),
                  SizedBox(width: 12 * zoomLevel),
                  Expanded(
                    child: Text(
                      'No active alerts! All alerts have been resolved.',
                      style: GoogleFonts.inter(
                          fontSize: 11 * zoomLevel,
                          color: Tone.fg(Colors.green[900])),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            ...activeAlerts.map((alert) {
              final severity = alert['severity'] ?? 'Unknown';
              final alertType = alert['alert_type'] ?? 'Unknown';
              final message = alert['message'] ?? 'No message';
              final createdAt = alert['created_at']?.toString() ?? '';
              final deviceId = alert['device_id'] ?? 'Unknown';

              Color severityColor;
              switch (severity.toLowerCase()) {
                case 'critical':
                  severityColor = Tone.auto(Colors.red);
                  break;
                case 'high':
                  severityColor = Tone.auto(Colors.orange);
                  break;
                case 'medium':
                  severityColor = Tone.auto(Colors.amber);
                  break;
                default:
                  severityColor = Tone.auto(Colors.blue);
              }

              return Container(
                margin: EdgeInsets.only(bottom: 12 * zoomLevel),
                padding: EdgeInsets.all(12 * zoomLevel),
                decoration: BoxDecoration(
                  border:
                      Border.all(color: severityColor.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(8),
                  color: severityColor.withValues(alpha: 0.05),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6 * zoomLevel,
                              vertical: 3 * zoomLevel),
                          decoration: BoxDecoration(
                            color: severityColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            severity.toUpperCase(),
                            style: GoogleFonts.inter(
                                fontSize: 7 * zoomLevel,
                                color: Tone.fg(Colors.white),
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        SizedBox(width: 8 * zoomLevel),
                        Expanded(
                          child: Text(
                            alertType,
                            style: GoogleFonts.inter(
                                fontSize: 9 * zoomLevel,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          createdAt.split('T')[0],
                          style: GoogleFonts.inter(
                              fontSize: 7 * zoomLevel,
                              color: Tone.fg(Colors.black54)),
                        ),
                      ],
                    ),
                    SizedBox(height: 8 * zoomLevel),
                    Text(
                      message,
                      style: GoogleFonts.inter(
                          fontSize: 8 * zoomLevel,
                          color: Tone.fg(Colors.black87)),
                    ),
                    SizedBox(height: 6 * zoomLevel),
                    Row(
                      children: [
                        Icon(Icons.devices,
                            size: 10 * zoomLevel,
                            color: Tone.fg(Colors.black54)),
                        SizedBox(width: 4 * zoomLevel),
                        Text(
                          'Device: $deviceId',
                          style: GoogleFonts.inter(
                              fontSize: 7 * zoomLevel,
                              color: Tone.fg(Colors.black54)),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ],
      ),
    );
  }

  // Helper widgets for Alerts Summary pages

  Widget _buildAlertMetric(String label, String value, IconData icon,
      Color color, double zoomLevel) {
    return Container(
      padding: EdgeInsets.all(8 * zoomLevel),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16 * zoomLevel, color: color),
          SizedBox(height: 4 * zoomLevel),
          Text(
            value,
            style: GoogleFonts.inter(
                fontSize: 14 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: color),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
                fontSize: 7 * zoomLevel, color: Tone.fg(Colors.black54)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(
      String label, int count, int total, Color color, double zoomLevel) {
    final percentage =
        total > 0 ? (count / total * 100).toStringAsFixed(0) : "0";
    return Column(
      children: [
        Text(
          '$count',
          style: GoogleFonts.inter(
              fontSize: 18 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: color),
        ),
        Text(
          label,
          style: GoogleFonts.inter(
              fontSize: 8 * zoomLevel, color: Tone.fg(Colors.black54)),
        ),
        Text(
          '$percentage%',
          style: GoogleFonts.inter(fontSize: 7 * zoomLevel, color: color),
        ),
      ],
    );
  }

  Widget _buildInsightItem(String text, double zoomLevel) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4 * zoomLevel),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: GoogleFonts.inter(fontSize: 8 * zoomLevel)),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                  fontSize: 7 * zoomLevel, color: Tone.fg(Colors.black87)),
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================================
  // MAINTENANCE REPORT PAGES (8 pages)
  // ========================================================================

  // Page 1: Maintenance Summary Page
  Widget _buildMaintenanceSummaryPage(double zoomLevel) {
    final data = lastGeneratedMaintenanceReportData!;
    final stats = data.overallStats;

    final totalMaintenance = stats['total_maintenance'] ?? 0;
    final completedCount = stats['completed_count'] ?? 0;
    final overdueCount = stats['overdue_count'] ?? 0;
    final completionRate = (stats['completion_rate'] ?? 0.0).toDouble();
    final avgCost = (stats['avg_cost'] ?? 0.0).toDouble();
    final totalCost = (stats['total_cost'] ?? 0.0).toDouble();
    final devicesServiced = stats['devices_serviced'] ?? 0;

    return Container(
      color: Tone.bg(Colors.white),
      padding: EdgeInsets.all(16 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'Maintenance Summary',
            style: GoogleFonts.inter(
              fontSize: 18 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 4 * zoomLevel),
          Text(
            'Period: ${lastGeneratedMaintenanceReportStartDate} to ${lastGeneratedMaintenanceReportEndDate}',
            style: GoogleFonts.inter(
              fontSize: 10 * zoomLevel,
              color: Tone.fg(Colors.grey[600]),
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Key Metrics Grid
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 4,
            crossAxisSpacing: 12 * zoomLevel,
            mainAxisSpacing: 12 * zoomLevel,
            childAspectRatio: 1.5,
            physics: NeverScrollableScrollPhysics(),
            children: [
              _buildMaintenanceMetricCard(
                'Total Maintenance',
                totalMaintenance.toString(),
                Icons.build,
                Tone.auto(Color(0xFF3498DB)),
                zoomLevel,
              ),
              _buildMaintenanceMetricCard(
                'Completed',
                completedCount.toString(),
                Icons.check_circle,
                Tone.auto(Color(0xFF27AE60)),
                zoomLevel,
              ),
              _buildMaintenanceMetricCard(
                'Overdue',
                overdueCount.toString(),
                Icons.warning,
                Tone.auto(Color(0xFFE74C3C)),
                zoomLevel,
              ),
              _buildMaintenanceMetricCard(
                'Completion Rate',
                '${completionRate.toStringAsFixed(1)}%',
                Icons.trending_up,
                Tone.auto(Color(0xFF9B59B6)),
                zoomLevel,
              ),
            ],
          ),
          SizedBox(height: 16 * zoomLevel),

          // Financial Summary
          Container(
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Color(0xFFF5F5F5)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cost Summary',
                  style: GoogleFonts.inter(
                    fontSize: 12 * zoomLevel,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(Color(0xFF2C3E50)),
                  ),
                ),
                SizedBox(height: 8 * zoomLevel),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildCostMetric(
                      'Total Cost',
                      'R ${totalCost.toStringAsFixed(2)}',
                      Tone.auto(Colors.blue),
                      zoomLevel,
                    ),
                    _buildCostMetric(
                      'Average Cost',
                      'R ${avgCost.toStringAsFixed(2)}',
                      Tone.auto(Colors.green),
                      zoomLevel,
                    ),
                    _buildCostMetric(
                      'Devices Serviced',
                      devicesServiced.toString(),
                      Tone.auto(Colors.orange),
                      zoomLevel,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Status Breakdown
          Text(
            'Status Breakdown',
            style: GoogleFonts.inter(
              fontSize: 12 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 8 * zoomLevel),
          Row(
            children: [
              Expanded(
                child: _buildStatusBar(
                  'Completed',
                  completedCount,
                  totalMaintenance,
                  Tone.auto(Color(0xFF27AE60)),
                  zoomLevel,
                ),
              ),
              SizedBox(width: 8 * zoomLevel),
              Expanded(
                child: _buildStatusBar(
                  'In Progress',
                  stats['in_progress_count'] ?? 0,
                  totalMaintenance,
                  Tone.auto(Color(0xFF3498DB)),
                  zoomLevel,
                ),
              ),
              SizedBox(width: 8 * zoomLevel),
              Expanded(
                child: _buildStatusBar(
                  'Scheduled',
                  stats['scheduled_count'] ?? 0,
                  totalMaintenance,
                  Tone.auto(Color(0xFFF39C12)),
                  zoomLevel,
                ),
              ),
              SizedBox(width: 8 * zoomLevel),
              Expanded(
                child: _buildStatusBar(
                  'Overdue',
                  overdueCount,
                  totalMaintenance,
                  Tone.auto(Color(0xFFE74C3C)),
                  zoomLevel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Page 2: Maintenance by Type
  Widget _buildMaintenanceByTypePage(double zoomLevel) {
    final data = lastGeneratedMaintenanceReportData!;
    final maintenanceByType = data.maintenanceByType;

    return Container(
      color: Tone.bg(Colors.white),
      padding: EdgeInsets.all(16 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Maintenance by Type',
            style: GoogleFonts.inter(
              fontSize: 18 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Table
          Table(
            border: TableBorder.all(color: Tone.bg(Colors.grey[300]), width: 1),
            children: [
              // Header
              TableRow(
                decoration: BoxDecoration(color: Tone.bg(Color(0xFF3498DB))),
                children: [
                  _buildTableHeader('Type', zoomLevel),
                  _buildTableHeader('Category', zoomLevel),
                  _buildTableHeader('Count', zoomLevel),
                  _buildTableHeader('Completed', zoomLevel),
                  _buildTableHeader('Avg Duration', zoomLevel),
                  _buildTableHeader('Avg Cost', zoomLevel),
                ],
              ),
              // Data rows
              ...maintenanceByType.take(15).map((item) {
                return TableRow(
                  children: [
                    _buildTableCell(
                        item['maintenance_type'] ?? 'N/A', zoomLevel),
                    _buildTableCell(
                        _formatCategory(item['category']), zoomLevel),
                    _buildTableCell((item['count'] ?? 0).toString(), zoomLevel),
                    _buildTableCell(
                        (item['completed'] ?? 0).toString(), zoomLevel),
                    _buildTableCell(
                      item['avg_duration'] != null
                          ? '${item['avg_duration'].toStringAsFixed(1)}h'
                          : 'N/A',
                      zoomLevel,
                    ),
                    _buildTableCell(
                      item['avg_cost'] != null
                          ? 'R${item['avg_cost'].toStringAsFixed(0)}'
                          : 'N/A',
                      zoomLevel,
                    ),
                  ],
                );
              }).toList(),
            ],
          ),
        ],
      ),
    );
  }

  // Page 3: Maintenance by Device
  Widget _buildMaintenanceByDevicePage(double zoomLevel) {
    final data = lastGeneratedMaintenanceReportData!;
    final maintenanceByDevice = data.maintenanceByDevice;

    return Container(
      color: Tone.bg(Colors.white),
      padding: EdgeInsets.all(16 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Maintenance by Device',
            style: GoogleFonts.inter(
              fontSize: 18 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Table
          Table(
            border: TableBorder.all(color: Tone.bg(Colors.grey[300]), width: 1),
            children: [
              // Header
              TableRow(
                decoration: BoxDecoration(color: Tone.bg(Color(0xFF3498DB))),
                children: [
                  _buildTableHeader('Device Name', zoomLevel),
                  _buildTableHeader('Device ID', zoomLevel),
                  _buildTableHeader('Total', zoomLevel),
                  _buildTableHeader('Completed', zoomLevel),
                  _buildTableHeader('Overdue', zoomLevel),
                  _buildTableHeader('Avg Cost', zoomLevel),
                ],
              ),
              // Data rows
              ...maintenanceByDevice.take(20).map((item) {
                return TableRow(
                  children: [
                    _buildTableCell(item['device_name'] ?? 'N/A', zoomLevel),
                    _buildTableCell(item['device_id'] ?? 'N/A', zoomLevel),
                    _buildTableCell(
                        (item['maintenance_count'] ?? 0).toString(), zoomLevel),
                    _buildTableCell(
                        (item['completed_count'] ?? 0).toString(), zoomLevel),
                    _buildTableCell(
                      (item['overdue_count'] ?? 0).toString(),
                      zoomLevel,
                    ),
                    _buildTableCell(
                      item['avg_cost'] != null
                          ? 'R${item['avg_cost'].toStringAsFixed(0)}'
                          : 'N/A',
                      zoomLevel,
                    ),
                  ],
                );
              }).toList(),
            ],
          ),
        ],
      ),
    );
  }

  // Page 4: Cost Analysis
  Widget _buildMaintenanceCostAnalysisPage(double zoomLevel) {
    final data = lastGeneratedMaintenanceReportData!;
    final costAnalysis = data.costAnalysis;
    final durationAnalysis = data.durationAnalysis;

    final totalEstimated =
        (costAnalysis['total_estimated_cost'] ?? 0.0).toDouble();
    final totalActual = (costAnalysis['total_actual_cost'] ?? 0.0).toDouble();
    final variance = (costAnalysis['total_cost_variance'] ?? 0.0).toDouble();
    final overBudget = costAnalysis['over_budget_count'] ?? 0;

    return Container(
      color: Tone.bg(Colors.white),
      padding: EdgeInsets.all(16 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cost & Duration Analysis',
            style: GoogleFonts.inter(
              fontSize: 18 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Cost Analysis Section
          Container(
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Color(0xFFF8F9FA)),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Tone.bg(Colors.grey[300])),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cost Analysis',
                  style: GoogleFonts.inter(
                    fontSize: 14 * zoomLevel,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(Color(0xFF2C3E50)),
                  ),
                ),
                SizedBox(height: 12 * zoomLevel),
                Row(
                  children: [
                    Expanded(
                      child: _buildAnalysisMetric(
                        'Estimated Cost',
                        'R ${totalEstimated.toStringAsFixed(2)}',
                        Tone.auto(Colors.blue),
                        zoomLevel,
                      ),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildAnalysisMetric(
                        'Actual Cost',
                        'R ${totalActual.toStringAsFixed(2)}',
                        Tone.auto(Colors.green),
                        zoomLevel,
                      ),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildAnalysisMetric(
                        'Variance',
                        'R ${variance.toStringAsFixed(2)}',
                        variance > 0
                            ? Tone.auto(Colors.red)
                            : Tone.auto(Colors.green),
                        zoomLevel,
                      ),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildAnalysisMetric(
                        'Over Budget',
                        overBudget.toString(),
                        Tone.auto(Colors.orange),
                        zoomLevel,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Duration Analysis Section
          Container(
            padding: EdgeInsets.all(12 * zoomLevel),
            decoration: BoxDecoration(
              color: Tone.bg(Color(0xFFF8F9FA)),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Tone.bg(Colors.grey[300])),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Duration Analysis',
                  style: GoogleFonts.inter(
                    fontSize: 14 * zoomLevel,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(Color(0xFF2C3E50)),
                  ),
                ),
                SizedBox(height: 12 * zoomLevel),
                Row(
                  children: [
                    Expanded(
                      child: _buildAnalysisMetric(
                        'Avg Estimated',
                        '${(durationAnalysis['avg_estimated_duration'] ?? 0.0).toStringAsFixed(1)}h',
                        Tone.auto(Colors.blue),
                        zoomLevel,
                      ),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildAnalysisMetric(
                        'Avg Actual',
                        '${(durationAnalysis['avg_actual_duration'] ?? 0.0).toStringAsFixed(1)}h',
                        Tone.auto(Colors.green),
                        zoomLevel,
                      ),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildAnalysisMetric(
                        'Total Hours',
                        '${(durationAnalysis['total_hours_spent'] ?? 0.0).toStringAsFixed(1)}h',
                        Tone.auto(Colors.purple),
                        zoomLevel,
                      ),
                    ),
                    SizedBox(width: 8 * zoomLevel),
                    Expanded(
                      child: _buildAnalysisMetric(
                        'Over Time',
                        (durationAnalysis['over_time_count'] ?? 0).toString(),
                        Tone.auto(Colors.orange),
                        zoomLevel,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Page 5: Maintenance Trends
  Widget _buildMaintenanceTrendsPage(double zoomLevel) {
    final data = lastGeneratedMaintenanceReportData!;
    final monthlyTrend = data.monthlyTrend;
    final maintenanceByPriority = data.maintenanceByPriority;

    return Container(
      color: Tone.bg(Colors.white),
      padding: EdgeInsets.all(16 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Maintenance Trends',
            style: GoogleFonts.inter(
              fontSize: 18 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Monthly Trend Table
          Text(
            'Monthly Trend',
            style: GoogleFonts.inter(
              fontSize: 12 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 8 * zoomLevel),
          Table(
            border: TableBorder.all(color: Tone.bg(Colors.grey[300]), width: 1),
            children: [
              TableRow(
                decoration: BoxDecoration(color: Tone.bg(Color(0xFF3498DB))),
                children: [
                  _buildTableHeader('Month', zoomLevel),
                  _buildTableHeader('Total', zoomLevel),
                  _buildTableHeader('Completed', zoomLevel),
                  _buildTableHeader('Avg Cost', zoomLevel),
                  _buildTableHeader('Avg Duration', zoomLevel),
                ],
              ),
              ...monthlyTrend.take(12).map((item) {
                return TableRow(
                  children: [
                    _buildTableCell(item['month'] ?? 'N/A', zoomLevel),
                    _buildTableCell((item['count'] ?? 0).toString(), zoomLevel),
                    _buildTableCell(
                        (item['completed'] ?? 0).toString(), zoomLevel),
                    _buildTableCell(
                      item['avg_cost'] != null
                          ? 'R${item['avg_cost'].toStringAsFixed(0)}'
                          : 'N/A',
                      zoomLevel,
                    ),
                    _buildTableCell(
                      item['avg_duration'] != null
                          ? '${item['avg_duration'].toStringAsFixed(1)}h'
                          : 'N/A',
                      zoomLevel,
                    ),
                  ],
                );
              }).toList(),
            ],
          ),
          SizedBox(height: 16 * zoomLevel),

          // Priority Breakdown
          Text(
            'Priority Distribution',
            style: GoogleFonts.inter(
              fontSize: 12 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 8 * zoomLevel),
          Wrap(
            spacing: 12 * zoomLevel,
            runSpacing: 8 * zoomLevel,
            children: maintenanceByPriority.map((item) {
              return _buildPriorityBadge(
                _formatPriority(item['priority']),
                item['count'] ?? 0,
                _getPriorityColor(item['priority']),
                zoomLevel,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Page 6: Recent Completed Maintenance
  Widget _buildRecentCompletedMaintenancePage(double zoomLevel) {
    final data = lastGeneratedMaintenanceReportData!;
    final recentCompleted = data.recentCompleted;

    return Container(
      color: Tone.bg(Colors.white),
      padding: EdgeInsets.all(16 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Completed Maintenance',
            style: GoogleFonts.inter(
              fontSize: 18 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: Tone.fg(Color(0xFF2C3E50)),
            ),
          ),
          SizedBox(height: 16 * zoomLevel),

          // Table
          Table(
            border: TableBorder.all(color: Tone.bg(Colors.grey[300]), width: 1),
            children: [
              TableRow(
                decoration: BoxDecoration(color: Tone.bg(Color(0xFF27AE60))),
                children: [
                  _buildTableHeader('Device', zoomLevel),
                  _buildTableHeader('Type', zoomLevel),
                  _buildTableHeader('Completed', zoomLevel),
                  _buildTableHeader('Duration', zoomLevel),
                  _buildTableHeader('Cost', zoomLevel),
                  _buildTableHeader('Outcome', zoomLevel),
                ],
              ),
              ...recentCompleted.take(20).map((item) {
                final completedAt =
                    item['actual_end_date'] ?? item['scheduled_date'];
                return TableRow(
                  children: [
                    _buildTableCell(item['device_name'] ?? 'N/A', zoomLevel),
                    _buildTableCell(
                        item['maintenance_type'] ?? 'N/A', zoomLevel),
                    _buildTableCell(
                      completedAt != null
                          ? completedAt.toString().substring(0, 10)
                          : 'N/A',
                      zoomLevel,
                    ),
                    _buildTableCell(
                      item['actual_duration_hours'] != null
                          ? '${item['actual_duration_hours'].toStringAsFixed(1)}h'
                          : 'N/A',
                      zoomLevel,
                    ),
                    _buildTableCell(
                      item['actual_cost'] != null
                          ? 'R${item['actual_cost'].toStringAsFixed(0)}'
                          : 'N/A',
                      zoomLevel,
                    ),
                    _buildTableCell(_formatOutcome(item['outcome']), zoomLevel),
                  ],
                );
              }).toList(),
            ],
          ),
        ],
      ),
    );
  }

  // Page 7: Upcoming Maintenance
  Widget _buildUpcomingMaintenancePage(double zoomLevel) {
    final data = lastGeneratedMaintenanceReportData!;
    final upcomingMaintenance = data.upcomingMaintenance;

    return Container(
      color: Tone.bg(Colors.white),
      padding: EdgeInsets.all(16 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule,
                  color: Tone.fg(Color(0xFF3498DB)), size: 20 * zoomLevel),
              SizedBox(width: 8 * zoomLevel),
              Text(
                'Upcoming Maintenance (Next 30 Days)',
                style: GoogleFonts.inter(
                  fontSize: 18 * zoomLevel,
                  fontWeight: FontWeight.bold,
                  color: Tone.fg(Color(0xFF2C3E50)),
                ),
              ),
            ],
          ),
          SizedBox(height: 16 * zoomLevel),

          // Table
          if (upcomingMaintenance.isEmpty)
            Container(
              padding: EdgeInsets.all(24 * zoomLevel),
              alignment: Alignment.center,
              child: Text(
                'No upcoming maintenance scheduled',
                style: GoogleFonts.inter(
                  fontSize: 12 * zoomLevel,
                  color: Tone.fg(Colors.grey[600]),
                ),
              ),
            )
          else
            Table(
              border:
                  TableBorder.all(color: Tone.bg(Colors.grey[300]), width: 1),
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Tone.bg(Color(0xFF3498DB))),
                  children: [
                    _buildTableHeader('Device', zoomLevel),
                    _buildTableHeader('Type', zoomLevel),
                    _buildTableHeader('Scheduled', zoomLevel),
                    _buildTableHeader('Priority', zoomLevel),
                    _buildTableHeader('Est. Cost', zoomLevel),
                    _buildTableHeader('Est. Duration', zoomLevel),
                  ],
                ),
                ...upcomingMaintenance.map((item) {
                  return TableRow(
                    children: [
                      _buildTableCell(item['device_name'] ?? 'N/A', zoomLevel),
                      _buildTableCell(
                          item['maintenance_type'] ?? 'N/A', zoomLevel),
                      _buildTableCell(
                        item['scheduled_date'] != null
                            ? item['scheduled_date'].toString().substring(0, 10)
                            : 'N/A',
                        zoomLevel,
                      ),
                      _buildTableCell(
                          _formatPriority(item['priority']), zoomLevel),
                      _buildTableCell(
                        item['estimated_cost'] != null
                            ? 'R${item['estimated_cost'].toStringAsFixed(0)}'
                            : 'N/A',
                        zoomLevel,
                      ),
                      _buildTableCell(
                        item['estimated_duration_hours'] != null
                            ? '${item['estimated_duration_hours'].toStringAsFixed(1)}h'
                            : 'N/A',
                        zoomLevel,
                      ),
                    ],
                  );
                }).toList(),
              ],
            ),
        ],
      ),
    );
  }

  // Page 8: Overdue Maintenance
  Widget _buildOverdueMaintenancePage(double zoomLevel) {
    final data = lastGeneratedMaintenanceReportData!;
    final overdueMaintenance = data.overdueMaintenance;

    return Container(
      color: Tone.bg(Colors.white),
      padding: EdgeInsets.all(16 * zoomLevel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning,
                  color: Tone.fg(Color(0xFFE74C3C)), size: 20 * zoomLevel),
              SizedBox(width: 8 * zoomLevel),
              Text(
                'Overdue Maintenance - Requires Immediate Attention',
                style: GoogleFonts.inter(
                  fontSize: 18 * zoomLevel,
                  fontWeight: FontWeight.bold,
                  color: Tone.fg(Color(0xFFE74C3C)),
                ),
              ),
            ],
          ),
          SizedBox(height: 16 * zoomLevel),

          // Table
          if (overdueMaintenance.isEmpty)
            Container(
              padding: EdgeInsets.all(24 * zoomLevel),
              alignment: Alignment.center,
              child: Column(
                children: [
                  Icon(Icons.check_circle,
                      color: Tone.fg(Color(0xFF27AE60)), size: 40 * zoomLevel),
                  SizedBox(height: 8 * zoomLevel),
                  Text(
                    'No overdue maintenance - All on track!',
                    style: GoogleFonts.inter(
                      fontSize: 14 * zoomLevel,
                      color: Tone.fg(Color(0xFF27AE60)),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            Table(
              border:
                  TableBorder.all(color: Tone.bg(Colors.grey[300]), width: 1),
              children: [
                TableRow(
                  decoration: BoxDecoration(color: Tone.bg(Color(0xFFE74C3C))),
                  children: [
                    _buildTableHeader('Device', zoomLevel),
                    _buildTableHeader('Type', zoomLevel),
                    _buildTableHeader('Scheduled', zoomLevel),
                    _buildTableHeader('Days Overdue', zoomLevel),
                    _buildTableHeader('Priority', zoomLevel),
                  ],
                ),
                ...overdueMaintenance.map((item) {
                  final daysOverdue = (item['days_overdue'] ?? 0).toInt();
                  return TableRow(
                    decoration: BoxDecoration(
                      color: daysOverdue > 7
                          ? Tone.bg(Colors.red).withValues(alpha: 0.1)
                          : Tone.bg(Colors.orange).withValues(alpha: 0.1),
                    ),
                    children: [
                      _buildTableCell(item['device_name'] ?? 'N/A', zoomLevel),
                      _buildTableCell(
                          item['maintenance_type'] ?? 'N/A', zoomLevel),
                      _buildTableCell(
                        item['scheduled_date'] != null
                            ? item['scheduled_date'].toString().substring(0, 10)
                            : 'N/A',
                        zoomLevel,
                      ),
                      _buildTableCell(
                        '$daysOverdue days',
                        zoomLevel,
                      ),
                      _buildTableCell(
                          _formatPriority(item['priority']), zoomLevel),
                    ],
                  );
                }).toList(),
              ],
            ),
        ],
      ),
    );
  }

  // Helper widgets for Maintenance Report pages
  Widget _buildMaintenanceMetricCard(String label, String value, IconData icon,
      Color color, double zoomLevel) {
    return Container(
      padding: EdgeInsets.all(10 * zoomLevel),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20 * zoomLevel, color: color),
          SizedBox(height: 6 * zoomLevel),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 16 * zoomLevel,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 2 * zoomLevel),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 8 * zoomLevel,
              color: Tone.fg(Colors.grey[600]),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCostMetric(
      String label, String value, Color color, double zoomLevel) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14 * zoomLevel,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        SizedBox(height: 4 * zoomLevel),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 9 * zoomLevel,
            color: Tone.fg(Colors.grey[600]),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBar(
      String label, int count, int total, Color color, double zoomLevel) {
    final percentage = total > 0 ? (count / total * 100) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 8 * zoomLevel,
            fontWeight: FontWeight.w600,
            color: Tone.fg(Colors.black87),
          ),
        ),
        SizedBox(height: 4 * zoomLevel),
        Container(
          height: 20 * zoomLevel,
          decoration: BoxDecoration(
            color: Tone.bg(Colors.grey[200]),
            borderRadius: BorderRadius.circular(4),
          ),
          child: FractionallySizedBox(
            widthFactor: percentage / 100,
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
              alignment: Alignment.center,
              child: Text(
                '$count',
                style: GoogleFonts.inter(
                  fontSize: 8 * zoomLevel,
                  fontWeight: FontWeight.bold,
                  color: Tone.fg(Colors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalysisMetric(
      String label, String value, Color color, double zoomLevel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 8 * zoomLevel,
            color: Tone.fg(Colors.grey[600]),
          ),
        ),
        SizedBox(height: 4 * zoomLevel),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12 * zoomLevel,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildPriorityBadge(
      String priority, int count, Color color, double zoomLevel) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12 * zoomLevel,
        vertical: 6 * zoomLevel,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            priority,
            style: GoogleFonts.inter(
              fontSize: 10 * zoomLevel,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          SizedBox(width: 8 * zoomLevel),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 6 * zoomLevel,
              vertical: 2 * zoomLevel,
            ),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              count.toString(),
              style: GoogleFonts.inter(
                fontSize: 8 * zoomLevel,
                fontWeight: FontWeight.bold,
                color: Tone.fg(Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatCategory(dynamic category) {
    if (category == null) return 'N/A';
    return category.toString().split('_').map((e) => e.capitalize()).join(' ');
  }

  String _formatPriority(dynamic priority) {
    if (priority == null) return 'Normal';
    return priority.toString().capitalize();
  }

  String _formatOutcome(dynamic outcome) {
    if (outcome == null) return 'N/A';
    return outcome.toString().split('_').map((e) => e.capitalize()).join(' ');
  }

  Color _getPriorityColor(dynamic priority) {
    switch (priority?.toString().toLowerCase()) {
      case 'emergency':
        return Tone.auto(Color(0xFF8B0000));
      case 'critical':
        return Tone.auto(Color(0xFFE74C3C));
      case 'high':
        return Tone.auto(Color(0xFFF39C12));
      case 'normal':
        return Tone.auto(Color(0xFF3498DB));
      case 'low':
        return Tone.auto(Color(0xFF95A5A6));
      default:
        return Tone.auto(Color(0xFF3498DB));
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}

/// Applies the shared phone field treatment to existing non-FormField controls.
class _ReportFormSurface extends StatelessWidget {
  const _ReportFormSurface(
      {required this.child, this.padding, this.decoration});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Decoration? decoration;

  @override
  Widget build(BuildContext context) {
    if (!isPhoneLayout(context)) {
      return Container(padding: padding, decoration: decoration, child: child);
    }
    return InputDecorator(
      decoration:
          mobileInputDecoration(context, const InputDecoration(isDense: true)),
      child: child,
    );
  }
}

class _ReportOptionSurface extends StatelessWidget {
  const _ReportOptionSurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => isPhoneLayout(context)
      ? Material(type: MaterialType.transparency, child: child)
      : child;
}
