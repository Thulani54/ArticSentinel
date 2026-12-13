import '../ice_output/ice_output_card.dart';
import '../services/api_auth.dart';
import '../ice_output/ice_output.dart';
import '../widgets/app_tone.dart';
import '../device_journal/bottle_scan_history.dart';
import '../services/offline_read_client.dart';
import '../widgets/offline_snapshot_banner.dart';
import '../widgets/app_empty_state.dart';
import '../gasmon/gas_core.dart' show isGasCylinderType;
import '../gasmon/gas_dashboard_card.dart';
import '../models/device.dart' as app;
import '../gasmon/gas_widgets.dart';
import '../widgets/mobile_screen.dart';
import '../gasmon/gas_theme.dart';
import '../widgets/mobile_forms.dart';
import 'dart:async';
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../constants/Constants.dart';
import '../widgets/compact_header.dart';

// Fixed model classes with proper type handling

class DeviceAnalytics {
  final TemperatureAnalytics temperatureAnalytics;
  final EnhancedTemperatureAnalytics enhancedTemperatureAnalytics;
  final CompressorAnalytics compressorAnalytics;
  final EnhancedCompressorAnalytics enhancedCompressorAnalytics;
  final DoorAnalytics doorAnalytics;
  final IceAnalytics iceAnalytics;
  final PowerConsumptionAnalytics powerConsumptionAnalytics;
  final PressureAnalytics pressureAnalytics;
  final EnhancedPressureAnalytics enhancedPressureAnalytics;
  final TemperatureStabilityAnalytics temperatureStabilityAnalytics;
  final OperationalCyclesAnalytics operationalCyclesAnalytics;
  final EnergyEfficiencyAnalytics energyEfficiencyAnalytics;
  final MaintenanceIndicatorsAnalytics maintenanceIndicatorsAnalytics;
  final PhaseBalanceAnalytics phaseBalanceAnalytics;
  final CorrelationsAnalytics correlationsAnalytics;
  final DailySummaryAnalytics dailySummaryAnalytics;
  final PeakPerformanceAnalytics peakPerformanceAnalytics;
  final RealTimeInsights realTimeInsights;

  DeviceAnalytics({
    required this.temperatureAnalytics,
    required this.enhancedTemperatureAnalytics,
    required this.compressorAnalytics,
    required this.enhancedCompressorAnalytics,
    required this.doorAnalytics,
    required this.iceAnalytics,
    required this.powerConsumptionAnalytics,
    required this.pressureAnalytics,
    required this.enhancedPressureAnalytics,
    required this.temperatureStabilityAnalytics,
    required this.operationalCyclesAnalytics,
    required this.energyEfficiencyAnalytics,
    required this.maintenanceIndicatorsAnalytics,
    required this.phaseBalanceAnalytics,
    required this.correlationsAnalytics,
    required this.dailySummaryAnalytics,
    required this.peakPerformanceAnalytics,
    required this.realTimeInsights,
  });

  factory DeviceAnalytics.fromJson(Map<String, dynamic> json) {
    return DeviceAnalytics(
      temperatureAnalytics:
          TemperatureAnalytics.fromJson(json['temperature_analytics'] ?? {}),
      enhancedTemperatureAnalytics: EnhancedTemperatureAnalytics.fromJson(
          json['enhanced_temperature_analytics'] ?? {}),
      compressorAnalytics:
          CompressorAnalytics.fromJson(json['compressor_analytics'] ?? {}),
      enhancedCompressorAnalytics: EnhancedCompressorAnalytics.fromJson(
          json['enhanced_compressor_analytics'] ?? {}),
      doorAnalytics: DoorAnalytics.fromJson(json['door_analytics'] ?? {}),
      iceAnalytics: IceAnalytics.fromJson(json['ice_analytics'] ?? {}),
      powerConsumptionAnalytics: PowerConsumptionAnalytics.fromJson(
          json['power_consumption_analytics'] ?? {}),
      pressureAnalytics:
          PressureAnalytics.fromJson(json['pressure_analytics'] ?? {}),
      enhancedPressureAnalytics: EnhancedPressureAnalytics.fromJson(
          json['enhanced_pressure_analytics'] ?? {}),
      temperatureStabilityAnalytics: TemperatureStabilityAnalytics.fromJson(
          json['temperature_stability_analytics'] ?? {}),
      operationalCyclesAnalytics: OperationalCyclesAnalytics.fromJson(
          json['operational_cycles_analytics'] ?? {}),
      energyEfficiencyAnalytics: EnergyEfficiencyAnalytics.fromJson(
          json['energy_efficiency_analytics'] ?? {}),
      maintenanceIndicatorsAnalytics: MaintenanceIndicatorsAnalytics.fromJson(
          json['maintenance_indicators_analytics'] ?? {}),
      phaseBalanceAnalytics:
          PhaseBalanceAnalytics.fromJson(json['phase_balance_analytics'] ?? {}),
      correlationsAnalytics:
          CorrelationsAnalytics.fromJson(json['correlations_analytics'] ?? {}),
      dailySummaryAnalytics:
          DailySummaryAnalytics.fromJson(json['daily_summary_analytics'] ?? {}),
      peakPerformanceAnalytics: PeakPerformanceAnalytics.fromJson(
          json['peak_performance_analytics'] ?? {}),
      realTimeInsights:
          RealTimeInsights.fromJson(json['real_time_insights'] ?? {}),
    );
  }
}

// Helper function for safe list conversion
List<T> _fromDynamicList<T>(dynamic list, T Function(dynamic) converter) {
  if (list == null) return [];
  if (list is List) {
    return list.map(converter).toList();
  }
  return [];
}

// Enhanced Temperature Analytics with timestamps
class EnhancedTemperatureAnalytics {
  final double minTemperature;
  final double maxTemperature;
  final double avgTemperature;
  final double temperatureVariance;
  final int totalReadings;
  final String? minTempTimestamp;
  final String? maxTempTimestamp;

  // Air temperature fields
  final double minAirTemperature;
  final double maxAirTemperature;
  final double avgAirTemperature;
  final double airTemperatureVariance;
  final String? minAirTempTimestamp;
  final String? maxAirTempTimestamp;

  // Coil temperature fields
  final double minCoilTemperature;
  final double maxCoilTemperature;
  final double avgCoilTemperature;
  final double coilTemperatureVariance;
  final String? minCoilTempTimestamp;
  final String? maxCoilTempTimestamp;

  // Drain temperature fields
  final double minDrainTemperature;
  final double maxDrainTemperature;
  final double avgDrainTemperature;
  final double drainTemperatureVariance;
  final String? minDrainTempTimestamp;
  final String? maxDrainTempTimestamp;

  EnhancedTemperatureAnalytics({
    required this.minTemperature,
    required this.maxTemperature,
    required this.avgTemperature,
    required this.temperatureVariance,
    required this.totalReadings,
    this.minTempTimestamp,
    this.maxTempTimestamp,
    required this.minAirTemperature,
    required this.maxAirTemperature,
    required this.avgAirTemperature,
    required this.airTemperatureVariance,
    this.minAirTempTimestamp,
    this.maxAirTempTimestamp,
    required this.minCoilTemperature,
    required this.maxCoilTemperature,
    required this.avgCoilTemperature,
    required this.coilTemperatureVariance,
    this.minCoilTempTimestamp,
    this.maxCoilTempTimestamp,
    required this.minDrainTemperature,
    required this.maxDrainTemperature,
    required this.avgDrainTemperature,
    required this.drainTemperatureVariance,
    this.minDrainTempTimestamp,
    this.maxDrainTempTimestamp,
  });

  factory EnhancedTemperatureAnalytics.fromJson(Map<String, dynamic> json) {
    return EnhancedTemperatureAnalytics(
      minTemperature: (json['min_temperature'] ?? 0.0).toDouble(),
      maxTemperature: (json['max_temperature'] ?? 0.0).toDouble(),
      avgTemperature: (json['avg_temperature'] ?? 0.0).toDouble(),
      temperatureVariance: (json['temperature_variance'] ?? 0.0).toDouble(),
      totalReadings: json['total_readings'] ?? 0,
      minTempTimestamp: json['min_temp_timestamp'],
      maxTempTimestamp: json['max_temp_timestamp'],

      // Air temperature mappings
      minAirTemperature: (json['min_air_temperature'] ?? 0.0).toDouble(),
      maxAirTemperature: (json['max_air_temperature'] ?? 0.0).toDouble(),
      avgAirTemperature: (json['avg_air_temperature'] ?? 0.0).toDouble(),
      airTemperatureVariance:
          (json['air_temperature_variance'] ?? 0.0).toDouble(),
      minAirTempTimestamp: json['min_air_temp_timestamp'],
      maxAirTempTimestamp: json['max_air_temp_timestamp'],

      // Coil temperature mappings
      minCoilTemperature: (json['min_coil_temperature'] ?? 0.0).toDouble(),
      maxCoilTemperature: (json['max_coil_temperature'] ?? 0.0).toDouble(),
      avgCoilTemperature: (json['avg_coil_temperature'] ?? 0.0).toDouble(),
      coilTemperatureVariance:
          (json['coil_temperature_variance'] ?? 0.0).toDouble(),
      minCoilTempTimestamp: json['min_coil_temp_timestamp'],
      maxCoilTempTimestamp: json['max_coil_temp_timestamp'],

      // Drain temperature mappings
      minDrainTemperature: (json['min_drain_temperature'] ?? 0.0).toDouble(),
      maxDrainTemperature: (json['max_drain_temperature'] ?? 0.0).toDouble(),
      avgDrainTemperature: (json['avg_drain_temperature'] ?? 0.0).toDouble(),
      drainTemperatureVariance:
          (json['drain_temperature_variance'] ?? 0.0).toDouble(),
      minDrainTempTimestamp: json['min_drain_temp_timestamp'],
      maxDrainTempTimestamp: json['max_drain_temp_timestamp'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'min_temperature': minTemperature,
      'max_temperature': maxTemperature,
      'avg_temperature': avgTemperature,
      'temperature_variance': temperatureVariance,
      'total_readings': totalReadings,
      'min_temp_timestamp': minTempTimestamp,
      'max_temp_timestamp': maxTempTimestamp,
      'min_air_temperature': minAirTemperature,
      'max_air_temperature': maxAirTemperature,
      'avg_air_temperature': avgAirTemperature,
      'air_temperature_variance': airTemperatureVariance,
      'min_air_temp_timestamp': minAirTempTimestamp,
      'max_air_temp_timestamp': maxAirTempTimestamp,
      'min_coil_temperature': minCoilTemperature,
      'max_coil_temperature': maxCoilTemperature,
      'avg_coil_temperature': avgCoilTemperature,
      'coil_temperature_variance': coilTemperatureVariance,
      'min_coil_temp_timestamp': minCoilTempTimestamp,
      'max_coil_temp_timestamp': maxCoilTempTimestamp,
      'min_drain_temperature': minDrainTemperature,
      'max_drain_temperature': maxDrainTemperature,
      'avg_drain_temperature': avgDrainTemperature,
      'drain_temperature_variance': drainTemperatureVariance,
      'min_drain_temp_timestamp': minDrainTempTimestamp,
      'max_drain_temp_timestamp': maxDrainTempTimestamp,
    };
  }
}

// Enhanced Pressure Analytics with timestamps
class EnhancedPressureAnalytics {
  final double minPressureLow;
  final double maxPressureLow;
  final double minPressureHigh;
  final double maxPressureHigh;
  final double avgPressureLow;
  final double avgPressureHigh;
  final double avgPressureDifferential;
  final int totalReadings;
  final String? minPressureLowTimestamp;
  final String? maxPressureLowTimestamp;
  final String? minPressureHighTimestamp;
  final String? maxPressureHighTimestamp;

  EnhancedPressureAnalytics({
    required this.minPressureLow,
    required this.maxPressureLow,
    required this.minPressureHigh,
    required this.maxPressureHigh,
    required this.avgPressureLow,
    required this.avgPressureHigh,
    required this.avgPressureDifferential,
    required this.totalReadings,
    this.minPressureLowTimestamp,
    this.maxPressureLowTimestamp,
    this.minPressureHighTimestamp,
    this.maxPressureHighTimestamp,
  });

  factory EnhancedPressureAnalytics.fromJson(Map<String, dynamic> json) {
    return EnhancedPressureAnalytics(
      minPressureLow: (json['min_pressure_low'] ?? 0.0).toDouble(),
      maxPressureLow: (json['max_pressure_low'] ?? 0.0).toDouble(),
      minPressureHigh: (json['min_pressure_high'] ?? 0.0).toDouble(),
      maxPressureHigh: (json['max_pressure_high'] ?? 0.0).toDouble(),
      avgPressureLow: (json['avg_pressure_low'] ?? 0.0).toDouble(),
      avgPressureHigh: (json['avg_pressure_high'] ?? 0.0).toDouble(),
      avgPressureDifferential:
          (json['avg_pressure_differential'] ?? 0.0).toDouble(),
      totalReadings: json['total_readings'] ?? 0,
      minPressureLowTimestamp: json['min_pressure_low_timestamp'],
      maxPressureLowTimestamp: json['max_pressure_low_timestamp'],
      minPressureHighTimestamp: json['min_pressure_high_timestamp'],
      maxPressureHighTimestamp: json['max_pressure_high_timestamp'],
    );
  }
}

// Enhanced Compressor Analytics with comprehensive operational data
class EnhancedCompressorAnalytics {
  final CompressorCurrentStatus currentStatus;
  final CompressorAnalyticsData analytics;
  final CompressorStatistics statistics;

  EnhancedCompressorAnalytics({
    required this.currentStatus,
    required this.analytics,
    required this.statistics,
  });

  factory EnhancedCompressorAnalytics.fromJson(Map<String, dynamic> json) {
    return EnhancedCompressorAnalytics(
      currentStatus:
          CompressorCurrentStatus.fromJson(json['current_status'] ?? {}),
      analytics: CompressorAnalyticsData.fromJson(json['analytics'] ?? {}),
      statistics: CompressorStatistics.fromJson(json['statistics'] ?? {}),
    );
  }
}

class CompressorCurrentStatus {
  final bool isRunning;
  final double currentAmpPh1;
  final double currentAmpPh2;
  final double currentAmpPh3;
  final double currentTotalAmps;
  final String? lastReadingTime;

  CompressorCurrentStatus({
    required this.isRunning,
    required this.currentAmpPh1,
    required this.currentAmpPh2,
    required this.currentAmpPh3,
    required this.currentTotalAmps,
    this.lastReadingTime,
  });

  factory CompressorCurrentStatus.fromJson(Map<String, dynamic> json) {
    return CompressorCurrentStatus(
      isRunning: json['is_running'] ?? false,
      currentAmpPh1: (json['current_amp_ph1'] ?? 0.0).toDouble(),
      currentAmpPh2: (json['current_amp_ph2'] ?? 0.0).toDouble(),
      currentAmpPh3: (json['current_amp_ph3'] ?? 0.0).toDouble(),
      currentTotalAmps: (json['current_total_amps'] ?? 0.0).toDouble(),
      lastReadingTime: json['last_reading_time'],
    );
  }
}

class CompressorAnalyticsData {
  final double minTotalAmps;
  final double maxTotalAmps;
  final double avgTotalAmps;
  final double avgAmpsWhenRunning;
  final String? minAmpTimestamp;
  final double minAmpValue;
  final bool compStateAtMinAmp;
  final String? maxAmpTimestamp;
  final double maxAmpValue;
  final bool compStateAtMaxAmp;
  final String? lastOffStart;
  final double lastOffDurationMinutes;
  final String? lastOnStart;
  final double lastOnDurationMinutes;
  final double longestOnDurationMinutes;
  final String? longestOnStart;
  final double currentStateDurationMinutes;

  // New fields for additional cycle analytics
  final double shortestOnDurationMinutes;
  final String? shortestOnStart;
  final double longestOffDurationMinutes;
  final String? longestOffStart;
  final double shortestOffDurationMinutes;
  final String? shortestOffStart;
  final String? lastOnWhileOffStart;
  final double lastOnDurationWhileOffMinutes;

  CompressorAnalyticsData({
    required this.minTotalAmps,
    required this.maxTotalAmps,
    required this.avgTotalAmps,
    required this.avgAmpsWhenRunning,
    this.minAmpTimestamp,
    required this.minAmpValue,
    required this.compStateAtMinAmp,
    this.maxAmpTimestamp,
    required this.maxAmpValue,
    required this.compStateAtMaxAmp,
    this.lastOffStart,
    required this.lastOffDurationMinutes,
    this.lastOnStart,
    required this.lastOnDurationMinutes,
    required this.longestOnDurationMinutes,
    this.longestOnStart,
    required this.currentStateDurationMinutes,
    // New parameters
    required this.shortestOnDurationMinutes,
    this.shortestOnStart,
    required this.longestOffDurationMinutes,
    this.longestOffStart,
    required this.shortestOffDurationMinutes,
    this.shortestOffStart,
    this.lastOnWhileOffStart,
    required this.lastOnDurationWhileOffMinutes,
  });

  factory CompressorAnalyticsData.fromJson(Map<String, dynamic> json) {
    return CompressorAnalyticsData(
      minTotalAmps: (json['min_total_amps'] ?? 0.0).toDouble(),
      maxTotalAmps: (json['max_total_amps'] ?? 0.0).toDouble(),
      avgTotalAmps: (json['avg_total_amps'] ?? 0.0).toDouble(),
      avgAmpsWhenRunning: (json['avg_amps_when_running'] ?? 0.0).toDouble(),
      minAmpTimestamp: json['min_amp_timestamp'],
      minAmpValue: (json['min_amp_value'] ?? 0.0).toDouble(),
      compStateAtMinAmp: json['comp_state_at_min_amp'] ?? false,
      maxAmpTimestamp: json['max_amp_timestamp'],
      maxAmpValue: (json['max_amp_value'] ?? 0.0).toDouble(),
      compStateAtMaxAmp: json['comp_state_at_max_amp'] ?? false,
      lastOffStart: json['last_off_start'],
      lastOffDurationMinutes:
          (json['last_off_duration_minutes'] ?? 0.0).toDouble(),
      lastOnStart: json['last_on_start'],
      lastOnDurationMinutes:
          (json['last_on_duration_minutes'] ?? 0.0).toDouble(),
      longestOnDurationMinutes:
          (json['longest_on_duration_minutes'] ?? 0.0).toDouble(),
      longestOnStart: json['longest_on_start'],
      currentStateDurationMinutes:
          (json['current_state_duration_minutes'] ?? 0.0).toDouble(),
      // New field mappings
      shortestOnDurationMinutes:
          (json['shortest_on_duration_minutes'] ?? 0.0).toDouble(),
      shortestOnStart: json['shortest_on_start'],
      longestOffDurationMinutes:
          (json['longest_off_duration_minutes'] ?? 0.0).toDouble(),
      longestOffStart: json['longest_off_start'],
      shortestOffDurationMinutes:
          (json['shortest_off_duration_minutes'] ?? 0.0).toDouble(),
      shortestOffStart: json['shortest_off_start'],
      lastOnWhileOffStart: json['last_on_while_off_start'],
      lastOnDurationWhileOffMinutes:
          (json['last_on_duration_while_off_minutes'] ?? 0.0).toDouble(),
    );
  }
}

class CompressorStatistics {
  final int totalOnReadings;
  final int totalOffReadings;
  final int totalReadings;
  final double dutyCyclePercentage;
  final int totalStartCycles;
  final int totalStopCycles;
  final double avgRunningAmps;
  final double ampVarianceWhenRunning;

  CompressorStatistics({
    required this.totalOnReadings,
    required this.totalOffReadings,
    required this.totalReadings,
    required this.dutyCyclePercentage,
    required this.totalStartCycles,
    required this.totalStopCycles,
    required this.avgRunningAmps,
    required this.ampVarianceWhenRunning,
  });

  factory CompressorStatistics.fromJson(Map<String, dynamic> json) {
    return CompressorStatistics(
      totalOnReadings: json['total_on_readings'] ?? 0,
      totalOffReadings: json['total_off_readings'] ?? 0,
      totalReadings: json['total_readings'] ?? 0,
      dutyCyclePercentage: (json['duty_cycle_percentage'] ?? 0.0).toDouble(),
      totalStartCycles: json['total_start_cycles'] ?? 0,
      totalStopCycles: json['total_stop_cycles'] ?? 0,
      avgRunningAmps: (json['avg_running_amps'] ?? 0.0).toDouble(),
      ampVarianceWhenRunning:
          (json['amp_variance_when_running'] ?? 0.0).toDouble(),
    );
  }
}

// Real-time insights from the enhanced API
class RealTimeInsights {
  final DeviceHealthScore deviceHealthScore;
  final EfficiencyRating efficiencyRating;
  final MaintenanceUrgency maintenanceUrgency;
  final EnergyCostEstimate energyCostEstimate;
  final PerformanceTrends performanceTrends;

  RealTimeInsights({
    required this.deviceHealthScore,
    required this.efficiencyRating,
    required this.maintenanceUrgency,
    required this.energyCostEstimate,
    required this.performanceTrends,
  });

  factory RealTimeInsights.fromJson(Map<String, dynamic> json) {
    return RealTimeInsights(
      deviceHealthScore:
          DeviceHealthScore.fromJson(json['device_health_score'] ?? {}),
      efficiencyRating:
          EfficiencyRating.fromJson(json['efficiency_rating'] ?? {}),
      maintenanceUrgency:
          MaintenanceUrgency.fromJson(json['maintenance_urgency'] ?? {}),
      energyCostEstimate:
          EnergyCostEstimate.fromJson(json['energy_cost_estimate'] ?? {}),
      performanceTrends:
          PerformanceTrends.fromJson(json['performance_trends'] ?? {}),
    );
  }
}

class DeviceHealthScore {
  final double overallScore;
  final String healthGrade;
  final List<String> contributingFactors;
  final String recommendation;

  DeviceHealthScore({
    required this.overallScore,
    required this.healthGrade,
    required this.contributingFactors,
    required this.recommendation,
  });

  factory DeviceHealthScore.fromJson(Map<String, dynamic> json) {
    return DeviceHealthScore(
      overallScore: (json['overall_score'] ?? 0.0).toDouble(),
      healthGrade: json['health_grade'] ?? 'Unknown',
      contributingFactors:
          _fromDynamicList(json['contributing_factors'], (e) => e.toString()),
      recommendation: json['recommendation'] ?? '',
    );
  }
}

class EfficiencyRating {
  final double efficiencyScore;
  final String efficiencyGrade;
  final double avgDutyCycle;
  final double avgPowerPerDegree;
  final double annualCostEstimate;
  final double kwhPerHarvest;
  final double costPerHarvest;

  EfficiencyRating({
    required this.efficiencyScore,
    required this.efficiencyGrade,
    required this.avgDutyCycle,
    required this.avgPowerPerDegree,
    required this.annualCostEstimate,
    this.kwhPerHarvest = 0.0,
    this.costPerHarvest = 0.0,
  });

  factory EfficiencyRating.fromJson(Map<String, dynamic> json) {
    return EfficiencyRating(
      efficiencyScore: (json['efficiency_score'] ?? 0.0).toDouble(),
      efficiencyGrade: json['efficiency_grade'] ?? 'Unknown',
      avgDutyCycle: (json['avg_duty_cycle'] ?? 0.0).toDouble(),
      avgPowerPerDegree: (json['avg_power_per_degree'] ?? 0.0).toDouble(),
      annualCostEstimate: (json['annual_cost_estimate'] ?? 0.0).toDouble(),
      kwhPerHarvest: (json['kwh_per_harvest'] ?? 0.0).toDouble(),
      costPerHarvest: (json['cost_per_harvest'] ?? 0.0).toDouble(),
    );
  }
}

class MaintenanceUrgency {
  final String urgencyLevel;
  final double urgencyScore;
  final int totalAlerts;
  final Map<String, dynamic> alertBreakdown;
  final String recommendedAction;

  MaintenanceUrgency({
    required this.urgencyLevel,
    required this.urgencyScore,
    required this.totalAlerts,
    required this.alertBreakdown,
    required this.recommendedAction,
  });

  factory MaintenanceUrgency.fromJson(Map<String, dynamic> json) {
    return MaintenanceUrgency(
      urgencyLevel: json['urgency_level'] ?? 'Low',
      urgencyScore: (json['urgency_score'] ?? 0.0).toDouble(),
      totalAlerts: json['total_alerts'] ?? 0,
      alertBreakdown: Map<String, dynamic>.from(json['alert_breakdown'] ?? {}),
      recommendedAction: json['recommended_action'] ?? '',
    );
  }
}

class EnergyCostEstimate {
  final double currentPowerKw;
  final double avgPowerKw;
  final double hourlyCostUsd;
  final double dailyCostUsd;
  final double monthlyCostUsd;
  final double annualCostUsd;
  final double costPerKwh;
  final double kwhPerHarvest;
  final double costPerHarvest;

  EnergyCostEstimate({
    required this.currentPowerKw,
    required this.avgPowerKw,
    required this.hourlyCostUsd,
    required this.dailyCostUsd,
    required this.monthlyCostUsd,
    required this.annualCostUsd,
    required this.costPerKwh,
    this.kwhPerHarvest = 0.0,
    this.costPerHarvest = 0.0,
  });

  factory EnergyCostEstimate.fromJson(Map<String, dynamic> json) {
    return EnergyCostEstimate(
      currentPowerKw: (json['current_power_kw'] ?? 0.0).toDouble(),
      avgPowerKw: (json['avg_power_kw'] ?? 0.0).toDouble(),
      hourlyCostUsd: (json['hourly_cost_usd'] ?? 0.0).toDouble(),
      dailyCostUsd: (json['daily_cost_usd'] ?? 0.0).toDouble(),
      monthlyCostUsd: (json['monthly_cost_usd'] ?? 0.0).toDouble(),
      annualCostUsd: (json['annual_cost_usd'] ?? 0.0).toDouble(),
      costPerKwh: (json['cost_per_kwh'] ?? 0.0).toDouble(),
      kwhPerHarvest: (json['kwh_per_harvest'] ?? 0.0).toDouble(),
      costPerHarvest: (json['cost_per_harvest'] ?? 0.0).toDouble(),
    );
  }
}

class PerformanceTrends {
  final String temperatureTrend;
  final String efficiencyTrend;
  final String overallPerformance;
  final String trendConfidence;

  PerformanceTrends({
    required this.temperatureTrend,
    required this.efficiencyTrend,
    required this.overallPerformance,
    required this.trendConfidence,
  });

  factory PerformanceTrends.fromJson(Map<String, dynamic> json) {
    return PerformanceTrends(
      temperatureTrend: json['temperature_trend'] ?? 'stable',
      efficiencyTrend: json['efficiency_trend'] ?? 'stable',
      overallPerformance: json['overall_performance'] ?? 'stable',
      trendConfidence: json['trend_confidence'] ?? 'medium',
    );
  }
}

// Original classes with fixed type handling
class TemperatureAnalytics {
  final List<String> labels;
  final List<double> avgTemperature;
  final List<double> avgAirTemperature;
  final List<double> avgCoilTemperature;
  final List<double> avgDrainTemperature;
  final List<double> minTemperature;
  final List<double> maxTemperature;

  TemperatureAnalytics({
    required this.labels,
    required this.avgTemperature,
    required this.avgAirTemperature,
    required this.avgCoilTemperature,
    required this.avgDrainTemperature,
    required this.minTemperature,
    required this.maxTemperature,
  });

  factory TemperatureAnalytics.fromJson(Map<String, dynamic> json) {
    return TemperatureAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      avgTemperature: _fromDynamicList(
          json['avg_temperature'], (e) => (e as num).toDouble()),
      avgAirTemperature: _fromDynamicList(
          json['avg_air_temperature'], (e) => (e as num).toDouble()),
      avgCoilTemperature: _fromDynamicList(
          json['avg_coil_temperature'], (e) => (e as num).toDouble()),
      avgDrainTemperature: _fromDynamicList(
          json['avg_drain_temperature'], (e) => (e as num).toDouble()),
      minTemperature: _fromDynamicList(
          json['min_temperature'], (e) => (e as num).toDouble()),
      maxTemperature: _fromDynamicList(
          json['max_temperature'], (e) => (e as num).toDouble()),
    );
  }
}

class CompressorAnalytics {
  final List<String> labels;
  final List<double> avgAmpPh1;
  final List<double> avgAmpPh2;
  final List<double> avgAmpPh3;
  final List<double> avgTotalAmp;
  final List<double> avgPressureLow;
  final List<double> avgPressureHigh;
  final List<int> compressorOnCount;
  final List<int> compressorOffCount;
  final List<int> totalReadings;

  CompressorAnalytics({
    required this.labels,
    required this.avgAmpPh1,
    required this.avgAmpPh2,
    required this.avgAmpPh3,
    required this.avgTotalAmp,
    required this.avgPressureLow,
    required this.avgPressureHigh,
    required this.compressorOnCount,
    required this.compressorOffCount,
    required this.totalReadings,
  });

  factory CompressorAnalytics.fromJson(Map<String, dynamic> json) {
    return CompressorAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      avgAmpPh1:
          _fromDynamicList(json['avg_amp_ph1'], (e) => (e as num).toDouble()),
      avgAmpPh2:
          _fromDynamicList(json['avg_amp_ph2'], (e) => (e as num).toDouble()),
      avgAmpPh3:
          _fromDynamicList(json['avg_amp_ph3'], (e) => (e as num).toDouble()),
      avgTotalAmp:
          _fromDynamicList(json['avg_total_amp'], (e) => (e as num).toDouble()),
      avgPressureLow: _fromDynamicList(
          json['avg_pressure_low'], (e) => (e as num).toDouble()),
      avgPressureHigh: _fromDynamicList(
          json['avg_pressure_high'], (e) => (e as num).toDouble()),
      compressorOnCount: _fromDynamicList(
          json['compressor_on_count'], (e) => (e as num).toInt()),
      compressorOffCount: _fromDynamicList(
          json['compressor_off_count'], (e) => (e as num).toInt()),
      totalReadings:
          _fromDynamicList(json['total_readings'], (e) => (e as num).toInt()),
    );
  }
}

class DoorAnalytics {
  final List<String> labels;
  final List<int> doorOpenCount;
  final List<int> doorClosedCount;
  final List<int> totalReadings;
  final List<double> doorOpenPercentage;

  DoorAnalytics({
    required this.labels,
    required this.doorOpenCount,
    required this.doorClosedCount,
    required this.totalReadings,
    required this.doorOpenPercentage,
  });

  factory DoorAnalytics.fromJson(Map<String, dynamic> json) {
    return DoorAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      doorOpenCount:
          _fromDynamicList(json['door_open_count'], (e) => (e as num).toInt()),
      doorClosedCount: _fromDynamicList(
          json['door_closed_count'], (e) => (e as num).toInt()),
      totalReadings:
          _fromDynamicList(json['total_readings'], (e) => (e as num).toInt()),
      doorOpenPercentage: _fromDynamicList(
          json['door_open_percentage'], (e) => (e as num).toDouble()),
    );
  }
}

class IceAnalytics {
  final List<String> labels;
  final List<int> iceDetectedCount;
  final List<int> noIceCount;
  final List<int> totalReadings;
  final List<double> icePercentage;

  IceAnalytics({
    required this.labels,
    required this.iceDetectedCount,
    required this.noIceCount,
    required this.totalReadings,
    required this.icePercentage,
  });

  factory IceAnalytics.fromJson(Map<String, dynamic> json) {
    return IceAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      iceDetectedCount: _fromDynamicList(
          json['ice_detected_count'], (e) => (e as num).toInt()),
      noIceCount:
          _fromDynamicList(json['no_ice_count'], (e) => (e as num).toInt()),
      totalReadings:
          _fromDynamicList(json['total_readings'], (e) => (e as num).toInt()),
      icePercentage: _fromDynamicList(
          json['ice_percentage'], (e) => (e as num).toDouble()),
    );
  }
}

class PowerConsumptionAnalytics {
  final List<String> labels;
  final List<double> avgAmpPh1;
  final List<double> avgAmpPh2;
  final List<double> avgAmpPh3;
  final List<double> maxAmpPh1;
  final List<double> maxAmpPh2;
  final List<double> maxAmpPh3;
  final List<double> totalPowerAvg;
  final List<double> powerVariance;

  PowerConsumptionAnalytics({
    required this.labels,
    required this.avgAmpPh1,
    required this.avgAmpPh2,
    required this.avgAmpPh3,
    required this.maxAmpPh1,
    required this.maxAmpPh2,
    required this.maxAmpPh3,
    required this.totalPowerAvg,
    required this.powerVariance,
  });

  factory PowerConsumptionAnalytics.fromJson(Map<String, dynamic> json) {
    return PowerConsumptionAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      avgAmpPh1:
          _fromDynamicList(json['avg_amp_ph1'], (e) => (e as num).toDouble()),
      avgAmpPh2:
          _fromDynamicList(json['avg_amp_ph2'], (e) => (e as num).toDouble()),
      avgAmpPh3:
          _fromDynamicList(json['avg_amp_ph3'], (e) => (e as num).toDouble()),
      maxAmpPh1:
          _fromDynamicList(json['max_amp_ph1'], (e) => (e as num).toDouble()),
      maxAmpPh2:
          _fromDynamicList(json['max_amp_ph2'], (e) => (e as num).toDouble()),
      maxAmpPh3:
          _fromDynamicList(json['max_amp_ph3'], (e) => (e as num).toDouble()),
      totalPowerAvg: _fromDynamicList(
          json['total_power_avg'], (e) => (e as num).toDouble()),
      powerVariance: _fromDynamicList(
          json['power_variance'], (e) => (e as num).toDouble()),
    );
  }
}

class PressureAnalytics {
  final List<String> labels;
  final List<double> avgPressureLow;
  final List<double> avgPressureHigh;
  final List<double> avgPressureDifferential;
  final List<int> highPressureLowEvents;
  final List<int> highPressureHighEvents;

  PressureAnalytics({
    required this.labels,
    required this.avgPressureLow,
    required this.avgPressureHigh,
    required this.avgPressureDifferential,
    required this.highPressureLowEvents,
    required this.highPressureHighEvents,
  });

  factory PressureAnalytics.fromJson(Map<String, dynamic> json) {
    return PressureAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      avgPressureLow: _fromDynamicList(
          json['avg_pressure_low'], (e) => (e as num).toDouble()),
      avgPressureHigh: _fromDynamicList(
          json['avg_pressure_high'], (e) => (e as num).toDouble()),
      avgPressureDifferential: _fromDynamicList(
          json['avg_pressure_differential'], (e) => (e as num).toDouble()),
      highPressureLowEvents: _fromDynamicList(
          json['high_pressure_low_events'], (e) => (e as num).toInt()),
      highPressureHighEvents: _fromDynamicList(
          json['high_pressure_high_events'], (e) => (e as num).toInt()),
    );
  }
}

class TemperatureStabilityAnalytics {
  final List<String> labels;
  final List<double> tempVariance;
  final List<double> airTempVariance;
  final List<double> coilTempVariance;
  final List<double> drainTempVariance;
  final List<double> tempRange;
  final List<double> tempFluctuationRate;
  final List<int> tempSpikeCount;
  final List<double> airTempDifference;
  final List<double> coilTempDifference;

  TemperatureStabilityAnalytics({
    required this.labels,
    required this.tempVariance,
    required this.airTempVariance,
    required this.coilTempVariance,
    required this.drainTempVariance,
    required this.tempRange,
    required this.tempFluctuationRate,
    required this.tempSpikeCount,
    required this.airTempDifference,
    required this.coilTempDifference,
  });

  factory TemperatureStabilityAnalytics.fromJson(Map<String, dynamic> json) {
    return TemperatureStabilityAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      tempVariance:
          _fromDynamicList(json['temp_variance'], (e) => (e as num).toDouble()),
      airTempVariance: _fromDynamicList(
          json['air_temp_variance'], (e) => (e as num).toDouble()),
      coilTempVariance: _fromDynamicList(
          json['coil_temp_variance'], (e) => (e as num).toDouble()),
      drainTempVariance: _fromDynamicList(
          json['drain_temp_variance'], (e) => (e as num).toDouble()),
      tempRange:
          _fromDynamicList(json['temp_range'], (e) => (e as num).toDouble()),
      tempFluctuationRate: _fromDynamicList(
          json['temp_fluctuation_rate'], (e) => (e as num).toDouble()),
      tempSpikeCount:
          _fromDynamicList(json['temp_spike_count'], (e) => (e as num).toInt()),
      airTempDifference: _fromDynamicList(
          json['air_temp_difference'], (e) => (e as num).toDouble()),
      coilTempDifference: _fromDynamicList(
          json['coil_temp_difference'], (e) => (e as num).toDouble()),
    );
  }

  static List<T> _fromDynamicList<T>(
      dynamic list, T Function(dynamic) converter) {
    if (list == null) return <T>[];
    return (list as List).map((e) => converter(e)).toList();
  }
}

class OperationalCyclesAnalytics {
  final List<String> labels;
  final List<int> compressorStartCycles;
  final List<int> doorOpenCycles;
  final List<double> avgCompressorRuntimeSeconds;
  final List<double> avgDoorOpenDurationSeconds; // Add this line

  OperationalCyclesAnalytics({
    required this.labels,
    required this.compressorStartCycles,
    required this.doorOpenCycles,
    required this.avgCompressorRuntimeSeconds,
    required this.avgDoorOpenDurationSeconds, // Add this line
  });

  factory OperationalCyclesAnalytics.fromJson(Map<String, dynamic> json) {
    return OperationalCyclesAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      compressorStartCycles: _fromDynamicList(
          json['compressor_start_cycles'], (e) => (e as num).toInt()),
      doorOpenCycles:
          _fromDynamicList(json['door_open_cycles'], (e) => (e as num).toInt()),
      avgCompressorRuntimeSeconds: _fromDynamicList(
          json['avg_compressor_runtime_seconds'], (e) => (e as num).toDouble()),
      avgDoorOpenDurationSeconds: _fromDynamicList(
          // Add this block
          json['avg_door_open_duration_seconds'],
          (e) => (e as num).toDouble()),
    );
  }
}

class EnergyEfficiencyAnalytics {
  final List<String> labels;
  final List<double> avgTotalPower;
  final List<double> avgPowerWhenRunning;
  final List<double> compressorDutyCycle;
  final List<double> powerPerDegree;

  EnergyEfficiencyAnalytics({
    required this.labels,
    required this.avgTotalPower,
    required this.avgPowerWhenRunning,
    required this.compressorDutyCycle,
    required this.powerPerDegree,
  });

  factory EnergyEfficiencyAnalytics.fromJson(Map<String, dynamic> json) {
    return EnergyEfficiencyAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      avgTotalPower: _fromDynamicList(
          json['avg_total_power'], (e) => (e as num).toDouble()),
      avgPowerWhenRunning: _fromDynamicList(
          json['avg_power_when_running'], (e) => (e as num).toDouble()),
      compressorDutyCycle: _fromDynamicList(
          json['compressor_duty_cycle'], (e) => (e as num).toDouble()),
      powerPerDegree: _fromDynamicList(
          json['power_per_degree'], (e) => (e as num).toDouble()),
    );
  }
}

class MaintenanceIndicatorsAnalytics {
  final List<String> labels;
  final List<double> iceBuildupPercentage;
  final List<int> highTempAlerts;
  final List<int> highPressureAlerts;
  final List<int> highPowerConsumptionAlerts;

  MaintenanceIndicatorsAnalytics({
    required this.labels,
    required this.iceBuildupPercentage,
    required this.highTempAlerts,
    required this.highPressureAlerts,
    required this.highPowerConsumptionAlerts,
  });

  factory MaintenanceIndicatorsAnalytics.fromJson(Map<String, dynamic> json) {
    return MaintenanceIndicatorsAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      iceBuildupPercentage: _fromDynamicList(
          json['ice_buildup_percentage'], (e) => (e as num).toDouble()),
      highTempAlerts:
          _fromDynamicList(json['high_temp_alerts'], (e) => (e as num).toInt()),
      highPressureAlerts: _fromDynamicList(
          json['high_pressure_alerts'], (e) => (e as num).toInt()),
      highPowerConsumptionAlerts: _fromDynamicList(
          json['high_power_consumption_alerts'], (e) => (e as num).toInt()),
    );
  }
}

class PhaseBalanceAnalytics {
  final List<String> labels;
  final List<double> avgPh1;
  final List<double> avgPh2;
  final List<double> avgPh3;
  final List<double> phaseImbalancePercentage;

  PhaseBalanceAnalytics({
    required this.labels,
    required this.avgPh1,
    required this.avgPh2,
    required this.avgPh3,
    required this.phaseImbalancePercentage,
  });

  factory PhaseBalanceAnalytics.fromJson(Map<String, dynamic> json) {
    return PhaseBalanceAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      avgPh1: _fromDynamicList(json['avg_ph1'], (e) => (e as num).toDouble()),
      avgPh2: _fromDynamicList(json['avg_ph2'], (e) => (e as num).toDouble()),
      avgPh3: _fromDynamicList(json['avg_ph3'], (e) => (e as num).toDouble()),
      phaseImbalancePercentage: _fromDynamicList(
          json['phase_imbalance_percentage'], (e) => (e as num).toDouble()),
    );
  }
}

class CorrelationsAnalytics {
  final List<String> labels;
  final List<double> tempPowerCorrelation;
  final List<double> doorTempImpact;

  CorrelationsAnalytics({
    required this.labels,
    required this.tempPowerCorrelation,
    required this.doorTempImpact,
  });

  factory CorrelationsAnalytics.fromJson(Map<String, dynamic> json) {
    return CorrelationsAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      tempPowerCorrelation: _fromDynamicList(
          json['temp_power_correlation'], (e) => (e as num).toDouble()),
      doorTempImpact: _fromDynamicList(
          json['door_temp_impact'], (e) => (e as num).toDouble()),
    );
  }
}

class DailySummaryAnalytics {
  final List<String> labels;
  final List<double> dailyAvgTemp;
  final List<double> dailyAvgPower;
  final List<double> dailyDutyCycle;
  final List<int> dailyTempViolations;

  DailySummaryAnalytics({
    required this.labels,
    required this.dailyAvgTemp,
    required this.dailyAvgPower,
    required this.dailyDutyCycle,
    required this.dailyTempViolations,
  });

  factory DailySummaryAnalytics.fromJson(Map<String, dynamic> json) {
    return DailySummaryAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      dailyAvgTemp: _fromDynamicList(
          json['daily_avg_temp'], (e) => (e as num).toDouble()),
      dailyAvgPower: _fromDynamicList(
          json['daily_avg_power'], (e) => (e as num).toDouble()),
      dailyDutyCycle: _fromDynamicList(
          json['daily_duty_cycle'], (e) => (e as num).toDouble()),
      dailyTempViolations: _fromDynamicList(
          json['daily_temp_violations'], (e) => (e as num).toInt()),
    );
  }
}

class PeakPerformanceAnalytics {
  final double peakPowerConsumption;
  final double lowestTemperatureReached;
  final double highestTemperatureReached;
  final String? peakPowerTime;
  final String? lowestTempTime;
  final String? highestTempTime;

  PeakPerformanceAnalytics({
    required this.peakPowerConsumption,
    required this.lowestTemperatureReached,
    required this.highestTemperatureReached,
    this.peakPowerTime,
    this.lowestTempTime,
    this.highestTempTime,
  });

  factory PeakPerformanceAnalytics.fromJson(Map<String, dynamic> json) {
    return PeakPerformanceAnalytics(
      peakPowerConsumption: (json['peak_power_consumption'] ?? 0.0).toDouble(),
      lowestTemperatureReached:
          (json['lowest_temperature_reached'] ?? 0.0).toDouble(),
      highestTemperatureReached:
          (json['highest_temperature_reached'] ?? 0.0).toDouble(),
      peakPowerTime: json['peak_power_time'],
      lowestTempTime: json['lowest_temp_time'],
      highestTempTime: json['highest_temp_time'],
    );
  }
}

// Helper extension methods for easy access to enhanced data
extension DeviceAnalyticsExtensions on DeviceAnalytics {
  // Quick access to current compressor status
  bool get isCompressorRunning =>
      enhancedCompressorAnalytics.currentStatus.isRunning;

  double get currentTotalAmps =>
      enhancedCompressorAnalytics.currentStatus.currentTotalAmps;

  // Quick access to extreme values with timestamps
  String get lowestTempInfo =>
      '${enhancedTemperatureAnalytics.minTemperature.toStringAsFixed(2)}°C at ${_formatDateTime(enhancedTemperatureAnalytics.minTempTimestamp)}';

  String get highestTempInfo =>
      '${enhancedTemperatureAnalytics.maxTemperature.toStringAsFixed(2)}°C at ${_formatDateTime(enhancedTemperatureAnalytics.maxTempTimestamp)}';

  String get lowestPressureInfo =>
      'Low: ${enhancedPressureAnalytics.minPressureLow.toStringAsFixed(1)} PSI at ${_formatDateTime(enhancedPressureAnalytics.minPressureLowTimestamp)}';

  String get highestPressureInfo =>
      'High: ${enhancedPressureAnalytics.maxPressureHigh.toStringAsFixed(1)} PSI at ${_formatDateTime(enhancedPressureAnalytics.maxPressureHighTimestamp)}';

  // Quick access to health and efficiency
  String get healthGrade => realTimeInsights.deviceHealthScore.healthGrade;

  double get healthScore => realTimeInsights.deviceHealthScore.overallScore;

  String get efficiencyGrade =>
      realTimeInsights.efficiencyRating.efficiencyGrade;

  double get annualCostEstimate =>
      realTimeInsights.energyCostEstimate.annualCostUsd;

  // Quick access to maintenance info
  String get maintenanceUrgency =>
      realTimeInsights.maintenanceUrgency.urgencyLevel;

  String get maintenanceAction =>
      realTimeInsights.maintenanceUrgency.recommendedAction;

  // Compressor runtime information
  String get lastOffInfo => enhancedCompressorAnalytics
              .analytics.lastOffStart !=
          null
      ? 'Off for ${enhancedCompressorAnalytics.analytics.lastOffDurationMinutes.toStringAsFixed(1)} min at ${_formatDateTime(enhancedCompressorAnalytics.analytics.lastOffStart)}'
      : 'No recent off period';

  String get lastOnInfo => enhancedCompressorAnalytics.analytics.lastOnStart !=
          null
      ? 'On for ${enhancedCompressorAnalytics.analytics.lastOnDurationMinutes.toStringAsFixed(1)} min at ${_formatDateTime(enhancedCompressorAnalytics.analytics.lastOnStart)}'
      : 'No recent on period';

  String get longestOnInfo => enhancedCompressorAnalytics
              .analytics.longestOnStart !=
          null
      ? 'Longest: ${enhancedCompressorAnalytics.analytics.longestOnDurationMinutes.toStringAsFixed(1)} min at ${_formatDateTime(enhancedCompressorAnalytics.analytics.longestOnStart)}'
      : 'No long run periods';

  String get currentStateInfo => isCompressorRunning
      ? 'Running for ${enhancedCompressorAnalytics.analytics.currentStateDurationMinutes.toStringAsFixed(1)} minutes'
      : 'Stopped for ${enhancedCompressorAnalytics.analytics.currentStateDurationMinutes.toStringAsFixed(1)} minutes';

  // Amperage extremes info
  String get minAmpsInfo =>
      '${enhancedCompressorAnalytics.analytics.minAmpValue.toStringAsFixed(1)}A at ${_formatDateTime(enhancedCompressorAnalytics.analytics.minAmpTimestamp)} (Comp: ${enhancedCompressorAnalytics.analytics.compStateAtMinAmp ? "ON" : "OFF"})';

  String get maxAmpsInfo =>
      '${enhancedCompressorAnalytics.analytics.maxAmpValue.toStringAsFixed(1)}A at ${_formatDateTime(enhancedCompressorAnalytics.analytics.maxAmpTimestamp)} (Comp: ${enhancedCompressorAnalytics.analytics.compStateAtMaxAmp ? "ON" : "OFF"})';

  String _formatDateTime(String? isoString) {
    if (isoString == null) return 'Unknown';
    try {
      final dateTime = DateTime.parse(isoString);
      return '${dateTime.day}/${dateTime.month} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid Date';
    }
  }
}

// Device 2 Analytics (Multi-zone temperature monitoring)
class Device2Analytics {
  final String deviceType;
  final Device2TemperatureAnalytics temperatureAnalytics;
  final Device2ZoneSummary zoneSummary;
  final RealTimeInsights realTimeInsights;

  Device2Analytics({
    required this.deviceType,
    required this.temperatureAnalytics,
    required this.zoneSummary,
    required this.realTimeInsights,
  });

  factory Device2Analytics.fromJson(Map<String, dynamic> json) {
    return Device2Analytics(
      deviceType: json['device_type'] ?? 'device2',
      temperatureAnalytics: Device2TemperatureAnalytics.fromJson(
          json['temperature_analytics'] ?? {}),
      zoneSummary: Device2ZoneSummary.fromJson(json['zone_summary'] ?? {}),
      realTimeInsights:
          RealTimeInsights.fromJson(json['real_time_insights'] ?? {}),
    );
  }
}

class Device2TemperatureAnalytics {
  final List<String> labels;
  final List<double> zone1;
  final List<double> zone2;
  final List<double> zone3;
  final List<double> zone4;
  final List<double> zone5;
  final List<double> zone6;
  final List<double> zone7;
  final List<double> zone8;
  final List<double> minTemperature;
  final List<double> maxTemperature;

  Device2TemperatureAnalytics({
    required this.labels,
    required this.zone1,
    required this.zone2,
    required this.zone3,
    required this.zone4,
    required this.zone5,
    required this.zone6,
    required this.zone7,
    required this.zone8,
    required this.minTemperature,
    required this.maxTemperature,
  });

  factory Device2TemperatureAnalytics.fromJson(Map<String, dynamic> json) {
    return Device2TemperatureAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      zone1: _fromDynamicList(json['zone1'], (e) => (e ?? 0.0).toDouble()),
      zone2: _fromDynamicList(json['zone2'], (e) => (e ?? 0.0).toDouble()),
      zone3: _fromDynamicList(json['zone3'], (e) => (e ?? 0.0).toDouble()),
      zone4: _fromDynamicList(json['zone4'], (e) => (e ?? 0.0).toDouble()),
      zone5: _fromDynamicList(json['zone5'], (e) => (e ?? 0.0).toDouble()),
      zone6: _fromDynamicList(json['zone6'], (e) => (e ?? 0.0).toDouble()),
      zone7: _fromDynamicList(json['zone7'], (e) => (e ?? 0.0).toDouble()),
      zone8: _fromDynamicList(json['zone8'], (e) => (e ?? 0.0).toDouble()),
      minTemperature: _fromDynamicList(
          json['min_temperature'], (e) => (e ?? 0.0).toDouble()),
      maxTemperature: _fromDynamicList(
          json['max_temperature'], (e) => (e ?? 0.0).toDouble()),
    );
  }

  List<double> getZone(int zoneNumber) {
    switch (zoneNumber) {
      case 1:
        return zone1;
      case 2:
        return zone2;
      case 3:
        return zone3;
      case 4:
        return zone4;
      case 5:
        return zone5;
      case 6:
        return zone6;
      case 7:
        return zone7;
      case 8:
        return zone8;
      default:
        return [];
    }
  }
}

class Device2ZoneSummary {
  final List<ZoneStats> zones;
  final int totalReadings;

  Device2ZoneSummary({required this.zones, required this.totalReadings});

  factory Device2ZoneSummary.fromJson(Map<String, dynamic> json) {
    return Device2ZoneSummary(
      zones:
          _fromDynamicList(json['zones'] ?? [], (e) => ZoneStats.fromJson(e)),
      totalReadings: json['total_readings'] ?? 0,
    );
  }
}

class ZoneStats {
  final int zone;
  final double? min;
  final double? max;
  final double? avg;
  final String? minTime;
  final String? maxTime;

  ZoneStats(
      {required this.zone,
      this.min,
      this.max,
      this.avg,
      this.minTime,
      this.maxTime});

  factory ZoneStats.fromJson(Map<String, dynamic> json) {
    return ZoneStats(
      zone: json['zone'] ?? 0,
      min: json['min']?.toDouble(),
      max: json['max']?.toDouble(),
      avg: json['avg']?.toDouble(),
      minTime: json['min_time'],
      maxTime: json['max_time'],
    );
  }
}

// Device 3 Analytics (Ice machine monitoring)
class Device3Analytics {
  final String deviceType;
  final Device3TemperatureAnalytics temperatureAnalytics;
  final Device3WaterAnalytics waterAnalytics;
  final Device3HarvestAnalytics harvestAnalytics;
  final Device3AmpsAnalytics ampsAnalytics;
  final Device3Summary iceMachineSummary;
  final RealTimeInsights realTimeInsights;

  Device3Analytics({
    required this.deviceType,
    required this.temperatureAnalytics,
    required this.waterAnalytics,
    required this.harvestAnalytics,
    required this.ampsAnalytics,
    required this.iceMachineSummary,
    required this.realTimeInsights,
  });

  factory Device3Analytics.fromJson(Map<String, dynamic> json) {
    return Device3Analytics(
      deviceType: json['device_type'] ?? 'device3',
      temperatureAnalytics: Device3TemperatureAnalytics.fromJson(
          json['temperature_analytics'] ?? {}),
      waterAnalytics:
          Device3WaterAnalytics.fromJson(json['water_analytics'] ?? {}),
      harvestAnalytics:
          Device3HarvestAnalytics.fromJson(json['harvest_analytics'] ?? {}),
      ampsAnalytics:
          Device3AmpsAnalytics.fromJson(json['amps_analytics'] ?? {}),
      iceMachineSummary:
          Device3Summary.fromJson(json['ice_machine_summary'] ?? {}),
      realTimeInsights:
          RealTimeInsights.fromJson(json['real_time_insights'] ?? {}),
    );
  }
}

class Device3TemperatureAnalytics {
  final List<String> labels;
  final List<double> hsTemp;
  final List<double> lsTemp;
  final List<double> iceTemp;
  final List<double> airTemp;

  Device3TemperatureAnalytics({
    required this.labels,
    required this.hsTemp,
    required this.lsTemp,
    required this.iceTemp,
    required this.airTemp,
  });

  factory Device3TemperatureAnalytics.fromJson(Map<String, dynamic> json) {
    return Device3TemperatureAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      hsTemp: _fromDynamicList(json['hs_temp'], (e) => (e ?? 0.0).toDouble()),
      lsTemp: _fromDynamicList(json['ls_temp'], (e) => (e ?? 0.0).toDouble()),
      iceTemp: _fromDynamicList(json['ice_temp'], (e) => (e ?? 0.0).toDouble()),
      airTemp: _fromDynamicList(json['air_temp'], (e) => (e ?? 0.0).toDouble()),
    );
  }
}

class Device3WaterAnalytics {
  final List<String> labels;
  final List<double> waterLevel;

  Device3WaterAnalytics({required this.labels, required this.waterLevel});

  factory Device3WaterAnalytics.fromJson(Map<String, dynamic> json) {
    return Device3WaterAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      waterLevel:
          _fromDynamicList(json['water_level'], (e) => (e ?? 0.0).toDouble()),
    );
  }
}

class Device3HarvestAnalytics {
  final List<String> labels;
  final List<int> harvestCount;
  final List<int> readings;

  Device3HarvestAnalytics(
      {required this.labels,
      required this.harvestCount,
      required this.readings});

  factory Device3HarvestAnalytics.fromJson(Map<String, dynamic> json) {
    return Device3HarvestAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      harvestCount:
          _fromDynamicList(json['harvest_count'], (e) => (e ?? 0) as int),
      readings: _fromDynamicList(json['readings'], (e) => (e ?? 0) as int),
    );
  }
}

class Device3AmpsAnalytics {
  final List<String> labels;
  final List<double> amps;

  Device3AmpsAnalytics({required this.labels, required this.amps});

  factory Device3AmpsAnalytics.fromJson(Map<String, dynamic> json) {
    return Device3AmpsAnalytics(
      labels: _fromDynamicList(json['labels'], (e) => e.toString()),
      amps: _fromDynamicList(json['amps'], (e) => (e ?? 0.0).toDouble()),
    );
  }
}

class Device3Summary {
  final TempStats? highSideTemp;
  final TempStats? lowSideTemp;
  final TempStats? iceTemp;
  final TempStats? airTemp;
  final TempStats? waterLevel;
  final TempStats? amps;
  final int totalHarvests;
  final double? iceKgPerHarvest;
  final double? estimatedIceKg;
  final int totalReadings;

  Device3Summary({
    this.highSideTemp,
    this.lowSideTemp,
    this.iceTemp,
    this.airTemp,
    this.waterLevel,
    this.amps,
    required this.totalHarvests,
    this.iceKgPerHarvest,
    this.estimatedIceKg,
    required this.totalReadings,
  });

  factory Device3Summary.fromJson(Map<String, dynamic> json) {
    return Device3Summary(
      highSideTemp: json['high_side_temp'] != null
          ? TempStats.fromJson(json['high_side_temp'])
          : null,
      lowSideTemp: json['low_side_temp'] != null
          ? TempStats.fromJson(json['low_side_temp'])
          : null,
      iceTemp: json['ice_temp'] != null
          ? TempStats.fromJson(json['ice_temp'])
          : null,
      airTemp: json['air_temp'] != null
          ? TempStats.fromJson(json['air_temp'])
          : null,
      waterLevel: json['water_level'] != null
          ? TempStats.fromJson(json['water_level'])
          : null,
      amps: json['amps'] != null ? TempStats.fromJson(json['amps']) : null,
      totalHarvests: json['total_harvests'] ?? 0,
      iceKgPerHarvest: double.tryParse('${json['ice_kg_per_harvest']}'),
      estimatedIceKg: double.tryParse('${json['estimated_ice_kg']}'),
      totalReadings: json['total_readings'] ?? 0,
    );
  }
}

class TempStats {
  final double? min;
  final double? max;
  final double? avg;

  TempStats({this.min, this.max, this.avg});

  factory TempStats.fromJson(Map<String, dynamic> json) {
    return TempStats(
      min: json['min']?.toDouble(),
      max: json['max']?.toDouble(),
      avg: json['avg']?.toDouble(),
    );
  }
}

// ==============================================================================
// DEVICE TYPE 4 - Multi-Compressor Amp Monitoring Analytics
// ==============================================================================

class Device4Analytics {
  final String deviceType;
  final Map<String, dynamic> overallStatistics;
  final List<Map<String, dynamic>> dailyData;

  Device4Analytics({
    required this.deviceType,
    required this.overallStatistics,
    required this.dailyData,
  });

  factory Device4Analytics.fromJson(Map<String, dynamic> json) {
    return Device4Analytics(
      deviceType: json['device_type'] ?? 'device4',
      overallStatistics:
          Map<String, dynamic>.from(json['overall_statistics'] ?? {}),
      dailyData: (json['daily_data'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [],
    );
  }
}

// ==============================================================================
// DEVICE TYPE 5 - Relay Controller Analytics
// ==============================================================================

class Device5Analytics {
  final String deviceType;
  final Map<String, dynamic> overallStatistics;
  final List<Map<String, dynamic>> dailyData;
  final List<Map<String, dynamic>> hourlyRelayDistribution;

  Device5Analytics({
    required this.deviceType,
    required this.overallStatistics,
    required this.dailyData,
    required this.hourlyRelayDistribution,
  });

  factory Device5Analytics.fromJson(Map<String, dynamic> json) {
    return Device5Analytics(
      deviceType: json['device_type'] ?? 'device5',
      overallStatistics:
          Map<String, dynamic>.from(json['overall_statistics'] ?? {}),
      dailyData: (json['daily_data'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [],
      hourlyRelayDistribution: (json['hourly_relay_distribution'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [],
    );
  }
}

// ==============================================================================
// DEVICE TYPE 6 - Pressure Monitoring Analytics
// ==============================================================================

class Device6Analytics {
  final String deviceType;
  final Map<String, dynamic> overallStatistics;
  final Map<String, dynamic> sensorRanges;
  final List<Map<String, dynamic>> dailyData;

  Device6Analytics({
    required this.deviceType,
    required this.overallStatistics,
    required this.sensorRanges,
    required this.dailyData,
  });

  factory Device6Analytics.fromJson(Map<String, dynamic> json) {
    return Device6Analytics(
      deviceType: json['device_type'] ?? 'device6',
      overallStatistics:
          Map<String, dynamic>.from(json['overall_statistics'] ?? {}),
      sensorRanges: Map<String, dynamic>.from(json['sensor_ranges'] ?? {}),
      dailyData: (json['daily_data'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [],
    );
  }
}

// ─── Device 7 – IoT Bottle Vetting System ────────────────────────────────────
class Device7Analytics {
  final String deviceType;
  final Map<String, dynamic> overallStatistics;
  final List<Map<String, dynamic>> dailyData;
  final List<Map<String, dynamic>> hourlyActivity;

  Device7Analytics({
    required this.deviceType,
    required this.overallStatistics,
    required this.dailyData,
    required this.hourlyActivity,
  });

  factory Device7Analytics.fromJson(Map<String, dynamic> json) {
    return Device7Analytics(
      deviceType: json['device_type'] ?? 'device7',
      overallStatistics:
          Map<String, dynamic>.from(json['overall_statistics'] ?? {}),
      dailyData: (json['daily_data'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [],
      hourlyActivity: (json['hourly_activity'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          [],
    );
  }
}

class Device {
  final int id;
  final String deviceId;
  final String name;
  final String deviceType;
  final bool isOnline;

  Device({
    required this.id,
    required this.deviceId,
    required this.name,
    required this.deviceType,
    this.isOnline = false,
  });

  factory Device.fromJson(Map<String, dynamic> json) {
    return Device(
      id: json['id'],
      deviceId: json['device_id']?.toString() ?? '',
      name: json['name'],
      deviceType: json['device_type'] ?? 'device1',
      isOnline: json['is_online'] ?? false,
    );
  }
}

class ApiService {
  static String baseUrl = Constants.articBaseUrl2;

  static Future<List<Device>> getDevices(int companyId, {OfflineReadClient? reader}) async {
    final response = await (reader?.get ?? http.get)(
      Uri.parse('${baseUrl}api/companies/$companyId/devices/'),
      headers: await ApiAuth.headers(),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return (data['devices'] as List)
          .map((device) => Device.fromJson(device))
          .toList();
    } else {
      throw Exception('Failed to load devices');
    }
  }

  static Future<DeviceAnalytics> getDeviceAnalytics({
    required String deviceId,
    required String startDate,
    required String endDate,
    required int companyId,
    OfflineReadClient? reader,
  }) async {
    final queryParams = {
      'device_id': deviceId,
      'start_date': startDate,
      'end_date': endDate,
      'company_id': companyId.toString(),
    };
    print("gfghgh $queryParams");

    final uri = Uri.parse('${baseUrl}api/device-metrics/')
        .replace(queryParameters: queryParams);

    final response = await (reader?.get ?? http.get)(
      uri,
      headers: await ApiAuth.headers(),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      //print("fgghghghj ${response.body}");
      return DeviceAnalytics.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load analytics: ${response.body}');
    }
  }

  // Get raw analytics data for device-type specific parsing
  static Future<Map<String, dynamic>> getDeviceAnalyticsRaw({
    required String deviceId,
    required String startDate,
    required String endDate,
    required int companyId,
    OfflineReadClient? reader,
  }) async {
    final queryParams = {
      'device_id': deviceId,
      'start_date': startDate,
      'end_date': endDate,
      'company_id': companyId.toString(),
    };

    final uri = Uri.parse('${baseUrl}api/device-metrics/')
        .replace(queryParameters: queryParams);

    final response = await (reader?.get ?? http.get)(
      uri,
      headers: await ApiAuth.headers(),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load analytics: ${response.body}');
    }
  }

  static Future<Map<String, dynamic>> getDeviceDetail(String deviceId, {OfflineReadClient? reader}) async {
    final response = await (reader?.get ?? http.get)(
      Uri.parse('${baseUrl}api/devices/$deviceId/'),
      headers: await ApiAuth.headers(),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load device details');
    }
  }
}

class DevicePeformanceDashboard extends StatefulWidget {
  final int companyId;

  const DevicePeformanceDashboard({Key? key, required this.companyId})
      : super(key: key);

  @override
  State<DevicePeformanceDashboard> createState() =>
      _DevicePeformanceDashboardState();
}

class _DevicePeformanceDashboardState extends State<DevicePeformanceDashboard> {
  final _offline = OfflineReadClient();
  List<Device> devices = [];
  Device? selectedDevice;
  static DateTime _dayStart(DateTime day) => DateTime(day.year, day.month, day.day);
  static DateTime _dayEnd(DateTime day) => DateTime(day.year, day.month, day.day, 23, 59, 59, 999);
  DateTime startDate = _dayStart(DateTime.now().subtract(const Duration(days: 6)));
  DateTime endDate = _dayEnd(DateTime.now());

  // Device Filter
  String? deviceTypeFilter;
  String? onlineStatusFilter;
  DeviceAnalytics? analyticsData;
  Device2Analytics? device2AnalyticsData;
  Device3Analytics? device3AnalyticsData;
  Device4Analytics? device4AnalyticsData;
  Device5Analytics? device5AnalyticsData;
  Device6Analytics? device6AnalyticsData;
  Device7Analytics? device7AnalyticsData;
  bool isLoading = true;
  bool _inventoryLoaded = false;
  bool _hasReadings = false;
  int _inventoryGeneration = 0;
  int _analyticsGeneration = 0;
  String? _loadedAnalyticsKey;
  DateTime? _lastAnalyticsLoad;
  bool isInitialLoad = true;
  String? errorMessage;
  Timer? _refreshTimer;

  // Helper method to check if screen is mobile
  bool _isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 768;
  }

  @override
  void initState() {
    super.initState();
    _loadDevices();
    _startAutoRefresh();
  }

  String? get _analyticsKey => selectedDevice == null ? null :
      '${widget.companyId}:${selectedDevice!.deviceId}:${startDate.toIso8601String()}:${endDate.toIso8601String()}';

  bool get _hasCurrentReadings => _hasReadings && _loadedAnalyticsKey == _analyticsKey;
  bool get _isGasDevice => selectedDevice != null && isGasCylinderType(selectedDevice!.deviceType);

  void _clearAnalytics() {
    analyticsData = null;
    device2AnalyticsData = null;
    device3AnalyticsData = null;
    device4AnalyticsData = null;
    device5AnalyticsData = null;
    device6AnalyticsData = null;
    device7AnalyticsData = null;
    _hasReadings = false;
    _loadedAnalyticsKey = null;
    _lastAnalyticsLoad = null;
  }

  // Zero is a valid measurement; nonempty series or reported record counts
  // establish that data exists, without inventing readings from model defaults.
  bool _responseHasReadings(Map<String, dynamic> raw) {
    bool hasSeries(Object? value) {
      if (value is List) {
        return value.any((item) => item != null &&
            (item is! String || item.trim().isNotEmpty) &&
            (item is! Map || item.isNotEmpty));
      }
      if (value is Map) {
        const metadataKeys = {'labels', 'timestamps', 'times', 'dates', 'custom_labels'};
        return value.entries.any((entry) =>
            !metadataKeys.contains(entry.key) && hasSeries(entry.value));
      }
      return false;
    }
    if (hasSeries(raw)) return true;
    final statistics = raw['overall_statistics'] as Map?;
    final summary = raw['ice_machine_summary'] as Map? ?? raw['zone_summary'] as Map?;
    for (final source in [raw, statistics, summary]) {
      if (source == null) continue;
      for (final name in ['total_readings', 'total_scans', 'total_records']) {
        final count = source[name];
        if (count is num && count > 0) return true;
      }
    }
    if (statistics != null && !statistics.containsKey('total_readings')) {
      for (final name in ['compressors', 'sensors', 'tray_weights']) {
        final values = statistics[name];
        if (values is Map && values.isNotEmpty) return true;
      }
    }
    return false;
  }

  @override
  void didUpdateWidget(covariant DevicePeformanceDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId) {
      _offline.resetStatus();
      _inventoryGeneration++;
      _analyticsGeneration++;
      devices = [];
      selectedDevice = null;
      deviceTypeFilter = null;
      onlineStatusFilter = null;
      _inventoryLoaded = false;
      _clearAnalytics();
      _loadDevices();
    }
  }

  void _clearDeviceFilters() {
    setState(() {
      deviceTypeFilter = null;
      onlineStatusFilter = null;
      selectedDevice = devices.firstOrNull;
    });
    _loadAnalytics();
  }

  Widget _scrollableEmpty(Widget child) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(constraints: BoxConstraints(minHeight: constraints.maxHeight), child: child)));

  Widget _buildAnalyticsContent() {
    if (isLoading && !_hasCurrentReadings) {
      return Center(child: CircularProgressIndicator(color: GasPalette.primary));
    }
    if (errorMessage != null && !_hasCurrentReadings) {
      return _scrollableEmpty(AppEmptyState(kind: AppEmptyStateKind.offline,
        title: _inventoryLoaded ? 'Readings could not be loaded' : 'Equipment could not be loaded',
        message: 'Check your connection and try again.', actionLabel: 'Retry',
        onAction: _inventoryLoaded ? () => _loadAnalytics() : () => _loadDevices()));
    }
    if (_inventoryLoaded && devices.isEmpty) {
      return _scrollableEmpty(const AppEmptyState(kind: AppEmptyStateKind.devices,
        title: 'No devices yet', message: 'Add equipment to this account to see its performance here.'));
    }
    if (selectedDevice == null) {
      return _scrollableEmpty(AppEmptyState(kind: AppEmptyStateKind.results,
        title: 'No matching devices', message: 'Clear the device filters to see all your equipment.',
        actionLabel: 'Clear filters', onAction: _clearDeviceFilters));
    }
    if (_isGasDevice) {
      final device = selectedDevice!;
      return SingleChildScrollView(padding: const EdgeInsets.all(16),
        child: GasDashboardCard(key: ValueKey('gas-${widget.companyId}-${device.deviceId}'),
          device: app.Device(id: device.id, name: device.name,
            deviceId: device.deviceId, deviceType: device.deviceType, isOnline: device.isOnline)));
    }
    if (!_hasCurrentReadings) {
      return _scrollableEmpty(AppEmptyState(kind: AppEmptyStateKind.readings,
        title: 'No readings in this period', message: 'Try another date range, or wait for this device to report a reading.',
        actionLabel: 'Refresh readings', onAction: () => _loadAnalytics()));
    }
    return LayoutBuilder(builder: (context, constraints) => Column(children: [
      OfflineSnapshotBanner(client: _offline, onRetry: () => _loadDevices()),
      if (errorMessage != null)
        ConstrainedBox(constraints: BoxConstraints(maxHeight: constraints.maxHeight * .4),
          child: SingleChildScrollView(child: AppEmptyState(kind: AppEmptyStateKind.offline, compact: true,
          title: 'Refresh unavailable',
          message: 'Showing the readings loaded ${_lastAnalyticsLoad != null ? DateFormat('d MMM, HH:mm').format(_lastAnalyticsLoad!) : 'previously'}. Check your connection and retry.',
          actionLabel: 'Retry', onAction: () => _loadAnalytics()))),
      if (isLoading) const LinearProgressIndicator(minHeight: 2),
      Expanded(child: _buildDashboard()),
    ]));
  }

  @override
  void dispose() {
    _offline.close();
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (selectedDevice != null && !_isGasDevice) {
        _loadAnalytics(
            showLoading: false); // Background refresh without loading indicator
      }
    });
  }

  Future<void> _loadDevices() async {
    final generation = ++_inventoryGeneration;
    final companyId = widget.companyId;
    setState(() { isLoading = true; errorMessage = null; });
    try {
      final deviceList = await ApiService.getDevices(companyId, reader: _offline);
      if (!mounted || generation != _inventoryGeneration || companyId != widget.companyId) return;
      setState(() {
        devices = deviceList;
        _inventoryLoaded = true;
        final filtered = _getFilteredDevices();
        selectedDevice = filtered.where((device) => device.deviceId == selectedDevice?.deviceId).firstOrNull ?? filtered.firstOrNull;
      });
      await _loadAnalytics();
    } catch (error) {
      if (!mounted || generation != _inventoryGeneration || companyId != widget.companyId) return;
      setState(() { errorMessage = 'Equipment could not be loaded'; isLoading = false; isInitialLoad = false; });
    }
  }

  Future<void> _loadAnalytics({bool showLoading = true}) async {
    final generation = ++_analyticsGeneration;
    final targetKey = _analyticsKey;
    if (selectedDevice == null || _isGasDevice) {
      setState(() { _clearAnalytics(); isLoading = false; isInitialLoad = false; errorMessage = null; });
      return;
    }
    final targetDeviceId = selectedDevice!.deviceId;
    final deviceType = selectedDevice!.deviceType;
    final companyId = widget.companyId;
    final requestedStart = startDate.toIso8601String();
    final requestedEnd = endDate.toIso8601String();
    setState(() {
      if (_loadedAnalyticsKey != targetKey) { _offline.resetStatus(preserveInventory: true); _clearAnalytics(); }
      isLoading = showLoading;
      errorMessage = null;
    });
    try {
      final rawData = await ApiService.getDeviceAnalyticsRaw(
        reader: _offline,
        deviceId: targetDeviceId, startDate: requestedStart, endDate: requestedEnd, companyId: companyId);
      if (!mounted || generation != _analyticsGeneration || targetKey != _analyticsKey) return;
      // Parse before replacing saved data so a malformed response preserves
      // the last successful readings for this exact device and date range.
      final parsed = switch (deviceType) {
        'device2' => Device2Analytics.fromJson(rawData),
        'device3' => Device3Analytics.fromJson(rawData),
        'device4' => Device4Analytics.fromJson(rawData),
        'device5' => Device5Analytics.fromJson(rawData),
        'device6' => Device6Analytics.fromJson(rawData),
        'device7' => Device7Analytics.fromJson(rawData),
        _ => DeviceAnalytics.fromJson(rawData),
      };
      setState(() {
        _clearAnalytics();
        if (parsed is Device2Analytics) device2AnalyticsData = parsed;
        if (parsed is Device3Analytics) device3AnalyticsData = parsed;
        if (parsed is Device4Analytics) device4AnalyticsData = parsed;
        if (parsed is Device5Analytics) device5AnalyticsData = parsed;
        if (parsed is Device6Analytics) device6AnalyticsData = parsed;
        if (parsed is Device7Analytics) device7AnalyticsData = parsed;
        if (parsed is DeviceAnalytics) analyticsData = parsed;
        _hasReadings = _responseHasReadings(rawData);
        _loadedAnalyticsKey = targetKey;
        _lastAnalyticsLoad = DateTime.now();
        isLoading = false;
        isInitialLoad = false;
        errorMessage = null;
      });
    } catch (error) {
      if (!mounted || generation != _analyticsGeneration || targetKey != _analyticsKey) return;
      setState(() { errorMessage = 'Readings could not be loaded'; isLoading = false; isInitialLoad = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isPhoneLayout(context) ? GasPalette.page : Tone.bg(const Color(0xFFF8FAFC)),
      child: Column(children: [
        if (isPhoneLayout(context))
          const MobileScreenHeader(title: 'Performance', padding: EdgeInsets.fromLTRB(16, 20, 16, 12))
        else
          const CompactHeader(title: 'Device Performance', description: 'Monitor and analyze device analytics in real-time', icon: Icons.analytics_rounded),
        if (devices.isNotEmpty) _buildControlPanel(),
        Expanded(child: _buildAnalyticsContent()),
      ]),
    );
  }

  List<Device> _getFilteredDevices() {
    var filtered = devices.toList();
    if (onlineStatusFilter == 'online') {
      filtered = filtered.where((d) => d.isOnline).toList();
    } else if (onlineStatusFilter == 'offline') {
      filtered = filtered.where((d) => !d.isOnline).toList();
    }
    if (deviceTypeFilter != null) {
      filtered =
          filtered.where((d) => d.deviceType == deviceTypeFilter).toList();
    }
    return filtered;
  }

  String _getDeviceTypeLabel(String type) {
    switch (type) {
      case 'device1':
        return 'Refrigeration Units';
      case 'device2':
        return 'Multi-Zone Temp';
      case 'device3':
        return 'Ice Machine';
      case 'device4':
        return 'Multi-Compressor';
      case 'device5':
        return 'Relay Controller';
      case 'device6':
        return 'Pressure Monitor';
      case 'device7':
        return 'Bottle Vetting';
      default:
        return type;
    }
  }

  Widget _buildFilterButton() {
    final hasActiveFilter =
        deviceTypeFilter != null || onlineStatusFilter != null;
    return PopupMenuButton<String>(
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.filter_list_rounded,
              color: Constants.ctaColorLight, size: 22),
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
        final deviceTypes = devices.map((d) => d.deviceType).toSet().toList()
          ..sort();
        return [
          PopupMenuItem(
            value: 'all',
            child: Row(
              children: [
                Icon(Icons.devices,
                    size: 18,
                    color:
                        deviceTypeFilter == null && onlineStatusFilter == null
                            ? Constants.ctaColorLight
                            : Tone.fg(Colors.grey)),
                SizedBox(width: 8),
                Text('All Devices',
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: deviceTypeFilter == null &&
                                onlineStatusFilter == null
                            ? FontWeight.w600
                            : FontWeight.w400)),
              ],
            ),
          ),
          PopupMenuDivider(),
          PopupMenuItem(
            value: 'online',
            child: Row(
              children: [
                Icon(Icons.wifi,
                    size: 18,
                    color: onlineStatusFilter == 'online'
                        ? Tone.fg(Colors.green)
                        : Tone.fg(Colors.grey)),
                SizedBox(width: 8),
                Text('Online',
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: onlineStatusFilter == 'online'
                            ? FontWeight.w600
                            : FontWeight.w400)),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'offline',
            child: Row(
              children: [
                Icon(Icons.wifi_off,
                    size: 18,
                    color: onlineStatusFilter == 'offline'
                        ? Tone.fg(Colors.red)
                        : Tone.fg(Colors.grey)),
                SizedBox(width: 8),
                Text('Offline',
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: onlineStatusFilter == 'offline'
                            ? FontWeight.w600
                            : FontWeight.w400)),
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
                    Icon(Icons.memory,
                        size: 18,
                        color: deviceTypeFilter == type
                            ? Constants.ctaColorLight
                            : Tone.fg(Colors.grey)),
                    SizedBox(width: 8),
                    Text(typeLabel,
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: deviceTypeFilter == type
                                ? FontWeight.w600
                                : FontWeight.w400)),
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
            onlineStatusFilter =
                onlineStatusFilter == 'online' ? null : 'online';
          } else if (value == 'offline') {
            onlineStatusFilter =
                onlineStatusFilter == 'offline' ? null : 'offline';
          } else if (value.startsWith('type_')) {
            final type = value.substring(5);
            deviceTypeFilter = deviceTypeFilter == type ? null : type;
          }
          // Reset selected device if it's no longer in filtered list
          final filtered = _getFilteredDevices();
          if (selectedDevice == null ||
              !filtered.any((d) => d.deviceId == selectedDevice!.deviceId)) {
            selectedDevice = filtered.isNotEmpty ? filtered.first : null;
          }
        });
        _loadAnalytics();
      },
    );
  }

  Widget _buildPhoneControls() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: DropdownButtonFormField<String>(
          key: ValueKey(selectedDevice?.deviceId),
          initialValue: _getFilteredDevices().any((device) => device.deviceId == selectedDevice?.deviceId) ? selectedDevice?.deviceId : null,
          isExpanded: true,
          style: gasBody(context).copyWith(color: GasPalette.ink),
          decoration: mobileInputDecoration(
              context,
              const InputDecoration(
                  labelText: 'Equipment', hintText: 'Select a device')),
          items: _getFilteredDevices()
              .map((device) => DropdownMenuItem(
                    value: device.deviceId,
                    child: Text(
                        '${device.name} · ${device.isOnline ? 'Online' : 'Offline'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              selectedDevice =
                  devices.firstWhere((device) => device.deviceId == value);
            });
            _loadAnalytics();
          },
        )),
        const SizedBox(width: 6),
        Tooltip(message: 'Filter devices', child: _buildFilterButton()),
      ]),
      const SizedBox(height: 4),
      if (!_isGasDevice) Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              dense: true,
              minTileHeight: 44,
              title: Text(
                  '${DateFormat('d MMM').format(startDate)} – ${DateFormat('d MMM yyyy').format(endDate)}',
                  style:
                      gasSmall(context).copyWith(fontWeight: FontWeight.w600)),
              children: [
                _phoneDateField(
                    'Start date', startDate, () => _selectDate(true)),
                const SizedBox(height: 12),
                _phoneDateField('End date', endDate, () => _selectDate(false)),
                const SizedBox(height: 12),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _loadAnalytics,
                      style: FilledButton.styleFrom(
                          backgroundColor: GasPalette.primary,
                          foregroundColor: Tone.fg(Colors.white),
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(32))),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Refresh readings'),
                    )),
              ],
            )),
      ),
    ]);
  }

  Widget _phoneDateField(String label, DateTime date, VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: InputDecorator(
          decoration:
              mobileInputDecoration(context, InputDecoration(labelText: label)),
          child: Text(DateFormat('d MMM yyyy').format(date),
              style: gasBody(context).copyWith(color: GasPalette.ink)),
        ),
      );

  Widget _buildControlPanel() {
    if (isPhoneLayout(context)) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .45,
          ),
          child: SingleChildScrollView(child: _buildPhoneControls()),
        ),
      );
    }

    final isMobile = _isMobile(context);

    return Container(
      margin: isPhoneLayout(context)
          ? const EdgeInsets.fromLTRB(16, 0, 16, 12)
          : EdgeInsets.all(isMobile ? 12 : 16),
      padding: EdgeInsets.all(
        isPhoneLayout(context) ? 12 : (isMobile ? 16 : 20),
      ),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          isMobile
              ? ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .45,
                  ),
                  child: SingleChildScrollView(child: _buildPhoneControls()),
                )
              : Row(
                  children: [
                    // ───────── Device selector ─────────
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Tone.bg(const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(
                            isPhoneLayout(context) ? 32 : 36,
                          ),
                          border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedDevice?.deviceId,
                            hint: Text(
                              'Select Device',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Tone.fg(const Color(0xFF64748B)),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            icon: Icon(
                              Icons.keyboard_arrow_down,
                              color: Constants.ctaColorLight,
                            ),
                            isExpanded: true,
                            items: [
                              ..._getFilteredDevices().map(
                                (device) => DropdownMenuItem<String>(
                                  value: device.deviceId,
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        margin: const EdgeInsets.only(right: 8),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: device.isOnline
                                              ? Tone.bg(Colors.green)
                                              : Tone.bg(Colors.grey),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          '${device.name} - ${device.isOnline ? 'Online' : 'Offline'}',
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (String? newValue) {
                              if (newValue == null) return;
                              setState(() {
                                selectedDevice = devices.firstWhere(
                                  (d) => d.deviceId == newValue,
                                );
                              });
                              _loadAnalytics();
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Tone.bg(const Color(0xFFF8FAFC)),
                        borderRadius: BorderRadius.circular(
                          isPhoneLayout(context) ? 32 : 36,
                        ),
                        border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
                      ),
                      child: _buildFilterButton(),
                    ),
                    const SizedBox(width: 12),

                    // ───────── Start date ─────────
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Tone.bg(const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(
                            isPhoneLayout(context) ? 32 : 36,
                          ),
                          border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
                        ),
                        child: InkWell(
                          onTap: () => _selectDate(true),
                          borderRadius: BorderRadius.circular(
                            isPhoneLayout(context) ? 32 : 36,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 18,
                                  color: Constants.ctaColorLight,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Start Date',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: Tone.fg(const Color(0xFF64748B)),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        DateFormat('MMM dd, yyyy')
                                            .format(startDate),
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: Tone.fg(const Color(0xFF1E293B)),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Constants.ctaColorLight,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ───────── End date ─────────
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Tone.bg(const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(
                            isPhoneLayout(context) ? 32 : 36,
                          ),
                          border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
                        ),
                        child: InkWell(
                          onTap: () => _selectDate(false),
                          borderRadius: BorderRadius.circular(
                            isPhoneLayout(context) ? 32 : 36,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 18,
                                  color: Constants.ctaColorLight,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'End Date',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: Tone.fg(const Color(0xFF64748B)),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        DateFormat('MMM dd, yyyy')
                                            .format(endDate),
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: Tone.fg(const Color(0xFF1E293B)),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Constants.ctaColorLight,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ───────── Refresh button ─────────
                    ElevatedButton.icon(
                      onPressed: _loadAnalytics,
                      icon: Icon(Icons.refresh_rounded, size: 18),
                      label: Text('Refresh'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Constants.ctaColorLight,
                        foregroundColor: Tone.fg(Colors.white),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            isPhoneLayout(context) ? 32 : 36,
                          ),
                        ),
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        textStyle: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Future<void> _selectDate(bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? startDate : endDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          startDate = _dayStart(picked);
        } else {
          endDate = _dayEnd(picked);
        }
      });
    }
  }

  Widget _buildTemperatureDetailsCard() {
    final tempAnalytics = analyticsData!.enhancedTemperatureAnalytics;
    final isMobile = _isMobile(context);

    // Check for temperature errors/warnings - updated to use coil temperature for broader range
    bool hasError = tempAnalytics.maxCoilTemperature > 80 ||
        tempAnalytics.minCoilTemperature < -10 ||
        tempAnalytics.maxAirTemperature > 40 ||
        tempAnalytics.minAirTemperature < -5;

    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError ? Tone.bg(const Color(0xFFEF4444)) : Tone.bg(const Color(0xFFF1F5F9)),
          width: hasError ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hasError
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.thermostat_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Temperature Analysis',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 14 : 16,
                          fontWeight: FontWeight.w600,
                          color: Tone.fg(const Color(0xFF0F172A)),
                        ),
                      ),
                      Text(
                        '${tempAnalytics.totalReadings} total readings',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 11 : 12,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasError)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Tone.bg(const Color(0xFFEF4444)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'WARNING',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Temperature breakdown - FIXED coil temperature section
            SizedBox(
              width: double.infinity,
              child: isMobile
                  ? Column(
                      children: [
                        _buildInfoSection4(
                          'Air Temperature',
                          '${tempAnalytics.minAirTemperature.toStringAsFixed(1)}°C - ${tempAnalytics.maxAirTemperature.toStringAsFixed(1)}°C',
                          'Average: ${tempAnalytics.avgAirTemperature.toStringAsFixed(1)}°C | Variance: ±${tempAnalytics.airTemperatureVariance.toStringAsFixed(1)}',
                          'Low: ${_formatTimestamp(tempAnalytics.minAirTempTimestamp ?? "")} • High: ${_formatTimestamp(tempAnalytics.maxAirTempTimestamp ?? "")}',
                          Icons.air_rounded,
                        ),
                        const SizedBox(height: 12),
                        _buildInfoSection4(
                          'Drain Temperature',
                          '${tempAnalytics.minDrainTemperature.toStringAsFixed(1)}°C - ${tempAnalytics.maxDrainTemperature.toStringAsFixed(1)}°C',
                          'Average: ${tempAnalytics.avgDrainTemperature.toStringAsFixed(1)}°C | Variance: ±${tempAnalytics.drainTemperatureVariance.toStringAsFixed(1)}',
                          'Low: ${_formatTimestamp(tempAnalytics.minDrainTempTimestamp ?? "")} • High: ${_formatTimestamp(tempAnalytics.maxDrainTempTimestamp ?? "")}',
                          Icons.water_drop_outlined,
                        ),
                        const SizedBox(height: 12),
                        _buildInfoSection4(
                          'Coil Temperature',
                          '${tempAnalytics.minCoilTemperature.toStringAsFixed(1)}°C - ${tempAnalytics.maxCoilTemperature.toStringAsFixed(1)}°C',
                          'Average: ${tempAnalytics.avgCoilTemperature.toStringAsFixed(1)}°C | Variance: ±${tempAnalytics.coilTemperatureVariance.toStringAsFixed(1)}',
                          'Low: ${_formatTimestamp(tempAnalytics.minCoilTempTimestamp ?? "")} • High: ${_formatTimestamp(tempAnalytics.maxCoilTempTimestamp ?? "")}',
                          Icons.device_thermostat_rounded,
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: _buildInfoSection4(
                            'Air Temperature',
                            '${tempAnalytics.minAirTemperature.toStringAsFixed(1)}°C - ${tempAnalytics.maxAirTemperature.toStringAsFixed(1)}°C',
                            'Average: ${tempAnalytics.avgAirTemperature.toStringAsFixed(1)}°C | Variance: ±${tempAnalytics.airTemperatureVariance.toStringAsFixed(1)}',
                            'Low: ${_formatTimestamp(tempAnalytics.minAirTempTimestamp ?? "")} • High: ${_formatTimestamp(tempAnalytics.maxAirTempTimestamp ?? "")}',
                            Icons.air_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoSection4(
                            'Drain Temperature',
                            '${tempAnalytics.minDrainTemperature.toStringAsFixed(1)}°C - ${tempAnalytics.maxDrainTemperature.toStringAsFixed(1)}°C',
                            'Average: ${tempAnalytics.avgDrainTemperature.toStringAsFixed(1)}°C | Variance: ±${tempAnalytics.drainTemperatureVariance.toStringAsFixed(1)}',
                            'Low: ${_formatTimestamp(tempAnalytics.minDrainTempTimestamp ?? "")} • High: ${_formatTimestamp(tempAnalytics.maxDrainTempTimestamp ?? "")}',
                            Icons.water_drop_outlined,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoSection4(
                            'Coil Temperature',
                            '${tempAnalytics.minCoilTemperature.toStringAsFixed(1)}°C - ${tempAnalytics.maxCoilTemperature.toStringAsFixed(1)}°C',
                            'Average: ${tempAnalytics.avgCoilTemperature.toStringAsFixed(1)}°C | Variance: ±${tempAnalytics.coilTemperatureVariance.toStringAsFixed(1)}',
                            'Low: ${_formatTimestamp(tempAnalytics.minCoilTempTimestamp ?? "")} • High: ${_formatTimestamp(tempAnalytics.maxCoilTempTimestamp ?? "")}',
                            Icons.device_thermostat_rounded,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoSection4(String title, String value, String subtitle,
      String timestamps, IconData icon) {
    final isMobile = _isMobile(context);
    return Container(
      width: isMobile ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(const Color(0xFFFAFAFA)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Tone.fg(const Color(0xFF64748B))),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(const Color(0xFF64748B)),
                ),
              )),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Tone.fg(const Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Tone.fg(const Color(0xFF64748B)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            timestamps,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Tone.fg(const Color(0xFF94A3B8)),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPressureDetailsCard() {
    final pressureAnalytics = analyticsData!.enhancedPressureAnalytics;
    final isMobile = _isMobile(context);

    // Check for pressure errors
    bool hasError = pressureAnalytics.avgPressureDifferential > 50 ||
        pressureAnalytics.avgPressureHigh > 200;

    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError ? Tone.bg(const Color(0xFFEF4444)) : Tone.bg(const Color(0xFFF1F5F9)),
          width: hasError ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hasError
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.speed_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pressure Analysis',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 14 : 16,
                          fontWeight: FontWeight.w600,
                          color: Tone.fg(const Color(0xFF0F172A)),
                        ),
                      ),
                      Text(
                        '${pressureAnalytics.totalReadings} total readings',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 11 : 12,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasError)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Tone.bg(const Color(0xFFEF4444)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'HIGH PRESSURE',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Pressure metrics
            SizedBox(
              width: double.infinity,
              child: isMobile
                  ? Column(
                      children: [
                        _buildMetricCard(
                          'Low Pressure',
                          '${pressureAnalytics.avgPressureLow.toStringAsFixed(1)} PSI',
                          '${pressureAnalytics.minPressureLow.toStringAsFixed(1)} - ${pressureAnalytics.maxPressureLow.toStringAsFixed(1)} PSI',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'High Pressure',
                          '${pressureAnalytics.avgPressureHigh.toStringAsFixed(1)} PSI',
                          '${pressureAnalytics.minPressureHigh.toStringAsFixed(1)} - ${pressureAnalytics.maxPressureHigh.toStringAsFixed(1)} PSI',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'Differential',
                          '${pressureAnalytics.avgPressureDifferential.toStringAsFixed(1)} PSI',
                          'Average difference',
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        _buildMetricCard(
                          'Low Pressure',
                          '${pressureAnalytics.avgPressureLow.toStringAsFixed(1)} PSI',
                          '${pressureAnalytics.minPressureLow.toStringAsFixed(1)} - ${pressureAnalytics.maxPressureLow.toStringAsFixed(1)} PSI',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'High Pressure',
                          '${pressureAnalytics.avgPressureHigh.toStringAsFixed(1)} PSI',
                          '${pressureAnalytics.minPressureHigh.toStringAsFixed(1)} - ${pressureAnalytics.maxPressureHigh.toStringAsFixed(1)} PSI',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'Differential',
                          '${pressureAnalytics.avgPressureDifferential.toStringAsFixed(1)} PSI',
                          'Average difference',
                        ),
                      ],
                    ),
            ),

            const SizedBox(height: 16),

            // Pressure extremes with timestamps
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Tone.bg(const Color(0xFFF8FAFC)),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pressure Extremes',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(const Color(0xFF0F172A)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: isMobile
                        ? Column(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Lowest Pressure',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Tone.fg(const Color(0xFF64748B)),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${pressureAnalytics.minPressureLow.toStringAsFixed(2)} PSI',
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Constants.ctaColorLight,
                                    ),
                                  ),
                                  if (pressureAnalytics
                                          .minPressureLowTimestamp !=
                                      null)
                                    Text(
                                      _formatTimestamp(pressureAnalytics
                                              .minPressureLowTimestamp ??
                                          ""),
                                      style: GoogleFonts.inter(
                                        fontSize: 10,
                                        color: Tone.fg(const Color(0xFF94A3B8)),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                height: 1,
                                color: Tone.bg(const Color(0xFFE2E8F0)),
                              ),
                              const SizedBox(height: 16),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Highest Pressure',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Tone.fg(const Color(0xFF64748B)),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${pressureAnalytics.maxPressureHigh.toStringAsFixed(2)} PSI',
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Constants.ctaColorLight,
                                    ),
                                  ),
                                  if (pressureAnalytics
                                          .maxPressureHighTimestamp !=
                                      null)
                                    Text(
                                      _formatTimestamp(pressureAnalytics
                                              .maxPressureHighTimestamp ??
                                          ""),
                                      style: GoogleFonts.inter(
                                        fontSize: 10,
                                        color: Tone.fg(const Color(0xFF94A3B8)),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Lowest Pressure',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Tone.fg(const Color(0xFF64748B)),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${pressureAnalytics.minPressureLow.toStringAsFixed(2)} PSI',
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Constants.ctaColorLight,
                                      ),
                                    ),
                                    if (pressureAnalytics
                                            .minPressureLowTimestamp !=
                                        null)
                                      Text(
                                        _formatTimestamp(pressureAnalytics
                                                .minPressureLowTimestamp ??
                                            ""),
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          color: Tone.fg(const Color(0xFF94A3B8)),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 50,
                                color: Tone.bg(const Color(0xFFE2E8F0)),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Highest Pressure',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Tone.fg(const Color(0xFF64748B)),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${pressureAnalytics.maxPressureHigh.toStringAsFixed(2)} PSI',
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Constants.ctaColorLight,
                                      ),
                                    ),
                                    if (pressureAnalytics
                                            .maxPressureHighTimestamp !=
                                        null)
                                      Text(
                                        _formatTimestamp(pressureAnalytics
                                                .maxPressureHighTimestamp ??
                                            ""),
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          color: Tone.fg(const Color(0xFF94A3B8)),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: isMobile
                        ? Column(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Highest Pressure (Low Side)',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Constants.ctaColorLight,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${pressureAnalytics.maxPressureLow.toStringAsFixed(2)} PSI',
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Constants.ctaColorLight,
                                    ),
                                  ),
                                  if (pressureAnalytics
                                          .maxPressureLowTimestamp !=
                                      null)
                                    Text(
                                      _formatTimestamp(pressureAnalytics
                                              .maxPressureLowTimestamp ??
                                          ""),
                                      style: GoogleFonts.inter(
                                        fontSize: 10,
                                        color: Tone.fg(const Color(0xFF94A3B8)),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                height: 1,
                                width: double.infinity,
                                color: Tone.bg(const Color(0xFFE2E8F0)),
                              ),
                              const SizedBox(height: 16),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Lowest Pressure (High Side)',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Tone.fg(const Color(0xFF64748B)),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${pressureAnalytics.minPressureHigh.toStringAsFixed(2)} PSI',
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Constants.ctaColorLight,
                                    ),
                                  ),
                                  if (pressureAnalytics
                                          .minPressureHighTimestamp !=
                                      null)
                                    Text(
                                      _formatTimestamp(pressureAnalytics
                                              .minPressureHighTimestamp ??
                                          ""),
                                      style: GoogleFonts.inter(
                                        fontSize: 10,
                                        color: Tone.fg(const Color(0xFF94A3B8)),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Highest Pressure (Low Side)',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Constants.ctaColorLight,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${pressureAnalytics.maxPressureLow.toStringAsFixed(2)} PSI',
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Constants.ctaColorLight,
                                      ),
                                    ),
                                    if (pressureAnalytics
                                            .maxPressureLowTimestamp !=
                                        null)
                                      Text(
                                        _formatTimestamp(pressureAnalytics
                                                .maxPressureLowTimestamp ??
                                            ""),
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          color: Tone.fg(const Color(0xFF94A3B8)),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 50,
                                color: Tone.bg(const Color(0xFFE2E8F0)),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Lowest Pressure (High Side)',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Tone.fg(const Color(0xFF64748B)),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${pressureAnalytics.minPressureHigh.toStringAsFixed(2)} PSI',
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Constants.ctaColorLight,
                                      ),
                                    ),
                                    if (pressureAnalytics
                                            .minPressureHighTimestamp !=
                                        null)
                                      Text(
                                        _formatTimestamp(pressureAnalytics
                                                .minPressureHighTimestamp ??
                                            ""),
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          color: Tone.fg(const Color(0xFF94A3B8)),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompressorDetailsCard() {
    final enhanced = analyticsData!.enhancedCompressorAnalytics;
    final analytics = enhanced.analytics;
    final status = enhanced.currentStatus;
    final isMobile = _isMobile(context);

    // Check for compressor errors
    bool hasError = status.currentTotalAmps > 30 ||
        enhanced.statistics.dutyCyclePercentage > 80;

    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError ? Tone.bg(const Color(0xFFEF4444)) : Tone.bg(const Color(0xFFF1F5F9)),
          width: hasError ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with status
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hasError
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.settings_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Compressor Analysis',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 14 : 16,
                          fontWeight: FontWeight.w600,
                          color: Tone.fg(const Color(0xFF0F172A)),
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: status.isRunning
                                  ? Tone.bg(const Color(0xFF10B981))
                                  : Tone.bg(const Color(0xFF6B7280)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status.isRunning
                                ? 'Currently Running'
                                : 'Currently Stopped',
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 11 : 12,
                              color: Tone.fg(const Color(0xFF64748B)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (hasError)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Tone.bg(const Color(0xFFEF4444)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'HIGH LOAD',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Compressor metrics - First row
            SizedBox(
              width: double.infinity,
              child: isMobile
                  ? Column(
                      children: [
                        _buildMetricCard(
                          'Start Cycles',
                          '${enhanced.statistics.totalStartCycles}',
                          'Compressor start events',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'Stop Cycles',
                          '${enhanced.statistics.totalStopCycles}',
                          'Compressor stop events',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'Duty Cycle',
                          '${enhanced.statistics.dutyCyclePercentage.toStringAsFixed(1)}%',
                          'Runtime percentage',
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        _buildMetricCard(
                          'Start Cycles',
                          '${enhanced.statistics.totalStartCycles}',
                          'Compressor start events',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'Stop Cycles',
                          '${enhanced.statistics.totalStopCycles}',
                          'Compressor stop events',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'Duty Cycle',
                          '${enhanced.statistics.dutyCyclePercentage.toStringAsFixed(1)}%',
                          'Runtime percentage',
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),

            // Second row - Load and readings
            SizedBox(
              width: double.infinity,
              child: isMobile
                  ? Column(
                      children: [
                        _buildMetricCard(
                          'Current Load',
                          '${status.currentTotalAmps.toStringAsFixed(1)}A',
                          'Running avg: ${analytics.avgAmpsWhenRunning.toStringAsFixed(1)}A',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'On Readings',
                          '${enhanced.statistics.totalOnReadings}',
                          'Off: ${enhanced.statistics.totalOffReadings}',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'Runtime',
                          '${analytics.currentStateDurationMinutes.toStringAsFixed(0)} min',
                          status.isRunning
                              ? 'Current session'
                              : 'Since stopped',
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        _buildMetricCard(
                          'Current Load',
                          '${status.currentTotalAmps.toStringAsFixed(1)}A',
                          'Running avg: ${analytics.avgAmpsWhenRunning.toStringAsFixed(1)}A',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'On Readings',
                          '${enhanced.statistics.totalOnReadings}',
                          'Off: ${enhanced.statistics.totalOffReadings}',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'Runtime',
                          '${analytics.currentStateDurationMinutes.toStringAsFixed(0)} min',
                          status.isRunning
                              ? 'Current session'
                              : 'Since stopped',
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),

            // Performance summary
            SizedBox(
              width: double.infinity,
              child: isMobile
                  ? Column(
                      children: [
                        _buildInfoCompressorSection(
                          'Longest Off',
                          analytics.longestOffStart != null
                              ? '${analytics.longestOffDurationMinutes.toStringAsFixed(1)} min'
                              : 'No data',
                          analytics.longestOffStart != null
                              ? 'Started: ${_formatTimestamp(analytics.longestOffStart!)}'
                              : 'No off periods recorded',
                          Icons.power_off_rounded,
                        ),
                        const SizedBox(height: 12),
                        _buildInfoCompressorSection(
                          'Longest On',
                          analytics.longestOnStart != null
                              ? '${analytics.longestOnDurationMinutes.toStringAsFixed(1)} min'
                              : 'No data',
                          analytics.longestOnStart != null
                              ? 'Started: ${_formatTimestamp(analytics.longestOnStart!)}'
                              : 'No on periods recorded',
                          Icons.power_rounded,
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: _buildInfoCompressorSection(
                            'Longest Off',
                            analytics.longestOffStart != null
                                ? '${analytics.longestOffDurationMinutes.toStringAsFixed(1)} min'
                                : 'No data',
                            analytics.longestOffStart != null
                                ? 'Started: ${_formatTimestamp(analytics.longestOffStart!)}'
                                : 'No off periods recorded',
                            Icons.power_off_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoCompressorSection(
                            'Longest On',
                            analytics.longestOnStart != null
                                ? '${analytics.longestOnDurationMinutes.toStringAsFixed(1)} min'
                                : 'No data',
                            analytics.longestOnStart != null
                                ? 'Started: ${_formatTimestamp(analytics.longestOnStart!)}'
                                : 'No on periods recorded',
                            Icons.power_rounded,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, String subtitle) {
    final isMobile = _isMobile(context);
    final card = Container(
      width: isMobile ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(const Color(0xFFFAFAFA)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Tone.fg(const Color(0xFF64748B)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Tone.fg(const Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Tone.fg(const Color(0xFF64748B)),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    return isMobile ? card : Expanded(child: card);
  }

  Widget _buildInfoSection(
      String title, String value, String subtitle, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(const Color(0xFFFAFAFA)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Tone.fg(const Color(0xFF64748B))),
              const SizedBox(width: 6),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(const Color(0xFF64748B)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Tone.fg(const Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Tone.fg(const Color(0xFF64748B)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSectionTemp(String title, String value, String subtitle,
      String timestamps, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(const Color(0xFFFAFAFA)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Tone.fg(const Color(0xFF64748B))),
              const SizedBox(width: 6),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(const Color(0xFF64748B)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Tone.fg(const Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Tone.fg(const Color(0xFF64748B)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            timestamps,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Tone.fg(const Color(0xFF94A3B8)),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    // Route to device-specific dashboard based on device type
    final deviceType = selectedDevice?.deviceType ?? 'device1';

    Widget _noDataWidget() => Center(
          child: isLoading
              ? CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(Constants.ctaColorLight),
                )
              : Text(
                  'No data available for this device',
                  style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])),
                ),
        );

    if (deviceType == 'device2') {
      if (device2AnalyticsData == null) return _noDataWidget();
      return _buildDevice2Dashboard();
    } else if (deviceType == 'device3') {
      if (device3AnalyticsData == null) return _noDataWidget();
      return _buildDevice3Dashboard();
    } else if (deviceType == 'device4') {
      if (device4AnalyticsData == null) return _noDataWidget();
      return _buildDevice4Dashboard();
    } else if (deviceType == 'device5') {
      if (device5AnalyticsData == null) return _noDataWidget();
      return _buildDevice5Dashboard();
    } else if (deviceType == 'device6') {
      if (device6AnalyticsData == null) return _noDataWidget();
      return _buildDevice6Dashboard();
    } else if (deviceType == 'device7') {
      if (device7AnalyticsData == null) return _noDataWidget();
      return _buildDevice7Dashboard();
    } else {
      if (analyticsData == null) return _noDataWidget();
      return _buildDevice1Dashboard();
    }
  }

  // Device 2 Dashboard (Multi-zone temperature monitoring)
  Widget _buildDevice2Dashboard() {
    final isMobile = _isMobile(context);
    final padding = isPhoneLayout(context) ? 16.0 : (isMobile ? 12.0 : 16.0);
    final spacing = isMobile ? 8.0 : 12.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with health score
          _buildDevice2Header(),
          SizedBox(height: spacing),

          // Zone Temperature Grid
          _buildDevice2ZoneGrid(),
          SizedBox(height: spacing),

          // All Zones Temperature Trends Chart
          _buildChart(
            'All Zones Temperature Trends',
            _buildDevice2AllZonesChart(),
          ),
          SizedBox(height: spacing),

          // Min/Max Temperature Range Chart
          _buildChart(
            'Temperature Range (Min/Max)',
            _buildDevice2MinMaxChart(),
          ),
          SizedBox(height: spacing),

          // Zone Comparison Bar Chart
          _buildChart(
            'Zone Temperature Comparison',
            _buildDevice2ZoneComparisonChart(),
          ),
          SizedBox(height: spacing),

          // Zone Statistics Summary
          _buildDevice2ZoneSummary(),
        ],
      ),
    );
  }

  Widget _buildDevice2Header() {
    final data = device2AnalyticsData;
    final healthScore =
        data?.realTimeInsights.deviceHealthScore.overallScore ?? 0.0;
    final healthGrade =
        data?.realTimeInsights.deviceHealthScore.healthGrade ?? 'N/A';
    final totalReadings = data?.zoneSummary.totalReadings ?? 0;

    if (isPhoneLayout(context)) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('8 temperature zones', style: gasTitle(context)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text('$totalReadings readings', style: gasSmall(context)),
                Text(
                  'Health ${healthScore.toStringAsFixed(0)}% · $healthGrade',
                  style: gasSmall(context)
                      .copyWith(color: _getHealthColor(healthScore)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 12),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.grey.shade200),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Multi-Zone Temperature Monitor',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Monitoring 8 temperature zones | $totalReadings readings',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Tone.fg(Colors.grey[600]),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: _getHealthColor(healthScore).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _getHealthColor(healthScore).withOpacity(0.3),
              ),
            ),
            child: Column(
              children: [
                Text(
                  'Health',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: Tone.fg(Colors.grey[600]),
                  ),
                ),
                Text(
                  '${healthScore.toStringAsFixed(0)}%',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _getHealthColor(healthScore),
                  ),
                ),
                Text(
                  healthGrade,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: _getHealthColor(healthScore),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getHealthColor(double score) {
    if (score >= 80) return Tone.auto(Colors.green);
    if (score >= 60) return Tone.auto(Colors.orange);
    return Tone.auto(Colors.red);
  }

  Widget _buildDevice2ZoneGrid() {
    final isMobile = _isMobile(context);
    final data = device2AnalyticsData;

    List<Map<String, dynamic>> zones = [];
    if (data != null) {
      final tempData = data.temperatureAnalytics;
      for (int i = 1; i <= 8; i++) {
        final zoneValues = tempData.getZone(i);
        final currentTemp = zoneValues.isNotEmpty ? zoneValues.last : 0.0;
        final zoneStat = data.zoneSummary.zones.length >= i
            ? data.zoneSummary.zones[i - 1]
            : null;
        zones.add({
          'zone': i,
          'name': 'Zone $i',
          'current': currentTemp,
          'avg': zoneStat?.avg ?? 0.0,
          'min': zoneStat?.min ?? 0.0,
          'max': zoneStat?.max ?? 0.0,
          'minTime': zoneStat?.minTime,
          'maxTime': zoneStat?.maxTime,
        });
      }
    } else {
      for (int i = 1; i <= 8; i++) {
        zones.add({
          'zone': i,
          'name': 'Zone $i',
          'current': 0.0,
          'avg': 0.0,
          'min': 0.0,
          'max': 0.0,
          'minTime': null,
          'maxTime': null,
        });
      }
    }

    if (isPhoneLayout(context)) {
      return GPanel(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            for (var index = 0; index < zones.length; index++) ...[
              if (index > 0) Divider(height: 1, color: GasPalette.border),
              _buildZoneCard(zones[index]),
            ],
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 12),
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
            'Current Zone Temperatures',
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 16),
          _readingGridBuilder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: MediaQuery.sizeOf(context).width < 1024
                  ? 144
                  : null,
              childAspectRatio: isMobile ? 1.4 : 1.8,
            ),
            itemCount: 8,
            itemBuilder: (context, index) => _buildZoneCard(zones[index]),
          ),
        ],
      ),
    );
  }

  String _formatZoneTimestamp(String? isoTimestamp) {
    if (isoTimestamp == null) return '--:--';
    try {
      final dt = DateTime.parse(isoTimestamp);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '--:--';
    }
  }

  Widget _buildZoneCard(Map<String, dynamic> zone) {
    final temp = zone['current'] as double;
    final minTemp = zone['min'] as double;
    final maxTemp = zone['max'] as double;
    final minTime = zone['minTime'] as String?;
    final maxTime = zone['maxTime'] as String?;
    final isNormal = temp < 5 && temp > -25;
    final color = isNormal ? Constants.ctaColorLight : Tone.auto(Colors.red);

    if (isPhoneLayout(context)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    zone['name'],
                    style: gasBody(context).copyWith(color: GasPalette.ink),
                  ),
                ),
                Icon(
                  isNormal
                      ? Icons.check_circle_outline
                      : Icons.warning_amber_rounded,
                  color: isNormal ? GasPalette.good : GasPalette.critInk,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  '${temp.toStringAsFixed(1)}°C',
                  style: gasData(
                    context,
                    size: 18,
                    color: isNormal ? GasPalette.ink : GasPalette.critInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                Text(
                  'Min ${minTemp.toStringAsFixed(1)}°  ${_formatZoneTimestamp(minTime)}',
                  style: gasSmall(context),
                ),
                Text(
                  'Max ${maxTemp.toStringAsFixed(1)}°  ${_formatZoneTimestamp(maxTime)}',
                  style: gasSmall(context),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isNormal ? Tone.bg(const Color(0xFFF1F5F9)) : Tone.bg(Colors.red),
          width: isNormal ? 1 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                zone['name'],
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Icon(
                isNormal ? Icons.check_circle : Icons.warning,
                color: color,
                size: 12,
              ),
            ],
          ),
          SizedBox(height: 2),
          Text(
            '${temp.toStringAsFixed(1)}°C',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          // Min/Max row with timestamps
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Column(
                children: [
                  Text(
                    "Min",
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      color: Tone.fg(Colors.grey[500]),
                    ),
                  ),
                  Text(
                    "${minTemp.toStringAsFixed(1)}°",
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.blue),
                    ),
                  ),
                  Text(
                    _formatZoneTimestamp(minTime),
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      color: Tone.fg(Colors.grey[400]),
                    ),
                  ),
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
                  Text(
                    "Max",
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      color: Tone.fg(Colors.grey[500]),
                    ),
                  ),
                  Text(
                    "${maxTemp.toStringAsFixed(1)}°",
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.red),
                    ),
                  ),
                  Text(
                    _formatZoneTimestamp(maxTime),
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      color: Tone.fg(Colors.grey[400]),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDevice2AllZonesChart() {
    final data = device2AnalyticsData;
    if (data == null || data.temperatureAnalytics.labels.isEmpty) {
      return Container(
        height: 300,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final tempData = data.temperatureAnalytics;
    final labels = tempData.labels;

    // Zone colors
    final zoneColors = [
      Tone.auto(Colors.blue),
      Tone.auto(Colors.green),
      Tone.auto(Colors.orange),
      Tone.auto(Colors.purple),
      Tone.auto(Colors.red),
      Tone.auto(Colors.teal),
      Tone.auto(Colors.pink),
      Tone.auto(Colors.indigo),
    ];

    List<LineChartBarData> lineBars = [];
    for (int i = 1; i <= 8; i++) {
      final zoneValues = tempData.getZone(i);
      if (zoneValues.isNotEmpty) {
        lineBars.add(LineChartBarData(
          spots: List.generate(zoneValues.length,
              (index) => FlSpot(index.toDouble(), zoneValues[index])),
          isCurved: true,
          color: zoneColors[i - 1],
          barWidth: 2,
          dotData: FlDotData(show: false),
          belowBarData: BarAreaData(show: false),
        ));
      }
    }

    return Container(
      height: 300,
      padding: EdgeInsets.only(right: 16, top: 16),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 5,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labels.length > 12
                    ? (labels.length / 6).ceil().toDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    final label = labels[index];
                    final time = label.split(' ').length > 1
                        ? label.split(' ')[1].substring(0, 5)
                        : label;
                    return Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(time,
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: lineBars,
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((spot) => LineTooltipItem(
                      'Zone ${spot.barIndex + 1}: ${spot.y.toStringAsFixed(1)}°C',
                      TextStyle(
                          color: zoneColors[spot.barIndex], fontSize: 12)))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevice2MinMaxChart() {
    final data = device2AnalyticsData;
    if (data == null || data.temperatureAnalytics.labels.isEmpty) {
      return Container(
        height: 250,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final tempData = data.temperatureAnalytics;
    final labels = tempData.labels;
    final minTemp = tempData.minTemperature;
    final maxTemp = tempData.maxTemperature;

    return Container(
      height: 250,
      padding: EdgeInsets.only(right: 16, top: 16),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 5,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labels.length > 12
                    ? (labels.length / 6).ceil().toDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    final label = labels[index];
                    final time = label.split(' ').length > 1
                        ? label.split(' ')[1].substring(0, 5)
                        : label;
                    return Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(time,
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                  maxTemp.length, (i) => FlSpot(i.toDouble(), maxTemp[i])),
              isCurved: true,
              color: Tone.auto(Colors.red),
              barWidth: 2,
              dotData: FlDotData(show: false),
              belowBarData:
                  BarAreaData(show: true, color: Tone.auto(Colors.red).withOpacity(0.1)),
            ),
            LineChartBarData(
              spots: List.generate(
                  minTemp.length, (i) => FlSpot(i.toDouble(), minTemp[i])),
              isCurved: true,
              color: Tone.auto(Colors.blue),
              barWidth: 2,
              dotData: FlDotData(show: false),
              belowBarData:
                  BarAreaData(show: true, color: Tone.auto(Colors.blue).withOpacity(0.1)),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((spot) => LineTooltipItem(
                        spot.barIndex == 0
                            ? 'Max: ${spot.y.toStringAsFixed(1)}°C'
                            : 'Min: ${spot.y.toStringAsFixed(1)}°C',
                        TextStyle(
                            color:
                                spot.barIndex == 0 ? Tone.fg(Colors.red) : Tone.fg(Colors.blue),
                            fontSize: 12),
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevice2ZoneComparisonChart() {
    final data = device2AnalyticsData;
    if (data == null || data.zoneSummary.zones.isEmpty) {
      return Container(
        height: 250,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final zones = data.zoneSummary.zones;
    final barColor = Constants.ctaColorLight;

    return Container(
      height: 250,
      padding: EdgeInsets.only(right: 16, top: 16, left: 8),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: zones.map((z) => z.max ?? 0.0).reduce((a, b) => a > b ? a : b) +
              5,
          minY: zones.map((z) => z.min ?? 0.0).reduce((a, b) => a < b ? a : b) -
              5,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final zone = zones[groupIndex];
                return BarTooltipItem(
                  'Zone ${zone.zone}\nAvg: ${zone.avg?.toStringAsFixed(1)}°C\nMin: ${zone.min?.toStringAsFixed(1)}°C\nMax: ${zone.max?.toStringAsFixed(1)}°C',
                  GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 11),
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
                      child: Text('Z${zones[index].zone}',
                          style: GoogleFonts.inter(
                              fontSize: 11, fontWeight: FontWeight.w500)),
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
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 5,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(zones.length, (index) {
            final zone = zones[index];
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: zone.avg ?? 0.0,
                  color: barColor,
                  width: 20,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildDevice2ZoneSummary() {
    final data = device2AnalyticsData;
    final isMobile = _isMobile(context);

    if (data == null || data.zoneSummary.zones.isEmpty) {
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
        child: Center(
          child: Text(
            'No zone statistics available',
            style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])),
          ),
        ),
      );
    }

    final zones = data.zoneSummary.zones;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 12),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Zone Statistics',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${data.zoneSummary.totalReadings} readings',
                style: GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.grey[600])),
              ),
            ],
          ),
          SizedBox(height: 16),
          // Table header
          Container(
            padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.grey[100]),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Zone',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Min',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Max',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Avg',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Status',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 8),
          ...zones.map((zone) {
            final isNormal = (zone.avg ?? 0) < 5 && (zone.avg ?? 0) > -25;
            return Container(
              padding: EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Tone.bg(Colors.grey.shade200))),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      'Zone ${zone.zone}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${zone.min?.toStringAsFixed(1) ?? '--'}°C',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Tone.fg(Colors.blue),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${zone.max?.toStringAsFixed(1) ?? '--'}°C',
                      style: GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.red)),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${zone.avg?.toStringAsFixed(1) ?? '--'}°C',
                      style: GoogleFonts.inter(fontSize: 12),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isNormal
                            ? Tone.bg(Colors.green).withOpacity(0.1)
                            : Tone.bg(Colors.red).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isNormal ? 'OK' : 'Alert',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: isNormal ? Tone.fg(Colors.green) : Tone.fg(Colors.red),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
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

  // Device 3 Dashboard (Ice machine monitoring)

  Widget _buildDevice3Dashboard() {
    final isMobile = _isMobile(context);
    final padding = isMobile ? 12.0 : 16.0;
    final spacing = isMobile ? 8.0 : 12.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with health score
          _buildDevice3Header(),
          SizedBox(height: spacing),

          // Ice Machine Metrics Grid
          _buildDevice3MetricsGrid(),
          SizedBox(height: spacing),

          // All Temperatures Chart
          _buildChart('Temperature Trends', _buildDevice3TemperatureChart()),
          SizedBox(height: spacing),

          // High Side vs Low Side Comparison
          _buildChart('Refrigerant Pressure Temps (HS vs LS)',
              _buildDevice3PressureTempsChart()),
          SizedBox(height: spacing),

          // Water Level Chart
          _buildChart('Water Level Trends', _buildDevice3WaterLevelChart()),
          SizedBox(height: spacing),

          // Amps Trend Chart
          _buildChart('Compressor Amps', _buildDevice3AmpsChart()),
          SizedBox(height: spacing),

          // Power Consumption Chart (derived from amps)
          _buildChart('Power Consumption (kW)', _buildDevice3PowerChart()),
          SizedBox(height: spacing),

          // Harvest Activity Chart
          _buildChart('Harvest Cycles', _buildDevice3HarvestChart()),
          SizedBox(height: spacing),

          // Real-Time Insights (Health, Efficiency, Cost)
          _buildDevice3InsightsSection(),
          SizedBox(height: spacing),

          // Summary Statistics
          _buildDevice3SummaryStats(),
        ],
      ),
    );
  }

  Widget _buildDevice3Header() {
    final data = device3AnalyticsData;
    final healthScore =
        data?.realTimeInsights.deviceHealthScore.overallScore ?? 0.0;
    final healthGrade =
        data?.realTimeInsights.deviceHealthScore.healthGrade ?? 'N/A';
    final totalReadings = data?.iceMachineSummary.totalReadings ?? 0;
    final totalHarvests = data?.iceMachineSummary.totalHarvests ?? 0;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 12),
        boxShadow: [
          BoxShadow(
              color: Tone.bg(Colors.grey.shade200), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ice Machine Monitor',
                    style: GoogleFonts.inter(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('$totalReadings readings | $totalHarvests harvest cycles',
                    style: GoogleFonts.inter(
                        fontSize: 14, color: Tone.fg(Colors.grey[600]))),
                const SizedBox(height: 8),
                Text('Estimated ice: ${iceKg(data?.iceMachineSummary.estimatedIceKg)} · current kg per harvest setting', style: gasBody(context)),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: _getHealthColor(healthScore).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: _getHealthColor(healthScore).withOpacity(0.3)),
            ),
            child: Column(
              children: [
                Text('Health',
                    style: GoogleFonts.inter(
                        fontSize: 11, color: Tone.fg(Colors.grey[600]))),
                Text('${healthScore.toStringAsFixed(0)}%',
                    style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _getHealthColor(healthScore))),
                Text(healthGrade,
                    style: GoogleFonts.inter(
                        fontSize: 10, color: _getHealthColor(healthScore))),
              ],
            ),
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
  }) {
    return Container(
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
    );
  }

  Widget _readingGridBuilder({
    required SliverGridDelegateWithFixedCrossAxisCount gridDelegate,
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    bool shrinkWrap = false,
    ScrollPhysics? physics,
  }) {
    if (isPhoneLayout(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < itemCount; i++) ...[
            if (i > 0) SizedBox(height: gridDelegate.mainAxisSpacing),
            itemBuilder(context, i),
          ],
        ],
      );
    }
    return GridView.builder(
      gridDelegate: gridDelegate,
      itemCount: itemCount,
      itemBuilder: itemBuilder,
      shrinkWrap: shrinkWrap,
      physics: physics,
    );
  }

  Widget _buildDevice3MetricsGrid() {
    final isMobile = _isMobile(context);
    final data = device3AnalyticsData;
    final summary = data?.iceMachineSummary;
    final tempData = data?.temperatureAnalytics;
    final waterData = data?.waterAnalytics;

    // Get current values (last in series)
    final iceTemp =
        tempData?.iceTemp.isNotEmpty == true ? tempData!.iceTemp.last : 0.0;
    final hsTemp =
        tempData?.hsTemp.isNotEmpty == true ? tempData!.hsTemp.last : 0.0;
    final lsTemp =
        tempData?.lsTemp.isNotEmpty == true ? tempData!.lsTemp.last : 0.0;
    final airTemp =
        tempData?.airTemp.isNotEmpty == true ? tempData!.airTemp.last : 0.0;
    final waterLevel = waterData?.waterLevel.isNotEmpty == true
        ? waterData!.waterLevel.last
        : 0.0;
    final ampsData = data?.ampsAnalytics;
    final currentAmps =
        ampsData?.amps.isNotEmpty == true ? ampsData!.amps.last : 0.0;
    final totalHarvests = summary?.totalHarvests ?? 0;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 12),
        boxShadow: [
          BoxShadow(
              color: Tone.bg(Colors.grey.shade200), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Current Readings',
              style:
                  GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
          SizedBox(height: 16),
          _readingGrid(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 3),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: isPhoneLayout(context) ? 140 : null,
            childAspectRatio: 1.4,
            children: [
              _buildDevice3MetricCard(
                  'Ice Temp',
                  '${iceTemp.toStringAsFixed(1)}°C',
                  Icons.ac_unit,
                  Tone.auto(Colors.blue),
                  summary?.iceTemp),
              _buildDevice3MetricCard(
                  'High Side',
                  '${hsTemp.toStringAsFixed(1)}°C',
                  Icons.arrow_upward,
                  Tone.auto(Colors.orange),
                  summary?.highSideTemp),
              _buildDevice3MetricCard(
                  'Low Side',
                  '${lsTemp.toStringAsFixed(1)}°C',
                  Icons.arrow_downward,
                  Tone.auto(Colors.cyan),
                  summary?.lowSideTemp),
              _buildDevice3MetricCard(
                  'Air Temp',
                  '${airTemp.toStringAsFixed(1)}°C',
                  Icons.air,
                  Tone.auto(Colors.green),
                  summary?.airTemp),
              _buildDevice3MetricCard(
                  'Water Level',
                  '${waterLevel.toStringAsFixed(1)}%',
                  Icons.water_drop,
                  Tone.auto(Colors.indigo),
                  summary?.waterLevel),
              _buildDevice3MetricCard(
                  'Amps',
                  '${currentAmps.toStringAsFixed(1)}A',
                  Icons.bolt,
                  Tone.auto(Colors.amber),
                  summary?.amps),
              _buildDevice3MetricCard('Harvests', '$totalHarvests',
                  Icons.cyclone, Tone.auto(Colors.purple), null),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDevice3MetricCard(String title, String value, IconData icon,
      Color color, TempStats? stats) {
    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: title, value: value, icon: icon, color: color,
        details: [if (stats != null) 'Avg: ${stats.avg?.toStringAsFixed(1) ?? '--'}']);
    }
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              if (stats != null)
                Text('Avg: ${stats.avg?.toStringAsFixed(1) ?? '--'}',
                    style: GoogleFonts.inter(
                        fontSize: 9, color: Tone.fg(Colors.grey[600]))),
            ],
          ),
          SizedBox(height: 4),
          Text(value,
              style: GoogleFonts.inter(
                  fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          Text(title,
              style: GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey[600]))),
        ],
      ),
    );
  }

  Widget _buildDevice3TemperatureChart() {
    final data = device3AnalyticsData;
    if (data == null || data.temperatureAnalytics.labels.isEmpty) {
      return Container(
        height: 300,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final tempData = data.temperatureAnalytics;
    final labels = tempData.labels;

    return Container(
      height: 300,
      padding: EdgeInsets.only(right: 16, top: 16),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 10,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labels.length > 12
                    ? (labels.length / 6).ceil().toDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    final label = labels[index];
                    final time = label.split(' ').length > 1
                        ? label.split(' ')[1].substring(0, 5)
                        : label;
                    return Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(time,
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(tempData.hsTemp.length,
                  (i) => FlSpot(i.toDouble(), tempData.hsTemp[i])),
              isCurved: true,
              color: Tone.auto(Colors.orange),
              barWidth: 2,
              dotData: FlDotData(show: false),
            ),
            LineChartBarData(
              spots: List.generate(tempData.lsTemp.length,
                  (i) => FlSpot(i.toDouble(), tempData.lsTemp[i])),
              isCurved: true,
              color: Tone.auto(Colors.cyan),
              barWidth: 2,
              dotData: FlDotData(show: false),
            ),
            LineChartBarData(
              spots: List.generate(tempData.iceTemp.length,
                  (i) => FlSpot(i.toDouble(), tempData.iceTemp[i])),
              isCurved: true,
              color: Tone.auto(Colors.blue),
              barWidth: 2,
              dotData: FlDotData(show: false),
            ),
            LineChartBarData(
              spots: List.generate(tempData.airTemp.length,
                  (i) => FlSpot(i.toDouble(), tempData.airTemp[i])),
              isCurved: true,
              color: Tone.auto(Colors.green),
              barWidth: 2,
              dotData: FlDotData(show: false),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) {
                final labels = ['High Side', 'Low Side', 'Ice', 'Air'];
                final colors = [
                  Tone.auto(Colors.orange),
                  Tone.auto(Colors.cyan),
                  Tone.auto(Colors.blue),
                  Tone.auto(Colors.green)
                ];
                return spots
                    .map((spot) => LineTooltipItem(
                        '${labels[spot.barIndex]}: ${spot.y.toStringAsFixed(1)}°C',
                        TextStyle(color: colors[spot.barIndex], fontSize: 11)))
                    .toList();
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevice3PressureTempsChart() {
    final data = device3AnalyticsData;
    if (data == null || data.temperatureAnalytics.labels.isEmpty) {
      return Container(
        height: 250,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final tempData = data.temperatureAnalytics;
    final labels = tempData.labels;

    return Container(
      height: 250,
      padding: EdgeInsets.only(right: 16, top: 16),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 10,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labels.length > 12
                    ? (labels.length / 6).ceil().toDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    final label = labels[index];
                    final time = label.split(' ').length > 1
                        ? label.split(' ')[1].substring(0, 5)
                        : label;
                    return Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(time,
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(tempData.hsTemp.length,
                  (i) => FlSpot(i.toDouble(), tempData.hsTemp[i])),
              isCurved: true,
              color: Tone.auto(Colors.orange),
              barWidth: 3,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                  show: true, color: Tone.auto(Colors.orange).withOpacity(0.1)),
            ),
            LineChartBarData(
              spots: List.generate(tempData.lsTemp.length,
                  (i) => FlSpot(i.toDouble(), tempData.lsTemp[i])),
              isCurved: true,
              color: Tone.auto(Colors.cyan),
              barWidth: 3,
              dotData: FlDotData(show: false),
              belowBarData:
                  BarAreaData(show: true, color: Tone.auto(Colors.cyan).withOpacity(0.1)),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((spot) => LineTooltipItem(
                        spot.barIndex == 0
                            ? 'High Side: ${spot.y.toStringAsFixed(1)}°C'
                            : 'Low Side: ${spot.y.toStringAsFixed(1)}°C',
                        TextStyle(
                            color: spot.barIndex == 0
                                ? Tone.fg(Colors.orange)
                                : Tone.fg(Colors.cyan),
                            fontSize: 12),
                      ))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevice3WaterLevelChart() {
    final data = device3AnalyticsData;
    if (data == null || data.waterAnalytics.labels.isEmpty) {
      return Container(
        height: 200,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final waterData = data.waterAnalytics;
    final labels = waterData.labels;
    final levels = waterData.waterLevel;

    return Container(
      height: 200,
      padding: EdgeInsets.only(right: 16, top: 16),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 20,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labels.length > 12
                    ? (labels.length / 6).ceil().toDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    final label = labels[index];
                    final time = label.split(' ').length > 1
                        ? label.split(' ')[1].substring(0, 5)
                        : label;
                    return Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(time,
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                getTitlesWidget: (value, meta) => Text('${value.toInt()}%',
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          minY: 0,
          maxY: 100,
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                  levels.length, (i) => FlSpot(i.toDouble(), levels[i])),
              isCurved: true,
              color: Tone.auto(Colors.indigo),
              barWidth: 3,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    Tone.auto(Colors.indigo).withOpacity(0.3),
                    Tone.auto(Colors.indigo).withOpacity(0.05)
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((spot) => LineTooltipItem(
                      'Water Level: ${spot.y.toStringAsFixed(1)}%',
                      TextStyle(color: Tone.fg(Colors.indigo), fontSize: 12)))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevice3AmpsChart() {
    final data = device3AnalyticsData;
    if (data == null || data.ampsAnalytics.labels.isEmpty) {
      return Container(
        height: 200,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final ampsData = data.ampsAnalytics;
    final labels = ampsData.labels;
    final amps = ampsData.amps;

    final maxAmps = amps.isEmpty
        ? 10.0
        : (amps.reduce((a, b) => a > b ? a : b) * 1.2).clamp(1.0, 100.0);

    return Container(
      height: 200,
      padding: EdgeInsets.only(right: 16, top: 16),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labels.length > 12
                    ? (labels.length / 6).ceil().toDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    final label = labels[index];
                    final time = label.split(' ').length > 1
                        ? label.split(' ')[1].substring(0, 5)
                        : label;
                    return Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(time,
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                getTitlesWidget: (value, meta) => Text(
                    '${value.toStringAsFixed(1)}A',
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          minY: 0,
          maxY: maxAmps,
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                  amps.length, (i) => FlSpot(i.toDouble(), amps[i])),
              isCurved: true,
              color: Tone.auto(Colors.amber),
              barWidth: 3,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    Tone.auto(Colors.amber).withOpacity(0.3),
                    Tone.auto(Colors.amber).withOpacity(0.05)
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((spot) => LineTooltipItem(
                      'Amps: ${spot.y.toStringAsFixed(1)}A',
                      TextStyle(color: Tone.fg(Colors.amber.shade800), fontSize: 12)))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevice3HarvestChart() {
    final data = device3AnalyticsData;
    if (data == null || data.harvestAnalytics.labels.isEmpty) {
      return Container(
        height: 200,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final harvestData = data.harvestAnalytics;
    final labels = harvestData.labels;
    final counts = harvestData.harvestCount;

    return Container(
      height: 200,
      padding: EdgeInsets.only(right: 16, top: 16, left: 8),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: (counts.isNotEmpty
                  ? counts.reduce((a, b) => a > b ? a : b).toDouble()
                  : 10) +
              2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final label =
                    groupIndex < labels.length ? labels[groupIndex] : '';
                return BarTooltipItem(
                  '$label\n${rod.toY.toInt()} harvests',
                  GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 11),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labels.length > 12
                    ? (labels.length / 6).ceil().toDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    final label = labels[index];
                    final time = label.split(' ').length > 1
                        ? label.split(' ')[1].substring(0, 5)
                        : label;
                    return Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(time,
                          style: GoogleFonts.inter(
                              fontSize: 9, color: Tone.fg(Colors.grey[600]))),
                    );
                  }
                  return Text('');
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) => Text('${value.toInt()}',
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 2,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(counts.length, (index) {
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: counts[index].toDouble(),
                  color: Tone.auto(Colors.purple),
                  width: labels.length > 24 ? 6 : 12,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildDevice3PowerChart() {
    final data = device3AnalyticsData;
    if (data == null || data.ampsAnalytics.labels.isEmpty) {
      return Container(
        height: 200,
        child: Center(
            child: Text('No data available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final ampsData = data.ampsAnalytics;
    final labels = ampsData.labels;
    // Derive kW from amps: P = amps * 220 / 1000
    final powerKw = ampsData.amps.map((a) => (a * 220) / 1000).toList();

    final maxPower = powerKw.isEmpty
        ? 5.0
        : (powerKw.reduce((a, b) => a > b ? a : b) * 1.2).clamp(0.5, 50.0);

    return Container(
      height: 200,
      padding: EdgeInsets.only(right: 16, top: 16),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labels.length > 12
                    ? (labels.length / 6).ceil().toDouble()
                    : 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    final label = labels[index];
                    final time = label.split(' ').length > 1
                        ? label.split(' ')[1].substring(0, 5)
                        : label;
                    return Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(time,
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                    );
                  }
                  return Text('');
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 45,
                getTitlesWidget: (value, meta) => Text(
                    '${value.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(
                        fontSize: 10, color: Tone.fg(Colors.grey[600]))),
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          minY: 0,
          maxY: maxPower,
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                  powerKw.length, (i) => FlSpot(i.toDouble(), powerKw[i])),
              isCurved: true,
              color: Tone.auto(Colors.green),
              barWidth: 3,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    Tone.auto(Colors.green).withOpacity(0.3),
                    Tone.auto(Colors.green).withOpacity(0.05)
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((spot) => LineTooltipItem(
                      '${spot.y.toStringAsFixed(3)} kW',
                      TextStyle(color: Tone.fg(Colors.green.shade800), fontSize: 12)))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDevice3InsightsSection() {
    final data = device3AnalyticsData;
    if (data == null) {
      return Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Tone.bg(Colors.white),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Tone.bg(Colors.grey.shade200),
                blurRadius: 8,
                offset: Offset(0, 2))
          ],
        ),
        child: Center(
            child: Text('No insights available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final isMobile = _isMobile(context);
    final insights = data.realTimeInsights;
    final energy = insights.energyCostEstimate;
    final efficiency = insights.efficiencyRating;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 12),
        boxShadow: [
          BoxShadow(
              color: Tone.bg(Colors.grey.shade200), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Real-Time Insights',
              style:
                  GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600)),
          SizedBox(height: 16),

          // Row 1: Health Score, Efficiency, Maintenance, Annual Cost
          SizedBox(
            width: double.infinity,
            child: isMobile
                ? Column(
                    children: [
                      _buildInsightMetricCard(
                        'Health Score',
                        '${insights.deviceHealthScore.overallScore.toStringAsFixed(0)}/100',
                        insights.deviceHealthScore.healthGrade,
                        Icons.favorite_rounded,
                        _isHealthCritical(
                            insights.deviceHealthScore.healthGrade),
                      ),
                      const SizedBox(height: 12),
                      _buildInsightMetricCard(
                        'Efficiency',
                        '${insights.efficiencyRating.efficiencyScore.toStringAsFixed(0)}/100',
                        insights.efficiencyRating.efficiencyGrade,
                        Icons.eco_rounded,
                        _isEfficiencyCritical(
                            insights.efficiencyRating.efficiencyGrade),
                      ),
                      const SizedBox(height: 12),
                      _buildInsightMetricCard(
                        'Maintenance',
                        '${insights.maintenanceUrgency.totalAlerts} alerts',
                        insights.maintenanceUrgency.urgencyLevel,
                        Icons.build_rounded,
                        _isMaintenanceCritical(
                            insights.maintenanceUrgency.urgencyLevel),
                      ),
                      const SizedBox(height: 12),
                      _buildInsightMetricCard(
                        'Annual Cost',
                        'R${energy.annualCostUsd.toStringAsFixed(0)}',
                        'Estimated',
                        Icons.attach_money_rounded,
                        false,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      _buildInsightMetricCard(
                        'Health Score',
                        '${insights.deviceHealthScore.overallScore.toStringAsFixed(0)}/100',
                        insights.deviceHealthScore.healthGrade,
                        Icons.favorite_rounded,
                        _isHealthCritical(
                            insights.deviceHealthScore.healthGrade),
                      ),
                      const SizedBox(width: 12),
                      _buildInsightMetricCard(
                        'Efficiency',
                        '${insights.efficiencyRating.efficiencyScore.toStringAsFixed(0)}/100',
                        insights.efficiencyRating.efficiencyGrade,
                        Icons.eco_rounded,
                        _isEfficiencyCritical(
                            insights.efficiencyRating.efficiencyGrade),
                      ),
                      const SizedBox(width: 12),
                      _buildInsightMetricCard(
                        'Maintenance',
                        '${insights.maintenanceUrgency.totalAlerts} alerts',
                        insights.maintenanceUrgency.urgencyLevel,
                        Icons.build_rounded,
                        _isMaintenanceCritical(
                            insights.maintenanceUrgency.urgencyLevel),
                      ),
                      const SizedBox(width: 12),
                      _buildInsightMetricCard(
                        'Annual Cost',
                        'R${energy.annualCostUsd.toStringAsFixed(0)}',
                        'Estimated',
                        Icons.attach_money_rounded,
                        false,
                      ),
                    ],
                  ),
          ),

          const SizedBox(height: 16),

          // Row 2: Per-harvest metrics
          SizedBox(
            width: double.infinity,
            child: isMobile
                ? Column(
                    children: [
                      _buildInsightMetricCard(
                        'kWh / Harvest',
                        efficiency.kwhPerHarvest > 0
                            ? efficiency.kwhPerHarvest.toStringAsFixed(3)
                            : '--',
                        'Electrical consumption',
                        Icons.electrical_services_rounded,
                        false,
                      ),
                      const SizedBox(height: 12),
                      _buildInsightMetricCard(
                        'Cost / Harvest',
                        efficiency.costPerHarvest > 0
                            ? 'R${efficiency.costPerHarvest.toStringAsFixed(2)}'
                            : '--',
                        'Per harvest cost',
                        Icons.receipt_long_rounded,
                        false,
                      ),
                      const SizedBox(height: 12),
                      _buildInsightMetricCard(
                        'Avg Power',
                        '${energy.avgPowerKw.toStringAsFixed(3)} kW',
                        'Average draw',
                        Icons.speed_rounded,
                        false,
                      ),
                      const SizedBox(height: 12),
                      _buildInsightMetricCard(
                        'Daily Cost',
                        'R${energy.dailyCostUsd.toStringAsFixed(2)}',
                        'Estimated',
                        Icons.today_rounded,
                        false,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      _buildInsightMetricCard(
                        'kWh / Harvest',
                        efficiency.kwhPerHarvest > 0
                            ? efficiency.kwhPerHarvest.toStringAsFixed(3)
                            : '--',
                        'Electrical consumption',
                        Icons.electrical_services_rounded,
                        false,
                      ),
                      const SizedBox(width: 12),
                      _buildInsightMetricCard(
                        'Cost / Harvest',
                        efficiency.costPerHarvest > 0
                            ? 'R${efficiency.costPerHarvest.toStringAsFixed(2)}'
                            : '--',
                        'Per harvest cost',
                        Icons.receipt_long_rounded,
                        false,
                      ),
                      const SizedBox(width: 12),
                      _buildInsightMetricCard(
                        'Avg Power',
                        '${energy.avgPowerKw.toStringAsFixed(3)} kW',
                        'Average draw',
                        Icons.speed_rounded,
                        false,
                      ),
                      const SizedBox(width: 12),
                      _buildInsightMetricCard(
                        'Daily Cost',
                        'R${energy.dailyCostUsd.toStringAsFixed(2)}',
                        'Estimated',
                        Icons.today_rounded,
                        false,
                      ),
                    ],
                  ),
          ),

          // Recommendation
          if (insights.deviceHealthScore.recommendation.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Tone.bg(const Color(0xFFFAFAFA)),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb_outline, color: Tone.fg(Colors.amber), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      insights.deviceHealthScore.recommendation,
                      style: GoogleFonts.inter(
                          fontSize: 12, color: Tone.fg(const Color(0xFF64748B))),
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

  Widget _buildDevice3SummaryStats() {
    final data = device3AnalyticsData;
    final isMobile = _isMobile(context);

    if (data == null) {
      return Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Tone.bg(Colors.white),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Tone.bg(Colors.grey.shade200),
                blurRadius: 8,
                offset: Offset(0, 2))
          ],
        ),
        child: Center(
            child: Text('No summary available',
                style: GoogleFonts.inter(color: Tone.fg(Colors.grey[600])))),
      );
    }

    final summary = data.iceMachineSummary;
    if (isPhoneLayout(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Statistics Summary', style: gasTitle(context)),
        const SizedBox(height: 4),
        Text('${summary.totalReadings} readings', style: gasBody(context)),
        const SizedBox(height: 12),
        IceOutputCard(harvests: summary.totalReadings == 0 ? null : summary.totalHarvests, factor: summary.iceKgPerHarvest, period: 'in this period'),
        const SizedBox(height: 12),
        _buildDevice3StatRow('High Side Temp', summary.highSideTemp, Tone.auto(Colors.orange)),
        _buildDevice3StatRow('Low Side Temp', summary.lowSideTemp, Tone.auto(Colors.cyan)),
        _buildDevice3StatRow('Ice Temp', summary.iceTemp, Tone.auto(Colors.blue)),
        _buildDevice3StatRow('Air Temp', summary.airTemp, Tone.auto(Colors.green)),
        _buildDevice3StatRow('Water Level', summary.waterLevel, Tone.auto(Colors.indigo), unit: '%'),
        _buildDevice3StatRow('Amps', summary.amps, Tone.auto(Colors.amber), unit: 'A'),
        _phoneReadingCard(title: 'Total Harvest Cycles', value: '${summary.totalHarvests}',
          icon: Icons.cyclone, color: Tone.auto(Colors.purple)),
      ]);
    }

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 12),
        boxShadow: [
          BoxShadow(
              color: Tone.bg(Colors.grey.shade200), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Statistics Summary',
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              Text('${summary.totalReadings} readings',
                  style:
                      GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.grey[600]))),
            ],
          ),
          SizedBox(height: 16),
          // Table header
          Container(
            padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.grey[100]),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Expanded(
                    flex: 3,
                    child: Text('Metric',
                        style: GoogleFonts.inter(
                            fontSize: 12, fontWeight: FontWeight.w600))),
                Expanded(
                    flex: 2,
                    child: Text('Min',
                        style: GoogleFonts.inter(
                            fontSize: 12, fontWeight: FontWeight.w600))),
                Expanded(
                    flex: 2,
                    child: Text('Max',
                        style: GoogleFonts.inter(
                            fontSize: 12, fontWeight: FontWeight.w600))),
                Expanded(
                    flex: 2,
                    child: Text('Avg',
                        style: GoogleFonts.inter(
                            fontSize: 12, fontWeight: FontWeight.w600))),
              ],
            ),
          ),
          SizedBox(height: 8),
          _buildDevice3StatRow(
              'High Side Temp', summary.highSideTemp, Tone.auto(Colors.orange)),
          _buildDevice3StatRow(
              'Low Side Temp', summary.lowSideTemp, Tone.auto(Colors.cyan)),
          _buildDevice3StatRow('Ice Temp', summary.iceTemp, Tone.auto(Colors.blue)),
          _buildDevice3StatRow('Air Temp', summary.airTemp, Tone.auto(Colors.green)),
          _buildDevice3StatRow('Water Level', summary.waterLevel, Tone.auto(Colors.indigo),
              unit: '%'),
          _buildDevice3StatRow('Amps', summary.amps, Tone.auto(Colors.amber), unit: 'A'),
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.white),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Tone.bg(Colors.purple).withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cyclone, color: Tone.fg(Colors.purple), size: 20),
                SizedBox(width: 8),
                Text('Total Harvest Cycles: ',
                    style: GoogleFonts.inter(
                        fontSize: 14, color: Tone.fg(Colors.grey[700]))),
                Text('${summary.totalHarvests}',
                    style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Tone.fg(Colors.purple))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDevice3StatRow(String name, TempStats? stats, Color color,
      {String unit = '°C'}) {
    if (isPhoneLayout(context)) {
      return Padding(padding: const EdgeInsets.only(bottom: 10),
        child: _phoneReadingCard(title: name,
          value: "${stats?.avg?.toStringAsFixed(1) ?? '--'}$unit",
          icon: Icons.analytics_outlined, color: color, details: ['Average',
            "Min: ${stats?.min?.toStringAsFixed(1) ?? '--'}$unit",
            "Max: ${stats?.max?.toStringAsFixed(1) ?? '--'}$unit",
          ]));
    }
    return Container(
      padding: EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Tone.bg(Colors.grey.shade200))),
      ),
      child: Row(
        children: [
          Expanded(
              flex: 3,
              child: Row(
                children: [
                  Container(
                      width: 8,
                      height: 8,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle)),
                  SizedBox(width: 8),
                  Text(name,
                      style: GoogleFonts.inter(
                          fontSize: 12, fontWeight: FontWeight.w500)),
                ],
              )),
          Expanded(
              flex: 2,
              child: Text('${stats?.min?.toStringAsFixed(1) ?? '--'}$unit',
                  style: GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.blue)))),
          Expanded(
              flex: 2,
              child: Text('${stats?.max?.toStringAsFixed(1) ?? '--'}$unit',
                  style: GoogleFonts.inter(fontSize: 12, color: Tone.fg(Colors.red)))),
          Expanded(
              flex: 2,
              child: Text('${stats?.avg?.toStringAsFixed(1) ?? '--'}$unit',
                  style: GoogleFonts.inter(fontSize: 12))),
        ],
      ),
    );
  }

  // ===========================================================================
  // Device 4 Dashboard (Multi-Compressor Amp Monitoring)
  // ===========================================================================
  Widget _buildDevice4Dashboard() {
    final isMobile = _isMobile(context);
    final padding = isMobile ? 12.0 : 16.0;
    final spacing = isMobile ? 8.0 : 12.0;
    final data = device4AnalyticsData!;
    final stats = data.overallStatistics;
    final compressors = stats['compressors'] as Map<String, dynamic>? ?? {};

    String _fmtTime(String? iso) {
      if (iso == null) return '--';
      try {
        final dt = DateTime.parse(iso);
        return '${dt.day}/${dt.month} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {
        return '--';
      }
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(padding),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
              boxShadow: [
                BoxShadow(
                    color: Tone.bg(Colors.black).withOpacity(0.02),
                    blurRadius: 12,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Constants.ctaColorLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child:
                      Icon(Icons.electric_bolt, color: Tone.fg(Colors.white), size: 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Multi-Compressor Amp Monitor',
                          style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Tone.fg(const Color(0xFF0F172A)))),
                      Text(
                          '${stats['total_readings'] ?? 0} readings | ${compressors.length} compressors',
                          style: GoogleFonts.inter(
                              fontSize: 13, color: Tone.fg(Colors.grey[600]))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing),

          // Summary Stats Row
          _readingGrid(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
            childAspectRatio: isMobile ? 2.2 : 2.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _buildSummaryStatCard(
                  'Active Compressors',
                  '${stats['active_compressors'] ?? 0} / 8',
                  Icons.electric_bolt,
                  Constants.ctaColorLight),
              _buildSummaryStatCard(
                  'Avg Load',
                  '${(stats['overall_avg_load'] ?? 0).toStringAsFixed(1)} A',
                  Icons.speed,
                  Tone.auto(Colors.blue)),
              _buildSummaryStatCard(
                  'Max Load',
                  '${(stats['overall_max_load'] ?? 0).toStringAsFixed(1)} A',
                  Icons.arrow_upward,
                  Tone.auto(Colors.orange)),
              _buildSummaryStatCard(
                  'Min Load',
                  '${(stats['overall_min_load'] ?? 0).toStringAsFixed(1)} A',
                  Icons.arrow_downward,
                  Tone.auto(Colors.teal)),
            ],
          ),
          SizedBox(height: spacing),

          // Power Consumption Section
          Text('Power Consumption',
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey[800]))),
          SizedBox(height: 8),
          _readingGrid(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
            childAspectRatio: isMobile ? 2.2 : 2.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _buildSummaryStatCard(
                  'Total Power',
                  '${(stats['total_power_kw'] ?? 0).toStringAsFixed(1)} kW',
                  Icons.power,
                  Tone.auto(Colors.deepOrange)),
              _buildSummaryStatCard(
                  'Daily Energy',
                  '${(stats['daily_energy_estimate_kwh'] ?? 0).toStringAsFixed(1)} kWh',
                  Icons.battery_charging_full,
                  Tone.auto(Colors.amber)),
              _buildSummaryStatCard(
                  'Daily Cost',
                  'R${(stats['daily_cost_estimate'] ?? 0).toStringAsFixed(0)}',
                  Icons.attach_money,
                  Tone.auto(Colors.green)),
              _buildSummaryStatCard(
                  'Power Factor',
                  '${stats['power_factor'] ?? 0.85}',
                  Icons.electric_meter,
                  Tone.auto(Colors.purple)),
            ],
          ),
          SizedBox(height: spacing),

          // Compressor Grid
          Text('Compressor Overview',
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey[800]))),
          SizedBox(height: 8),
          _readingGridBuilder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
              childAspectRatio: isMobile ? 0.72 : 0.82,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: 8,
            itemBuilder: (context, index) {
              final compKey = 'compressor${index + 1}';
              final compData =
                  compressors[compKey] as Map<String, dynamic>? ?? {};
              final avgAmp = (compData['average_amp'] ?? 0.0).toDouble();
              final phases = compData['phases'] as Map<String, dynamic>? ?? {};
              final minTime = compData['min_amp_time'] as String?;
              final maxTime = compData['max_amp_time'] as String?;
              final phaseImbalance =
                  (compData['phase_imbalance_pct'] ?? 0.0).toDouble();
              // Compute min/max from phases
              double minAmp = double.infinity, maxAmp = 0;
              phases.forEach((_, v) {
                final pd = v as Map<String, dynamic>? ?? {};
                final mn = (pd['min'] ?? 0.0).toDouble();
                final mx = (pd['max'] ?? 0.0).toDouble();
                if (mn < minAmp && mn > 0) minAmp = mn;
                if (mx > maxAmp) maxAmp = mx;
              });
              if (minAmp == double.infinity) minAmp = 0;

              if (isPhoneLayout(context)) {
                return _phoneReadingCard(title: 'Comp ${index + 1}',
                  value: '${avgAmp.toStringAsFixed(1)} A', icon: Icons.electric_bolt_outlined,
                  color: avgAmp > 0.5 ? Constants.ctaColorLight : Tone.auto(Colors.grey),
                  details: [
                    ...phases.entries.take(3).map((e) {
                      final phaseData = e.value as Map<String, dynamic>? ?? {};
                      return '${e.key}: ${(phaseData['avg'] ?? 0.0).toStringAsFixed(1)}A';
                    }),
                    if (phases.isNotEmpty) ...[
                      'Min: ${minAmp.toStringAsFixed(1)}A${minTime != null ? ' · ${_fmtTime(minTime)}' : ''}',
                      'Max: ${maxAmp.toStringAsFixed(1)}A${maxTime != null ? ' · ${_fmtTime(maxTime)}' : ''}',
                    ],
                    if (phaseImbalance > 10) '${phaseImbalance.toStringAsFixed(1)}% imbalance',
                  ]);
              }
              return Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.white),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: avgAmp > 0.5
                          ? Constants.ctaColorLight.withOpacity(0.3)
                          : Tone.bg(Colors.grey).withOpacity(0.2)),
                  boxShadow: [
                    BoxShadow(
                        color: Tone.bg(Colors.black).withOpacity(0.04),
                        blurRadius: 4,
                        offset: Offset(0, 2))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.electric_bolt,
                            size: 16,
                            color: avgAmp > 0.5
                                ? Constants.ctaColorLight
                                : Tone.fg(Colors.grey)),
                        SizedBox(width: 4),
                        Text('Comp ${index + 1}',
                            style: GoogleFonts.inter(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text('${avgAmp.toStringAsFixed(1)} A',
                        style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color:
                                avgAmp > 0.5 ? Tone.fg(Colors.black87) : Tone.fg(Colors.grey))),
                    SizedBox(height: 4),
                    ...phases.entries.take(3).map((e) {
                      final phaseData = e.value as Map<String, dynamic>? ?? {};
                      return Text(
                          '${e.key}: ${(phaseData['avg'] ?? 0.0).toStringAsFixed(1)}A',
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Tone.fg(Colors.grey[600])));
                    }),
                    if (phases.isNotEmpty) ...[
                      Divider(height: 8, thickness: 0.5),
                      Row(
                        children: [
                          Icon(Icons.arrow_downward,
                              size: 10, color: Tone.fg(Colors.blue)),
                          SizedBox(width: 2),
                          Expanded(
                              child: Text('${minAmp.toStringAsFixed(1)}A',
                                  style: GoogleFonts.inter(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      color: Tone.fg(Colors.blue)))),
                          Icon(Icons.arrow_upward, size: 10, color: Tone.fg(Colors.red)),
                          SizedBox(width: 2),
                          Text('${maxAmp.toStringAsFixed(1)}A',
                              style: GoogleFonts.inter(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: Tone.fg(Colors.red))),
                        ],
                      ),
                      SizedBox(height: 2),
                      if (minTime != null)
                        Text('Min: ${_fmtTime(minTime)}',
                            style: GoogleFonts.inter(
                                fontSize: 8, color: Tone.fg(Colors.grey[500]))),
                      if (maxTime != null)
                        Text('Max: ${_fmtTime(maxTime)}',
                            style: GoogleFonts.inter(
                                fontSize: 8, color: Tone.fg(Colors.grey[500]))),
                    ],
                    if (phaseImbalance > 10) ...[
                      SizedBox(height: 4),
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Tone.bg(Colors.orange).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.warning_amber,
                                size: 10, color: Tone.fg(Colors.orange)),
                            SizedBox(width: 3),
                            Text(
                                '${phaseImbalance.toStringAsFixed(1)}% imbalance',
                                style: GoogleFonts.inter(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w600,
                                    color: Tone.fg(Colors.orange))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          SizedBox(height: spacing),

          // Compressor Load Comparison Bar Chart
          _buildChart('Compressor Load Comparison (Avg Amps)',
              _buildDevice4CompressorBarChart(), naturalHeight: true),
          SizedBox(height: spacing),

          // Phase Balance Analysis Bar Chart
          _buildChart(
              'Phase Balance Analysis', _buildDevice4PhaseBalanceChart()),
          SizedBox(height: spacing),

          // Daily Compressor Trends Line Chart
          if (data.dailyData.isNotEmpty)
            _buildChart('Daily Compressor Trends', _buildDevice4DailyChart()),
          if (data.dailyData.isNotEmpty) SizedBox(height: spacing),

          // Phase Current Detail Line Chart
          if (data.dailyData.isNotEmpty)
            _buildChart(
                'Daily Phase Current Detail', _buildDevice4PhaseDetailChart()),
        ],
      ),
    );
  }

  Widget _buildDevice4CompressorBarChart() {
    final stats = device4AnalyticsData!.overallStatistics;
    final compressors = stats['compressors'] as Map<String, dynamic>? ?? {};
    if (compressors.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No data')));

    final colors = [
      Tone.auto(Colors.blue),
      Tone.auto(Colors.red),
      Tone.auto(Colors.green),
      Tone.auto(Colors.orange),
      Tone.auto(Colors.purple),
      Tone.auto(Colors.cyan),
      Tone.auto(Colors.pink),
      Tone.auto(Colors.teal)
    ];

    // Compute min/max for y-axis
    double minVal = double.infinity, maxVal = 0;
    for (int c = 1; c <= 8; c++) {
      final d = compressors['compressor$c'] as Map<String, dynamic>? ?? {};
      final phases = d['phases'] as Map<String, dynamic>? ?? {};
      for (final p in phases.values) {
        final pm = p as Map<String, dynamic>? ?? {};
        final mn = (pm['min'] ?? 0.0).toDouble();
        final mx = (pm['max'] ?? 0.0).toDouble();
        if (mn < minVal && mn > 0) minVal = mn;
        if (mx > maxVal) maxVal = mx;
      }
    }
    if (minVal == double.infinity) minVal = 0;

    return Column(
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: List.generate(
              8, (i) => _buildLegendItem(colors[i], 'Comp ${i + 1}')),
        ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxVal + 2,
              minY: (minVal - 2).clamp(0, double.infinity),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final compData = compressors['compressor${groupIndex + 1}']
                            as Map<String, dynamic>? ??
                        {};
                    final phases =
                        compData['phases'] as Map<String, dynamic>? ?? {};
                    final avg = (compData['average_amp'] ?? 0.0).toDouble();
                    String tip =
                        'Comp ${groupIndex + 1}\nAvg: ${avg.toStringAsFixed(1)}A';
                    phases.forEach((k, v) {
                      final pd = v as Map<String, dynamic>? ?? {};
                      tip +=
                          '\n$k: ${(pd['min'] ?? 0).toStringAsFixed(1)}-${(pd['max'] ?? 0).toStringAsFixed(1)}A';
                    });
                    return BarTooltipItem(tip,
                        GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 11));
                  },
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('C${value.toInt() + 1}',
                        style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                  ),
                )),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(0)}A',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 2,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(8, (c) {
                final compData = compressors['compressor${c + 1}']
                        as Map<String, dynamic>? ??
                    {};
                final avg = (compData['average_amp'] ?? 0.0).toDouble();
                return BarChartGroupData(
                  x: c,
                  barRods: [
                    BarChartRodData(
                      toY: avg,
                      color: colors[c],
                      width: 22,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(4)),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxVal + 2,
                        color: colors[c].withOpacity(0.05),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevice4PhaseBalanceChart() {
    final stats = device4AnalyticsData!.overallStatistics;
    final compressors = stats['compressors'] as Map<String, dynamic>? ?? {};
    if (compressors.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No data')));

    final phaseColors = [
      Tone.auto(Colors.blue.shade600),
      Tone.auto(Colors.amber.shade600),
      Tone.auto(Colors.red.shade500)
    ];

    double maxVal = 0;
    for (int c = 1; c <= 8; c++) {
      final d = compressors['compressor$c'] as Map<String, dynamic>? ?? {};
      final phases = d['phases'] as Map<String, dynamic>? ?? {};
      for (final p in phases.values) {
        final pm = p as Map<String, dynamic>? ?? {};
        final v = (pm['avg'] ?? 0.0).toDouble();
        if (v > maxVal) maxVal = v;
      }
    }

    return Column(
      children: [
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(phaseColors[0], 'Phase 1'),
                    SizedBox(width: 16),
                    _buildLegendItem(phaseColors[1], 'Phase 2'),
                    SizedBox(width: 16),
                    _buildLegendItem(phaseColors[2], 'Phase 3'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(phaseColors[0], 'Phase 1'),
                  SizedBox(width: 16),
                  _buildLegendItem(phaseColors[1], 'Phase 2'),
                  SizedBox(width: 16),
                  _buildLegendItem(phaseColors[2], 'Phase 3'),
                ],
              ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxVal + 3,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      'Comp ${groupIndex + 1}\nPhase ${rodIndex + 1}: ${rod.toY.toStringAsFixed(1)}A',
                      GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 11),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('C${value.toInt() + 1}',
                        style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                  ),
                )),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(0)}A',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 2,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(8, (c) {
                final compData = compressors['compressor${c + 1}']
                        as Map<String, dynamic>? ??
                    {};
                final phases =
                    compData['phases'] as Map<String, dynamic>? ?? {};
                final p1 =
                    ((phases['phase1'] as Map<String, dynamic>?)?['avg'] ?? 0.0)
                        .toDouble();
                final p2 =
                    ((phases['phase2'] as Map<String, dynamic>?)?['avg'] ?? 0.0)
                        .toDouble();
                final p3 =
                    ((phases['phase3'] as Map<String, dynamic>?)?['avg'] ?? 0.0)
                        .toDouble();
                return BarChartGroupData(
                  x: c,
                  barsSpace: 2,
                  barRods: [
                    BarChartRodData(
                        toY: p1,
                        color: phaseColors[0],
                        width: 8,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(3))),
                    BarChartRodData(
                        toY: p2,
                        color: phaseColors[1],
                        width: 8,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(3))),
                    BarChartRodData(
                        toY: p3,
                        color: phaseColors[2],
                        width: 8,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(3))),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevice4DailyChart() {
    final data = device4AnalyticsData!.dailyData;
    if (data.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No daily data')));

    final spots = <int, List<FlSpot>>{};
    for (int c = 1; c <= 8; c++) {
      spots[c] = [];
    }

    for (int i = 0; i < data.length; i++) {
      for (int c = 1; c <= 8; c++) {
        final val = (data[i]['compressor${c}_avg'] ?? 0.0).toDouble();
        spots[c]!.add(FlSpot(i.toDouble(), val));
      }
    }

    final colors = [
      Tone.auto(Colors.blue),
      Tone.auto(Colors.red),
      Tone.auto(Colors.green),
      Tone.auto(Colors.orange),
      Tone.auto(Colors.purple),
      Tone.auto(Colors.cyan),
      Tone.auto(Colors.pink),
      Tone.auto(Colors.teal)
    ];

    return Column(
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: List.generate(
              8, (i) => _buildLegendItem(colors[i], 'Comp ${i + 1}')),
        ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 2,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: data.length > 12
                        ? (data.length / 6).ceil().toDouble()
                        : 1,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx >= 0 && idx < data.length) {
                        return Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                              (data[idx]['date'] ?? '').toString().substring(5),
                              style: GoogleFonts.inter(
                                  fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                  getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(0)}A',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: List.generate(
                  8,
                  (c) => LineChartBarData(
                        spots: spots[c + 1]!,
                        isCurved: true,
                        color: colors[c],
                        barWidth: 2,
                        dotData: FlDotData(show: false),
                      )),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (spots) => spots
                      .map((spot) => LineTooltipItem(
                          'Comp ${spot.barIndex + 1}: ${spot.y.toStringAsFixed(1)}A',
                          TextStyle(
                              color: colors[spot.barIndex], fontSize: 11)))
                      .toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevice4PhaseDetailChart() {
    final data = device4AnalyticsData!.dailyData;
    if (data.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No daily data')));

    final phaseColors = [
      Tone.auto(Colors.blue.shade600),
      Tone.auto(Colors.amber.shade600),
      Tone.auto(Colors.red.shade500)
    ];

    // Aggregate all compressor phase averages per day
    final p1Spots = <FlSpot>[];
    final p2Spots = <FlSpot>[];
    final p3Spots = <FlSpot>[];

    for (int i = 0; i < data.length; i++) {
      double sum1 = 0, sum2 = 0, sum3 = 0;
      int count = 0;
      for (int c = 1; c <= 8; c++) {
        final v1 = (data[i]['comp${c}_phase1'] ?? 0.0).toDouble();
        final v2 = (data[i]['comp${c}_phase2'] ?? 0.0).toDouble();
        final v3 = (data[i]['comp${c}_phase3'] ?? 0.0).toDouble();
        if (v1 > 0 || v2 > 0 || v3 > 0) {
          sum1 += v1;
          sum2 += v2;
          sum3 += v3;
          count++;
        }
      }
      if (count > 0) {
        p1Spots.add(FlSpot(i.toDouble(), sum1 / count));
        p2Spots.add(FlSpot(i.toDouble(), sum2 / count));
        p3Spots.add(FlSpot(i.toDouble(), sum3 / count));
      }
    }

    return Column(
      children: [
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(phaseColors[0], 'Phase 1 Avg'),
                    SizedBox(width: 16),
                    _buildLegendItem(phaseColors[1], 'Phase 2 Avg'),
                    SizedBox(width: 16),
                    _buildLegendItem(phaseColors[2], 'Phase 3 Avg'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(phaseColors[0], 'Phase 1 Avg'),
                  SizedBox(width: 16),
                  _buildLegendItem(phaseColors[1], 'Phase 2 Avg'),
                  SizedBox(width: 16),
                  _buildLegendItem(phaseColors[2], 'Phase 3 Avg'),
                ],
              ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 2,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: data.length > 12
                        ? (data.length / 6).ceil().toDouble()
                        : 1,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx >= 0 && idx < data.length) {
                        return Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                              (data[idx]['date'] ?? '').toString().substring(5),
                              style: GoogleFonts.inter(
                                  fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                  getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(0)}A',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                    spots: p1Spots,
                    isCurved: true,
                    color: phaseColors[0],
                    barWidth: 2.5,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                        show: true, color: phaseColors[0].withOpacity(0.08))),
                LineChartBarData(
                    spots: p2Spots,
                    isCurved: true,
                    color: phaseColors[1],
                    barWidth: 2.5,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                        show: true, color: phaseColors[1].withOpacity(0.08))),
                LineChartBarData(
                    spots: p3Spots,
                    isCurved: true,
                    color: phaseColors[2],
                    barWidth: 2.5,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                        show: true, color: phaseColors[2].withOpacity(0.08))),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (spots) => spots.map((spot) {
                    final names = ['Phase 1', 'Phase 2', 'Phase 3'];
                    return LineTooltipItem(
                        '${names[spot.barIndex]}: ${spot.y.toStringAsFixed(1)}A',
                        TextStyle(
                            color: phaseColors[spot.barIndex], fontSize: 11));
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // Device 5 Dashboard (Relay Controller)
  // ===========================================================================
  Widget _buildDevice5Dashboard() {
    final isMobile = _isMobile(context);
    final padding = isMobile ? 12.0 : 16.0;
    final spacing = isMobile ? 8.0 : 12.0;
    final data = device5AnalyticsData!;
    final stats = data.overallStatistics;
    final relays = stats['relays'] as Map<String, dynamic>? ?? {};

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(padding),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
              boxShadow: [
                BoxShadow(
                    color: Tone.bg(Colors.black).withOpacity(0.02),
                    blurRadius: 12,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.indigo),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.toggle_on, color: Tone.fg(Colors.white), size: 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Relay Controller',
                          style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Tone.fg(const Color(0xFF0F172A)))),
                      Text(
                          '${stats['total_readings'] ?? 0} readings | 16 relays',
                          style: GoogleFonts.inter(
                              fontSize: 13, color: Tone.fg(Colors.grey[600]))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing),

          // Summary Stats Row
          _readingGrid(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
            childAspectRatio: isMobile ? 2.2 : 2.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _buildSummaryStatCard('Relays ON', '${stats['relays_on'] ?? 0}',
                  Icons.toggle_on, Tone.auto(Colors.green)),
              _buildSummaryStatCard('Relays OFF', '${stats['relays_off'] ?? 0}',
                  Icons.toggle_off, Tone.auto(Colors.grey)),
              _buildSummaryStatCard(
                  'Avg Duty Cycle',
                  '${(stats['avg_duty_cycle'] ?? 0).toStringAsFixed(1)}%',
                  Icons.speed,
                  Tone.auto(Colors.indigo)),
              _buildSummaryStatCard(
                  'State Changes',
                  '${stats['total_state_changes'] ?? 0}',
                  Icons.swap_vert,
                  Tone.auto(Colors.orange)),
            ],
          ),
          SizedBox(height: spacing),

          // Runtime Overview Section
          Text('Runtime Overview',
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey[800]))),
          SizedBox(height: 8),
          _readingGrid(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
            childAspectRatio: isMobile ? 2.2 : 2.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _buildSummaryStatCard(
                  'Active Relays',
                  '${stats['active_relay_count'] ?? 0}',
                  Icons.power,
                  Tone.auto(Colors.green)),
              _buildSummaryStatCard(
                  'Total Runtime',
                  '${(stats['total_runtime_hours'] ?? 0).toStringAsFixed(1)} hrs',
                  Icons.timer,
                  Tone.auto(Colors.blue)),
              _buildSummaryStatCard(
                  'Most Active',
                  'Relay ${stats['most_active_relay'] ?? '-'}',
                  Icons.star,
                  Tone.auto(Colors.amber)),
              _buildSummaryStatCard(
                  'Least Active',
                  'Relay ${stats['least_active_relay'] ?? '-'}',
                  Icons.star_border,
                  Tone.auto(Colors.grey)),
            ],
          ),
          SizedBox(height: spacing),

          // Relay Duty Cycle Grid
          Text('Relay Duty Cycles & Status',
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey[800]))),
          SizedBox(height: 8),
          _readingGridBuilder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
              childAspectRatio: isMobile ? 1.3 : 1.5,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: 16,
            itemBuilder: (context, index) {
              final relayKey = 'relay${index + 1}';
              final relayData = relays[relayKey] as Map<String, dynamic>? ?? {};
              final dutyCycle = (relayData['duty_cycle_pct'] ?? 0.0).toDouble();
              final currentState = relayData['current_state'] == true;
              final stateChanges = relayData['state_changes'] ?? 0;
              final runtimeHours =
                  (relayData['runtime_hours'] ?? 0.0).toDouble();
              final isActive = dutyCycle > 50;

              if (isPhoneLayout(context)) {
                return _phoneReadingCard(title: 'Relay ${index + 1}',
                  value: '${dutyCycle.toStringAsFixed(1)}%', icon: Icons.toggle_on_outlined,
                  color: currentState ? Tone.auto(Colors.green) : Tone.auto(Colors.grey),
                  details: ['${currentState ? 'ON' : 'OFF'} · duty cycle',
                    '$stateChanges transitions',
                    if (runtimeHours > 0) '${runtimeHours.toStringAsFixed(1)} hrs runtime',
                  ]);
              }
              return Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.white),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: currentState
                          ? Tone.bg(Colors.green).withOpacity(0.3)
                          : Tone.bg(Colors.grey).withOpacity(0.2)),
                  boxShadow: [
                    BoxShadow(
                        color: Tone.bg(Colors.black).withOpacity(0.04),
                        blurRadius: 4,
                        offset: Offset(0, 2))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: currentState
                                ? Tone.bg(Colors.green)
                                : Tone.bg(Colors.grey.shade400),
                          ),
                        ),
                        SizedBox(width: 6),
                        Text('Relay ${index + 1}',
                            style: GoogleFonts.inter(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                        Spacer(),
                        Text(currentState ? 'ON' : 'OFF',
                            style: GoogleFonts.inter(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color:
                                    currentState ? Tone.fg(Colors.green) : Tone.fg(Colors.grey))),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text('${dutyCycle.toStringAsFixed(1)}%',
                        style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isActive ? Tone.fg(Colors.green[700]) : Tone.fg(Colors.grey))),
                    Text('duty cycle',
                        style: GoogleFonts.inter(
                            fontSize: 10, color: Tone.fg(Colors.grey[500]))),
                    SizedBox(height: 4),
                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: dutyCycle / 100,
                        backgroundColor: Tone.bg(Colors.grey.shade200),
                        valueColor: AlwaysStoppedAnimation<Color>(
                            isActive ? Tone.fg(Colors.green) : Tone.fg(Colors.orange)),
                        minHeight: 4,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text('$stateChanges transitions',
                        style: GoogleFonts.inter(
                            fontSize: 9, color: Tone.fg(Colors.grey[500]))),
                    if (runtimeHours > 0) ...[
                      SizedBox(height: 2),
                      Text('${runtimeHours.toStringAsFixed(1)} hrs runtime',
                          style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                              color: Tone.fg(Colors.indigo))),
                    ],
                  ],
                ),
              );
            },
          ),
          SizedBox(height: spacing),

          // All Relays Duty Cycle Bar Chart
          _buildChart(
              'Relay Duty Cycle Overview', _buildDevice5DutyCycleBarChart()),
          SizedBox(height: spacing),

          // Hourly Activity Heatmap-style Bar Chart
          if (data.hourlyRelayDistribution.isNotEmpty)
            _buildChart('Hourly Relay Activity', _buildDevice5HourlyChart()),
          if (data.hourlyRelayDistribution.isNotEmpty)
            SizedBox(height: spacing),

          // Daily Duty Cycle Trends (Relays 1-8)
          if (data.dailyData.isNotEmpty)
            _buildChart('Daily Duty Trends (Relays 1-8)',
                _buildDevice5DailyChart(1, 8)),
          if (data.dailyData.isNotEmpty) SizedBox(height: spacing),

          // Daily Duty Cycle Trends (Relays 9-16)
          if (data.dailyData.isNotEmpty)
            _buildChart('Daily Duty Trends (Relays 9-16)',
                _buildDevice5DailyChart(9, 16)),
        ],
      ),
    );
  }

  Widget _buildDevice5DutyCycleBarChart() {
    final stats = device5AnalyticsData!.overallStatistics;
    final relays = stats['relays'] as Map<String, dynamic>? ?? {};
    if (relays.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No data')));

    return Column(
      children: [
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(Tone.auto(Colors.green.shade600), 'High Duty (>50%)'),
                    SizedBox(width: 16),
                    _buildLegendItem(Tone.auto(Colors.orange), 'Low Duty (\u226450%)'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(Tone.auto(Colors.green.shade600), 'High Duty (>50%)'),
                  SizedBox(width: 16),
                  _buildLegendItem(Tone.auto(Colors.orange), 'Low Duty (\u226450%)'),
                ],
              ),
        SizedBox(height: 12),
        SizedBox(
          height: 300,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: 105,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      'Relay ${groupIndex + 1}\n${rod.toY.toStringAsFixed(1)}% ON',
                      GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 11),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('R${value.toInt() + 1}',
                        style: GoogleFonts.inter(
                            fontSize: 10, fontWeight: FontWeight.w500)),
                  ),
                )),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) => Text('${value.toInt()}%',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: 25,
                getDrawingHorizontalLine: (value) => FlLine(
                    color: value == 50
                        ? Tone.bg(Colors.grey.shade400)
                        : Tone.bg(Colors.grey.shade200),
                    strokeWidth: value == 50 ? 1.5 : 1,
                    dashArray: value == 50 ? [5, 5] : null),
              ),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(16, (i) {
                final relayData =
                    relays['relay${i + 1}'] as Map<String, dynamic>? ?? {};
                final duty = (relayData['duty_cycle_pct'] ?? 0.0).toDouble();
                final isHigh = duty > 50;
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: duty,
                      color: isHigh ? Tone.auto(Colors.green.shade600) : Tone.auto(Colors.orange),
                      width: 14,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(3)),
                      backDrawRodData: BackgroundBarChartRodData(
                          show: true, toY: 100, color: Tone.bg(Colors.grey.shade100)),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevice5HourlyChart() {
    final hourlyData = device5AnalyticsData!.hourlyRelayDistribution;
    if (hourlyData.isEmpty)
      return SizedBox(
          height: 200, child: Center(child: Text('No hourly data')));

    // Average all relay duty cycles per hour to get overall activity level
    final hourSpots = <FlSpot>[];
    final highRelaySpots = <FlSpot>[];

    for (int i = 0; i < hourlyData.length; i++) {
      final entry = hourlyData[i];
      double totalDuty = 0;
      double maxDuty = 0;
      for (int r = 1; r <= 16; r++) {
        final val = (entry['relay${r}_on_pct'] ?? 0.0).toDouble();
        totalDuty += val;
        if (val > maxDuty) maxDuty = val;
      }
      final hour = (entry['hour'] ?? i).toDouble();
      hourSpots.add(FlSpot(hour, totalDuty / 16));
      highRelaySpots.add(FlSpot(hour, maxDuty));
    }

    return Column(
      children: [
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(Tone.auto(Colors.indigo), 'Avg Relay Activity'),
                    SizedBox(width: 16),
                    _buildLegendItem(
                        Tone.auto(Colors.red.shade400), 'Peak Relay Activity'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(Tone.auto(Colors.indigo), 'Avg Relay Activity'),
                  SizedBox(width: 16),
                  _buildLegendItem(Tone.auto(Colors.red.shade400), 'Peak Relay Activity'),
                ],
              ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: LineChart(
            LineChartData(
              maxY: 105,
              minY: 0,
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: 2,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('${value.toInt()}h',
                        style: GoogleFonts.inter(
                            fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                  ),
                )),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) => Text('${value.toInt()}%',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: highRelaySpots,
                  isCurved: true,
                  color: Tone.auto(Colors.red.shade400),
                  barWidth: 2,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(
                      show: true, color: Tone.auto(Colors.red).withOpacity(0.06)),
                ),
                LineChartBarData(
                  spots: hourSpots,
                  isCurved: true,
                  color: Tone.auto(Colors.indigo),
                  barWidth: 2.5,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(
                      show: true, color: Tone.auto(Colors.indigo).withOpacity(0.1)),
                ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (spots) => spots.map((spot) {
                    final labels = ['Peak', 'Avg'];
                    final colors = [Tone.auto(Colors.red.shade400), Tone.auto(Colors.indigo)];
                    return LineTooltipItem(
                        '${labels[spot.barIndex]}: ${spot.y.toStringAsFixed(1)}%',
                        TextStyle(color: colors[spot.barIndex], fontSize: 11));
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevice5DailyChart(int fromRelay, int toRelay) {
    final data = device5AnalyticsData!.dailyData;
    if (data.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No daily data')));

    final relayCount = toRelay - fromRelay + 1;
    final spots = <int, List<FlSpot>>{};
    for (int r = fromRelay; r <= toRelay; r++) {
      spots[r] = [];
    }

    for (int i = 0; i < data.length; i++) {
      for (int r = fromRelay; r <= toRelay; r++) {
        final val = (data[i]['relay${r}_duty_cycle'] ?? 0.0).toDouble();
        spots[r]!.add(FlSpot(i.toDouble(), val));
      }
    }

    final colors = [
      Tone.auto(Colors.blue),
      Tone.auto(Colors.red),
      Tone.auto(Colors.green),
      Tone.auto(Colors.orange),
      Tone.auto(Colors.purple),
      Tone.auto(Colors.cyan),
      Tone.auto(Colors.pink),
      Tone.auto(Colors.teal)
    ];

    return Column(
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: List.generate(
              relayCount,
              (i) => _buildLegendItem(
                  colors[i % colors.length], 'R${fromRelay + i}')),
        ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: LineChart(
            LineChartData(
              maxY: 105,
              minY: 0,
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: data.length > 12
                        ? (data.length / 6).ceil().toDouble()
                        : 1,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx >= 0 && idx < data.length) {
                        return Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                              (data[idx]['date'] ?? '').toString().substring(5),
                              style: GoogleFonts.inter(
                                  fontSize: 10, color: Tone.fg(Colors.grey[600]))),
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
                  getTitlesWidget: (value, meta) => Text('${value.toInt()}%',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: List.generate(
                  relayCount,
                  (i) => LineChartBarData(
                        spots: spots[fromRelay + i]!,
                        isCurved: true,
                        color: colors[i % colors.length],
                        barWidth: 2,
                        dotData: FlDotData(show: false),
                      )),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touchedSpots) => touchedSpots
                      .map((spot) => LineTooltipItem(
                          'R${fromRelay + spot.barIndex}: ${spot.y.toStringAsFixed(1)}%',
                          TextStyle(
                              color: colors[spot.barIndex % colors.length],
                              fontSize: 11)))
                      .toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // Device 6 Dashboard (Pressure Monitoring)
  // ===========================================================================
  Widget _buildDevice6Dashboard() {
    final isMobile = _isMobile(context);
    final padding = isMobile ? 12.0 : 16.0;
    final spacing = isMobile ? 8.0 : 12.0;
    final data = device6AnalyticsData!;
    final stats = data.overallStatistics;
    final sensors = stats['sensors'] as Map<String, dynamic>? ?? {};

    String _fmtTime(String? iso) {
      if (iso == null) return '--';
      try {
        final dt = DateTime.parse(iso);
        return '${dt.day}/${dt.month} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {
        return '--';
      }
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(padding),
            decoration: BoxDecoration(
              color: Tone.bg(Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Tone.bg(const Color(0xFFF1F5F9))),
              boxShadow: [
                BoxShadow(
                    color: Tone.bg(Colors.black).withOpacity(0.02),
                    blurRadius: 12,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(Colors.teal),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.speed, color: Tone.fg(Colors.white), size: 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pressure Monitor',
                          style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Tone.fg(const Color(0xFF0F172A)))),
                      Text(
                          '${stats['total_readings'] ?? 0} readings | 8 sensors',
                          style: GoogleFonts.inter(
                              fontSize: 13, color: Tone.fg(Colors.grey[600]))),
                      Text(
                          'Range: ${stats['min_overall'] ?? 0} - ${stats['max_overall'] ?? 0} psi',
                          style: GoogleFonts.inter(
                              fontSize: 12, color: Tone.fg(Colors.grey[500]))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacing),

          // Summary Stats Row
          _readingGrid(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
            childAspectRatio: isMobile ? 2.2 : 2.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _buildSummaryStatCard(
                  'Avg Pressure',
                  '${(stats['avg_overall'] ?? 0).toStringAsFixed(2)} psi',
                  Icons.speed,
                  Tone.auto(Colors.teal)),
              _buildSummaryStatCard(
                  'Min Overall',
                  '${(stats['min_overall'] ?? 0).toStringAsFixed(2)} psi',
                  Icons.arrow_downward,
                  Tone.auto(Colors.blue)),
              _buildSummaryStatCard(
                  'Max Overall',
                  '${(stats['max_overall'] ?? 0).toStringAsFixed(2)} psi',
                  Icons.arrow_upward,
                  Tone.auto(Colors.red)),
              _buildSummaryStatCard(
                  'Most Stable',
                  'Sensor ${stats['most_stable_sensor'] ?? '-'}',
                  Icons.check_circle,
                  Tone.auto(Colors.green)),
            ],
          ),
          SizedBox(height: spacing),

          // Stability Analysis Section
          Text('Stability Analysis',
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey[800]))),
          SizedBox(height: 8),
          _readingGrid(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
            childAspectRatio: isMobile ? 2.2 : 2.5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: [
              _buildSummaryStatCard(
                  'Stability Score',
                  '${(stats['avg_stability_score'] ?? 0).toStringAsFixed(1)}%',
                  Icons.verified,
                  Tone.auto(Colors.teal)),
              _buildSummaryStatCard(
                  'Most Stable',
                  'Sensor ${stats['most_stable_sensor'] ?? '-'}',
                  Icons.check_circle,
                  Tone.auto(Colors.green)),
              _buildSummaryStatCard(
                  'Least Stable',
                  'Sensor ${stats['least_stable_sensor'] ?? '-'}',
                  Icons.warning,
                  Tone.auto(Colors.orange)),
              _buildSummaryStatCard(
                  'Avg Pressure',
                  '${(stats['avg_overall'] ?? 0).toStringAsFixed(2)} psi',
                  Icons.speed,
                  Tone.auto(Colors.blue)),
            ],
          ),
          SizedBox(height: spacing),

          // Sensor Grid
          Text('Pressure Sensors',
              style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(Colors.grey[800]))),
          SizedBox(height: 8),
          _readingGridBuilder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isPhoneLayout(context) ? 1 : (isMobile ? 2 : 4),
              childAspectRatio: isMobile ? 0.8 : 0.9,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: 8,
            itemBuilder: (context, index) {
              final sensorKey = 'sensor${index + 1}';
              final sensorData =
                  sensors[sensorKey] as Map<String, dynamic>? ?? {};
              final avg = (sensorData['avg'] ?? 0.0).toDouble();
              final min = (sensorData['min'] ?? 0.0).toDouble();
              final max = (sensorData['max'] ?? 0.0).toDouble();
              final minTime = sensorData['min_time'] as String?;
              final maxTime = sensorData['max_time'] as String?;
              final stabilityScore =
                  (sensorData['stability_score'] ?? 0.0).toDouble();
              final range = max - min;

              if (isPhoneLayout(context)) {
                return _phoneReadingCard(title: 'Sensor ${index + 1}',
                  value: '${avg.toStringAsFixed(2)} psi', icon: Icons.speed,
                  color: Tone.auto(Colors.teal), details: ['Average pressure',
                    'Min: ${min.toStringAsFixed(2)}${minTime != null ? ' · ${_fmtTime(minTime)}' : ''}',
                    'Max: ${max.toStringAsFixed(2)}${maxTime != null ? ' · ${_fmtTime(maxTime)}' : ''}',
                    'Range: ${range.toStringAsFixed(3)} psi',
                    '${stabilityScore.toStringAsFixed(0)}% stable',
                  ]);
              }
              return Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Tone.bg(Colors.white),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Tone.bg(Colors.teal).withOpacity(0.2)),
                  boxShadow: [
                    BoxShadow(
                        color: Tone.bg(Colors.black).withOpacity(0.04),
                        blurRadius: 4,
                        offset: Offset(0, 2))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.speed, size: 16, color: Tone.fg(Colors.teal)),
                        SizedBox(width: 4),
                        Text('Sensor ${index + 1}',
                            style: GoogleFonts.inter(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text('${avg.toStringAsFixed(2)} psi',
                        style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Tone.fg(Colors.black87))),
                    Text('average',
                        style: GoogleFonts.inter(
                            fontSize: 9, color: Tone.fg(Colors.grey[500]))),
                    Divider(height: 10, thickness: 0.5),
                    Row(
                      children: [
                        Icon(Icons.arrow_downward,
                            size: 10, color: Tone.fg(Colors.blue)),
                        SizedBox(width: 2),
                        Expanded(
                            child: Text('${min.toStringAsFixed(2)}',
                                style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Tone.fg(Colors.blue)))),
                        Icon(Icons.arrow_upward, size: 10, color: Tone.fg(Colors.red)),
                        SizedBox(width: 2),
                        Text('${max.toStringAsFixed(2)}',
                            style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Tone.fg(Colors.red))),
                      ],
                    ),
                    SizedBox(height: 2),
                    if (minTime != null)
                      Text('Min: ${_fmtTime(minTime)}',
                          style: GoogleFonts.inter(
                              fontSize: 8, color: Tone.fg(Colors.grey[500]))),
                    if (maxTime != null)
                      Text('Max: ${_fmtTime(maxTime)}',
                          style: GoogleFonts.inter(
                              fontSize: 8, color: Tone.fg(Colors.grey[500]))),
                    SizedBox(height: 4),
                    Text('Range: ${range.toStringAsFixed(3)} psi',
                        style: GoogleFonts.inter(
                            fontSize: 9, color: Tone.fg(Colors.grey[600]))),
                    SizedBox(height: 4),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: stabilityScore >= 80
                            ? Tone.bg(Colors.green).withOpacity(0.1)
                            : stabilityScore >= 50
                                ? Tone.bg(Colors.orange).withOpacity(0.1)
                                : Tone.bg(Colors.red).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            stabilityScore >= 80
                                ? Icons.check_circle
                                : stabilityScore >= 50
                                    ? Icons.warning_amber
                                    : Icons.error,
                            size: 10,
                            color: stabilityScore >= 80
                                ? Tone.fg(Colors.green)
                                : stabilityScore >= 50
                                    ? Tone.fg(Colors.orange)
                                    : Tone.fg(Colors.red),
                          ),
                          SizedBox(width: 3),
                          Text('${stabilityScore.toStringAsFixed(0)}% stable',
                              style: GoogleFonts.inter(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                  color: stabilityScore >= 80
                                      ? Tone.fg(Colors.green)
                                      : stabilityScore >= 50
                                          ? Tone.fg(Colors.orange)
                                          : Tone.fg(Colors.red))),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          SizedBox(height: spacing),

          // Sensor Comparison Bar Chart (avg/min/max)
          _buildChart(
              'Sensor Pressure Comparison', _buildDevice6SensorBarChart(), naturalHeight: true),
          SizedBox(height: spacing),

          // Pressure Range Envelope (min/max with area fill)
          _buildChart('Pressure Range Envelope', _buildDevice6RangeChart()),
          SizedBox(height: spacing),

          // All Sensors Daily Trend
          if (data.dailyData.isNotEmpty)
            _buildChart('Daily Pressure Trends', _buildDevice6DailyChart()),
          if (data.dailyData.isNotEmpty) SizedBox(height: spacing),

          // Pressure Stability (spread per sensor)
          _buildChart('Pressure Stability (Range per Sensor)',
              _buildDevice6StabilityChart()),
        ],
      ),
    );
  }

  Widget _buildDevice6SensorBarChart() {
    final stats = device6AnalyticsData!.overallStatistics;
    final sensors = stats['sensors'] as Map<String, dynamic>? ?? {};
    if (sensors.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No data')));

    final colors = [
      Tone.auto(Colors.blue),
      Tone.auto(Colors.red),
      Tone.auto(Colors.green),
      Tone.auto(Colors.orange),
      Tone.auto(Colors.purple),
      Tone.auto(Colors.cyan),
      Tone.auto(Colors.pink),
      Tone.auto(Colors.teal)
    ];

    double maxVal = 0;
    for (int s = 1; s <= 8; s++) {
      final d = sensors['sensor$s'] as Map<String, dynamic>? ?? {};
      final mx = (d['max'] ?? 0.0).toDouble();
      if (mx > maxVal) maxVal = mx;
    }

    return Column(
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: List.generate(
              8, (i) => _buildLegendItem(colors[i], 'Sensor ${i + 1}')),
        ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxVal + 1,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final sensorData = sensors['sensor${groupIndex + 1}']
                            as Map<String, dynamic>? ??
                        {};
                    return BarTooltipItem(
                      'Sensor ${groupIndex + 1}\nAvg: ${(sensorData['avg'] ?? 0).toStringAsFixed(2)} psi\nMin: ${(sensorData['min'] ?? 0).toStringAsFixed(2)} psi\nMax: ${(sensorData['max'] ?? 0).toStringAsFixed(2)} psi',
                      GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 11),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('S${value.toInt() + 1}',
                        style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                  ),
                )),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(1)}',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(8, (i) {
                final sensorData =
                    sensors['sensor${i + 1}'] as Map<String, dynamic>? ?? {};
                final avg = (sensorData['avg'] ?? 0.0).toDouble();
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: avg,
                      color: colors[i],
                      width: 24,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(4)),
                      backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxVal + 1,
                          color: colors[i].withOpacity(0.05)),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevice6RangeChart() {
    final sensorRanges = device6AnalyticsData!.sensorRanges;
    final stats = device6AnalyticsData!.overallStatistics;
    final sensors = stats['sensors'] as Map<String, dynamic>? ?? {};
    if (sensors.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No data')));

    // Build spots for min, avg, and max lines across 8 sensors
    final minSpots = <FlSpot>[];
    final avgSpots = <FlSpot>[];
    final maxSpots = <FlSpot>[];

    for (int s = 1; s <= 8; s++) {
      final sData = sensors['sensor$s'] as Map<String, dynamic>? ?? {};
      minSpots
          .add(FlSpot((s - 1).toDouble(), (sData['min'] ?? 0.0).toDouble()));
      avgSpots
          .add(FlSpot((s - 1).toDouble(), (sData['avg'] ?? 0.0).toDouble()));
      maxSpots
          .add(FlSpot((s - 1).toDouble(), (sData['max'] ?? 0.0).toDouble()));
    }

    return Column(
      children: [
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(Tone.auto(Colors.red), 'Max'),
                    SizedBox(width: 16),
                    _buildLegendItem(Tone.auto(Colors.teal), 'Average'),
                    SizedBox(width: 16),
                    _buildLegendItem(Tone.auto(Colors.blue), 'Min'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(Tone.auto(Colors.red), 'Max'),
                  SizedBox(width: 16),
                  _buildLegendItem(Tone.auto(Colors.teal), 'Average'),
                  SizedBox(width: 16),
                  _buildLegendItem(Tone.auto(Colors.blue), 'Min'),
                ],
              ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 0.5,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx >= 0 && idx < 8) {
                      return Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('S${idx + 1}',
                            style: GoogleFonts.inter(
                                fontSize: 11, fontWeight: FontWeight.w500)),
                      );
                    }
                    return Text('');
                  },
                )),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(1)}',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: maxSpots,
                  isCurved: true,
                  color: Tone.auto(Colors.red),
                  barWidth: 2,
                  dotData: FlDotData(show: true),
                  belowBarData: BarAreaData(
                      show: true, color: Tone.auto(Colors.red).withOpacity(0.08)),
                ),
                LineChartBarData(
                  spots: avgSpots,
                  isCurved: true,
                  color: Tone.auto(Colors.teal),
                  barWidth: 2.5,
                  dotData: FlDotData(show: true),
                ),
                LineChartBarData(
                  spots: minSpots,
                  isCurved: true,
                  color: Tone.auto(Colors.blue),
                  barWidth: 2,
                  dotData: FlDotData(show: true),
                  belowBarData: BarAreaData(
                      show: true, color: Tone.auto(Colors.blue).withOpacity(0.08)),
                ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (spots) => spots.map((spot) {
                    final names = ['Max', 'Avg', 'Min'];
                    final clrs = [Tone.auto(Colors.red), Tone.auto(Colors.teal), Tone.auto(Colors.blue)];
                    return LineTooltipItem(
                        '${names[spot.barIndex]}: ${spot.y.toStringAsFixed(2)} psi',
                        TextStyle(color: clrs[spot.barIndex], fontSize: 11));
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevice6DailyChart() {
    final data = device6AnalyticsData!.dailyData;
    if (data.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No daily data')));

    final spots = <int, List<FlSpot>>{};
    for (int s = 1; s <= 8; s++) {
      spots[s] = [];
    }

    for (int i = 0; i < data.length; i++) {
      for (int s = 1; s <= 8; s++) {
        final val = (data[i]['sensor$s'] ?? 0.0).toDouble();
        spots[s]!.add(FlSpot(i.toDouble(), val));
      }
    }

    final colors = [
      Tone.auto(Colors.blue),
      Tone.auto(Colors.red),
      Tone.auto(Colors.green),
      Tone.auto(Colors.orange),
      Tone.auto(Colors.purple),
      Tone.auto(Colors.cyan),
      Tone.auto(Colors.pink),
      Tone.auto(Colors.teal)
    ];

    return Column(
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: List.generate(
              8, (i) => _buildLegendItem(colors[i], 'Sensor ${i + 1}')),
        ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 0.5,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: data.length > 12
                        ? (data.length / 6).ceil().toDouble()
                        : 1,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx >= 0 && idx < data.length) {
                        return Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                              (data[idx]['date'] ?? '').toString().substring(5),
                              style: GoogleFonts.inter(
                                  fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                        );
                      }
                      return Text('');
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(1)}',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: List.generate(
                  8,
                  (s) => LineChartBarData(
                        spots: spots[s + 1]!,
                        isCurved: true,
                        color: colors[s],
                        barWidth: 2,
                        dotData: FlDotData(show: false),
                      )),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touchedSpots) => touchedSpots
                      .map((spot) => LineTooltipItem(
                          'Sensor ${spot.barIndex + 1}: ${spot.y.toStringAsFixed(2)} psi',
                          TextStyle(
                              color: colors[spot.barIndex], fontSize: 11)))
                      .toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDevice6StabilityChart() {
    final stats = device6AnalyticsData!.overallStatistics;
    final sensors = stats['sensors'] as Map<String, dynamic>? ?? {};
    if (sensors.isEmpty)
      return SizedBox(height: 200, child: Center(child: Text('No data')));

    // Range = max - min per sensor (lower = more stable)
    final ranges = <double>[];
    for (int s = 1; s <= 8; s++) {
      final sData = sensors['sensor$s'] as Map<String, dynamic>? ?? {};
      final mn = (sData['min'] ?? 0.0).toDouble();
      final mx = (sData['max'] ?? 0.0).toDouble();
      ranges.add(mx - mn);
    }
    final maxRange = ranges.reduce((a, b) => a > b ? a : b);

    return Column(
      children: [
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(Tone.auto(Colors.green), 'Stable (low range)'),
                    SizedBox(width: 16),
                    _buildLegendItem(Tone.auto(Colors.orange), 'Unstable (high range)'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(Tone.auto(Colors.green), 'Stable (low range)'),
                  SizedBox(width: 16),
                  _buildLegendItem(Tone.auto(Colors.orange), 'Unstable (high range)'),
                ],
              ),
        SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxRange > 0 ? maxRange + 0.1 : 1,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final sData = sensors['sensor${groupIndex + 1}']
                            as Map<String, dynamic>? ??
                        {};
                    return BarTooltipItem(
                      'Sensor ${groupIndex + 1}\nRange: ${rod.toY.toStringAsFixed(3)} psi\nMin: ${(sData['min'] ?? 0).toStringAsFixed(2)}\nMax: ${(sData['max'] ?? 0).toStringAsFixed(2)}',
                      GoogleFonts.inter(color: Tone.fg(Colors.white), fontSize: 11),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('S${value.toInt() + 1}',
                        style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                  ),
                )),
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(2)}',
                      style: GoogleFonts.inter(
                          fontSize: 10, color: Tone.fg(Colors.grey[600]))),
                )),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Tone.bg(Colors.grey.shade200), strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(8, (i) {
                final range = ranges[i];
                final avgRange = ranges.reduce((a, b) => a + b) / 8;
                final isStable = range <= avgRange;
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: range,
                      color: isStable ? Tone.auto(Colors.green) : Tone.auto(Colors.orange),
                      width: 24,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Device 7 Dashboard – IoT Bottle Vetting System ─────────────────────────
  Widget _buildDevice7Dashboard() {
    final isMobile = _isMobile(context);
    final padding = isMobile ? 12.0 : 16.0;
    final spacing = isMobile ? 8.0 : 12.0;
    final data = device7AnalyticsData!;
    final stats = data.overallStatistics;

    final totalScans = stats['total_scans'] as int? ?? 0;
    final verifiedScans = stats['verified_scans'] as int? ?? 0;
    final failedScans = stats['failed_scans'] as int? ?? 0;
    final verifyRate = (stats['verification_rate'] as num?)?.toDouble() ?? 0.0;
    final scansIn = stats['scans_in'] as int? ?? 0;
    final scansOut = stats['scans_out'] as int? ?? 0;
    final activeScans = stats['active_scans'] as int? ?? 0;
    final totalBottles = stats['total_bottles'] as int? ?? 0;
    final tempMap =
        Map<String, dynamic>.from(stats['temperature'] as Map? ?? {});
    final avgTemp = (tempMap['avg'] as num?)?.toDouble() ?? 0.0;
    final minTemp = (tempMap['min'] as num?)?.toDouble() ?? 0.0;
    final maxTemp = (tempMap['max'] as num?)?.toDouble() ?? 0.0;
    final trayMap =
        Map<String, dynamic>.from(stats['tray_weights'] as Map? ?? {});

    Color _scanStatusColor(double rate) {
      if (rate >= 90) return Tone.auto(Colors.green);
      if (rate >= 70) return Tone.auto(Colors.orange);
      return Tone.auto(Colors.red);
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selectedDevice != null)
            OutlinedButton.icon(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => BottleScanHistoryPage(deviceId: selectedDevice!.id, deviceName: selectedDevice!.name))),
              icon: const Icon(Icons.history), label: const Text('Bottle scan history')),
          // ── Header summary row ─────────────────────────────────────────────
          Container(
            padding: EdgeInsets.all(isMobile ? 16 : 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Tone.auto(Colors.deepPurple.shade700),
                  Tone.auto(Colors.deepPurple.shade400)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Tone.bg(Colors.deepPurple.shade200),
                    blurRadius: 12,
                    offset: Offset(0, 4))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.qr_code_scanner, color: Tone.fg(Colors.white), size: 22),
                  SizedBox(width: 8),
                  if (isPhoneLayout(context))
                    Expanded(child: Text('Bottle Vetting System',
                      style: GoogleFonts.inter(color: Tone.fg(Colors.white),
                        fontSize: 16, fontWeight: FontWeight.w700)))
                  else
                  Text('Bottle Vetting System',
                      style: GoogleFonts.inter(
                          color: Tone.fg(Colors.white),
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                ]),
                SizedBox(height: 16),
                isMobile
                    ? Column(children: [
                        _device7ScansCard(scansIn, scansOut, activeScans),
                        SizedBox(height: 8),
                        _device7StatCard(
                            'Auth Rate',
                            '${verifyRate.toStringAsFixed(1)}%',
                            Icons.security,
                            _scanStatusColor(verifyRate).withOpacity(0.8)),
                        SizedBox(height: 8),
                        _device7StatCard(
                            'Total Bottles',
                            totalBottles.toString(),
                            Icons.liquor,
                            Tone.auto(Colors.amber.shade300)),
                        SizedBox(height: 8),
                        _device7StatCard(
                            'Fridge Temp',
                            '${avgTemp.toStringAsFixed(1)}°C',
                            Icons.thermostat,
                            avgTemp <= 4
                                ? Tone.auto(Colors.cyan.shade200)
                                : avgTemp <= 8
                                    ? Tone.auto(Colors.orange.shade300)
                                    : Tone.auto(Colors.red.shade300)),
                      ])
                    : Row(children: [
                        Expanded(
                            child: _device7ScansCard(
                                scansIn, scansOut, activeScans)),
                        SizedBox(width: 12),
                        Expanded(
                            child: _device7StatCard(
                                'Auth Rate',
                                '${verifyRate.toStringAsFixed(1)}%',
                                Icons.security,
                                _scanStatusColor(verifyRate).withOpacity(0.8))),
                        SizedBox(width: 12),
                        Expanded(
                            child: _device7StatCard(
                                'Total Bottles',
                                totalBottles.toString(),
                                Icons.liquor,
                                Tone.auto(Colors.amber.shade300))),
                        SizedBox(width: 12),
                        Expanded(
                            child: _device7StatCard(
                                'Fridge Temp',
                                '${avgTemp.toStringAsFixed(1)}°C',
                                Icons.thermostat,
                                avgTemp <= 4
                                    ? Tone.auto(Colors.cyan.shade200)
                                    : avgTemp <= 8
                                        ? Tone.auto(Colors.orange.shade300)
                                        : Tone.auto(Colors.red.shade300))),
                      ]),
              ],
            ),
          ),
          SizedBox(height: spacing),

          // ── Temperature + Verification gauge row ──────────────────────────
          isMobile
              ? Column(children: [
                  _buildDevice7TempCard(avgTemp, minTemp, maxTemp),
                  SizedBox(height: spacing),
                  _buildDevice7VerificationCard(
                      verifyRate, verifiedScans, totalScans),
                ])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      child: _buildDevice7TempCard(avgTemp, minTemp, maxTemp)),
                  SizedBox(width: spacing),
                  Expanded(
                      child: _buildDevice7VerificationCard(
                          verifyRate, verifiedScans, totalScans)),
                ]),
          SizedBox(height: spacing),

          // ── Tray grid with bottle counts ──────────────────────────────────
          _buildDevice7TrayGrid(
              trayMap, isMobile, scansIn, scansOut, activeScans),
          SizedBox(height: spacing),

          // ── Charts ───────────────────────────────────────────────────────
          _buildChart('Daily Scan Activity (Total vs Verified)',
              _buildDevice7DailyScanChart()),
          SizedBox(height: spacing),

          _buildChart('Hourly Scan Activity', _buildDevice7HourlyChart()),
          SizedBox(height: spacing),

          _buildChart('Fridge Temperature Trend (Daily Avg)',
              _buildDevice7TempTrendChart()),
          SizedBox(height: spacing),

          _buildChart('Daily Bottle Activity (In / Out / Active)',
              _buildDevice7DailyBottleChart()),
          SizedBox(height: spacing),

          _buildChart('Tray Weight Overview (avg kg)',
              _buildDevice7TrayBarChart(trayMap)),
        ],
      ),
    );
  }

  Widget _device7ScansCard(int scansIn, int scansOut, int activeScans) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.document_scanner, color: Tone.fg(Colors.blue.shade300), size: 20),
            SizedBox(width: 10),
            Text("Today's Scans",
                style: GoogleFonts.inter(
                    color: Tone.fg(Colors.white),
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ]),
          SizedBox(height: 10),
          _scanRow('Total Scans (In)', scansIn, Tone.auto(Colors.green.shade300)),
          SizedBox(height: 6),
          _scanRow('Total Scans Out', scansOut, Tone.auto(Colors.red.shade300)),
          SizedBox(height: 6),
          _scanRow('Active (Inside)', activeScans, Tone.auto(Colors.amber.shade300)),
        ],
      ),
    );
  }

  Widget _scanRow(String label, int value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          SizedBox(width: 8),
          Text(label,
              style: GoogleFonts.inter(color: Tone.fg(Colors.white70), fontSize: 11)),
        ]),
        Text('$value',
            style: GoogleFonts.inter(
                color: color, fontSize: 16, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _device7StatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white).withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: GoogleFonts.inter(
                    color: Tone.fg(Colors.white),
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            Text(label,
                style: GoogleFonts.inter(color: Tone.fg(Colors.white70), fontSize: 11)),
          ]),
        ],
      ),
    );
  }

  Widget _buildDevice7TempCard(double avg, double min, double max) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Tone.bg(Colors.white),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Tone.bg(Colors.black).withOpacity(0.06),
                blurRadius: 8,
                offset: Offset(0, 2))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.thermostat, color: Tone.fg(Colors.blue.shade600), size: 18),
          SizedBox(width: 6),
          Text('Fridge Temperature',
              style:
                  GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
        ]),
        SizedBox(height: 12),
        Center(
          child: Text('${avg.toStringAsFixed(1)}°C',
              style: GoogleFonts.inter(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: avg <= 4
                      ? Tone.fg(Colors.blue.shade700)
                      : avg <= 8
                          ? Tone.fg(Colors.orange)
                          : Tone.fg(Colors.red))),
        ),
        SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          Column(children: [
            Text('${min.toStringAsFixed(1)}°C',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600, color: Tone.fg(Colors.blue.shade700))),
            Text('Min',
                style: GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey))),
          ]),
          Column(children: [
            Text('${max.toStringAsFixed(1)}°C',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600, color: Tone.fg(Colors.red.shade400))),
            Text('Max',
                style: GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey))),
          ]),
        ]),
      ]),
    );
  }

  Widget _buildDevice7VerificationCard(double rate, int verified, int total) {
    final color = rate >= 90
        ? Tone.auto(Colors.green)
        : rate >= 70
            ? Tone.auto(Colors.orange)
            : Tone.auto(Colors.red);
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Tone.bg(Colors.white),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Tone.bg(Colors.black).withOpacity(0.06),
                blurRadius: 8,
                offset: Offset(0, 2))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.verified_user, color: color, size: 18),
          SizedBox(width: 6),
          Text('QR Verification Rate',
              style:
                  GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
        ]),
        SizedBox(height: 12),
        Center(
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: 100,
              height: 100,
              child: CircularProgressIndicator(
                value: rate / 100,
                strokeWidth: 10,
                backgroundColor: Tone.bg(Colors.grey.shade200),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            Text('${rate.toStringAsFixed(0)}%',
                style: GoogleFonts.inter(
                    fontSize: 22, fontWeight: FontWeight.w700, color: color)),
          ]),
        ),
        SizedBox(height: 8),
        Center(
            child: Text('$verified / $total scans verified',
                style: GoogleFonts.inter(
                    fontSize: 12, color: Tone.fg(Colors.grey.shade600)))),
      ]),
    );
  }

  Widget _buildDevice7TrayGrid(Map<String, dynamic> trayMap, bool isMobile,
      int scansIn, int scansOut, int activeScans) {
    final trays = ['tray1', 'tray2', 'tray3', 'tray4'];
    final labels = ['Tray 1', 'Tray 2', 'Tray 3', 'Tray 4'];
    final colors = [
      Tone.auto(Colors.blue.shade400),
      Tone.auto(Colors.teal.shade400),
      Tone.auto(Colors.purple.shade400),
      Tone.auto(Colors.orange.shade400)
    ];

    List<Widget> cards = List.generate(trays.length, (i) {
      final t = Map<String, dynamic>.from(trayMap[trays[i]] as Map? ?? {});
      final avg = (t['avg'] as num?)?.toDouble() ?? 0.0;
      final min = (t['min'] as num?)?.toDouble() ?? 0.0;
      final max = (t['max'] as num?)?.toDouble() ?? 0.0;
      if (isPhoneLayout(context)) {
        return _phoneReadingCard(title: labels[i], value: '${avg.toStringAsFixed(3)} kg',
          icon: Icons.scale_outlined, color: colors[i],
          details: ['Average weight', 'Min: ${min.toStringAsFixed(2)}', 'Max: ${max.toStringAsFixed(2)}']);
      }
      return Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: Tone.bg(Colors.black).withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: Offset(0, 2))
            ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.scale, color: colors[i], size: 16),
            SizedBox(width: 6),
            Text(labels[i],
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600, fontSize: 13)),
          ]),
          SizedBox(height: 8),
          Text('${avg.toStringAsFixed(3)} kg',
              style: GoogleFonts.inter(
                  fontSize: 20, fontWeight: FontWeight.w700, color: colors[i])),
          Text('avg weight',
              style: GoogleFonts.inter(fontSize: 10, color: Tone.fg(Colors.grey))),
          SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('↓ ${min.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                    fontSize: 11, color: Tone.fg(Colors.blue.shade600))),
            Text('↑ ${max.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                    fontSize: 11, color: Tone.fg(Colors.red.shade400))),
          ]),
        ]),
      );
    });

    // Bottle summary card
    final bottleSummary = Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Tone.bg(Colors.black).withValues(alpha: 0.05),
              blurRadius: 6,
              offset: Offset(0, 2))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.liquor, color: Tone.fg(Colors.deepPurple), size: 18),
          SizedBox(width: 6),
          Text('Bottle Tracking',
              style:
                  GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
        ]),
        SizedBox(height: 12),
        MobileFormRow(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildBottleCountColumn(
                'Scanned In', scansIn, Tone.auto(Colors.green.shade600)),
            Container(width: isPhoneLayout(context) ? null : 1, height: isPhoneLayout(context) ? 1 : 40, color: Tone.bg(Colors.grey.shade200)),
            _buildBottleCountColumn(
                'Still Inside', activeScans, Tone.auto(Colors.amber.shade700)),
            Container(width: isPhoneLayout(context) ? null : 1, height: isPhoneLayout(context) ? 1 : 40, color: Tone.bg(Colors.grey.shade200)),
            _buildBottleCountColumn(
                'Scanned Out', scansOut, Tone.auto(Colors.red.shade400)),
          ],
        ),
      ]),
    );

    if (isPhoneLayout(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final card in cards) ...[card, const SizedBox(height: 8)],
        bottleSummary,
      ]);
    }
    if (isMobile) {
      return Column(children: [
        Row(children: [
          Expanded(child: cards[0]),
          SizedBox(width: 8),
          Expanded(child: cards[1])
        ]),
        SizedBox(height: 8),
        Row(children: [
          Expanded(child: cards[2]),
          SizedBox(width: 8),
          Expanded(child: cards[3])
        ]),
        SizedBox(height: 8),
        bottleSummary,
      ]);
    }
    return Column(children: [
      Row(
        children: List.generate(
            4,
            (i) => Expanded(
                  child: Padding(
                      padding: EdgeInsets.only(right: i < 3 ? 10 : 0),
                      child: cards[i]),
                )),
      ),
      SizedBox(height: 10),
      bottleSummary,
    ]);
  }

  Widget _buildBottleCountColumn(String label, int count, Color color) {
    return Column(children: [
      Text('$count',
          style: GoogleFonts.inter(
              fontSize: 24, fontWeight: FontWeight.w700, color: color)),
      SizedBox(height: 2),
      Text(label,
          style: GoogleFonts.inter(fontSize: 11, color: Tone.fg(Colors.grey.shade600))),
    ]);
  }

  Widget _buildDevice7DailyScanChart() {
    final data = device7AnalyticsData!.dailyData;
    if (data.isEmpty)
      return Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.bar_chart_outlined, size: 48, color: Tone.fg(Colors.grey.shade300)),
        const SizedBox(height: 8),
        Text('No scan data available',
            style: GoogleFonts.inter(color: Tone.fg(Colors.grey[500]), fontSize: 14)),
      ]));

    final maxScans = data
        .map((d) => (d['scans'] as num?)?.toDouble() ?? 0.0)
        .reduce((a, b) => a > b ? a : b);
    final yMax = (maxScans * 1.3).clamp(5.0, double.infinity);
    final hInterval = (yMax / 4).clamp(1.0, double.infinity);
    final labelInterval = data.length > 1
        ? (data.length / 5).ceilToDouble().clamp(1.0, double.infinity)
        : 1.0;

    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _buildLegendItem(Tone.auto(Colors.deepPurple), 'Total Scans'),
        const SizedBox(width: 20),
        _buildLegendItem(Tone.auto(Colors.green.shade600), 'Verified'),
      ]),
      const SizedBox(height: 8),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 16, top: 4),
          child: LineChart(LineChartData(
            minY: 0,
            maxY: yMax,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: hInterval,
              getDrawingHorizontalLine: (v) =>
                  FlLine(color: Tone.bg(Colors.grey.shade100), strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: labelInterval,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= data.length) return const SizedBox();
                  final d = data[idx]['date']?.toString() ?? '';
                  final parts = d.split('-');
                  return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          parts.length == 3 ? '${parts[2]}/${parts[1]}' : d,
                          style: GoogleFonts.inter(
                              fontSize: 9, color: Tone.fg(Colors.grey[500]))));
                },
              )),
              leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: hInterval,
                getTitlesWidget: (v, m) => Text('${v.toInt()}',
                    style: GoogleFonts.inter(
                        fontSize: 9, color: Tone.fg(Colors.grey[500]))),
              )),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => Tone.auto(Colors.blueGrey.shade800),
                getTooltipItems: (spots) => spots.map((spot) {
                  final d = data[spot.x.toInt()];
                  final isTotal = spot.barIndex == 0;
                  return LineTooltipItem(
                    isTotal ? '${d['date']}\n' : '',
                    GoogleFonts.inter(color: Tone.fg(Colors.white60), fontSize: 10),
                    children: [
                      TextSpan(
                        text: isTotal
                            ? 'Total: ${spot.y.toInt()} scans'
                            : 'Verified: ${spot.y.toInt()} scans',
                        style: TextStyle(
                            color: isTotal
                                ? Tone.fg(Colors.purple.shade200)
                                : Tone.fg(Colors.green.shade300),
                            fontWeight: FontWeight.w600,
                            fontSize: 11),
                      )
                    ],
                  );
                }).toList(),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: List.generate(
                    data.length,
                    (i) => FlSpot(i.toDouble(),
                        (data[i]['scans'] as num?)?.toDouble() ?? 0)),
                isCurved: true,
                curveSmoothness: 0.3,
                color: Tone.auto(Colors.deepPurple),
                barWidth: 2.5,
                dotData: FlDotData(
                  show: data.length <= 7,
                  getDotPainter: (s, p, b, i) => FlDotCirclePainter(
                      radius: 3, color: Tone.auto(Colors.deepPurple), strokeWidth: 0),
                ),
                shadow: Shadow(
                    color: Tone.auto(Colors.deepPurple).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2)),
                belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                        colors: [
                          Tone.auto(Colors.deepPurple).withValues(alpha: 0.18),
                          Tone.auto(Colors.deepPurple).withValues(alpha: 0.01)
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter)),
              ),
              LineChartBarData(
                spots: List.generate(
                    data.length,
                    (i) => FlSpot(i.toDouble(),
                        (data[i]['verified'] as num?)?.toDouble() ?? 0)),
                isCurved: true,
                curveSmoothness: 0.3,
                color: Tone.auto(Colors.green.shade600),
                barWidth: 2.5,
                dotData: FlDotData(
                  show: data.length <= 7,
                  getDotPainter: (s, p, b, i) => FlDotCirclePainter(
                      radius: 3, color: Tone.auto(Colors.green.shade600), strokeWidth: 0),
                ),
                shadow: Shadow(
                    color: Tone.auto(Colors.green).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2)),
                belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                        colors: [
                          Tone.auto(Colors.green).withValues(alpha: 0.12),
                          Tone.auto(Colors.green).withValues(alpha: 0.01)
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter)),
              ),
            ],
          )),
        ),
      ),
    ]);
  }

  Widget _buildDevice7DailyBottleChart() {
    final data = device7AnalyticsData!.dailyData;
    if (data.isEmpty)
      return Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.liquor_outlined, size: 48, color: Tone.fg(Colors.grey.shade300)),
        const SizedBox(height: 8),
        Text('No bottle data available',
            style: GoogleFonts.inter(color: Tone.fg(Colors.grey[500]), fontSize: 14)),
      ]));

    final allValues = data.expand((d) => [
          (d['scans_in'] as num?)?.toDouble() ?? 0.0,
          (d['scans_out'] as num?)?.toDouble() ?? 0.0,
          (d['active'] as num?)?.toDouble() ?? 0.0,
        ]);
    final maxVal =
        allValues.isEmpty ? 5.0 : allValues.reduce((a, b) => a > b ? a : b);
    final yMax = (maxVal * 1.3).clamp(3.0, double.infinity);
    final hInterval = (yMax / 4).clamp(1.0, double.infinity);
    final labelInterval = data.length > 1
        ? (data.length / 5).ceilToDouble().clamp(1.0, double.infinity)
        : 1.0;

    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _buildLegendItem(Tone.auto(Colors.green.shade500), 'Scanned In'),
        const SizedBox(width: 16),
        _buildLegendItem(Tone.auto(Colors.red.shade400), 'Scanned Out'),
        const SizedBox(width: 16),
        _buildLegendItem(Tone.auto(Colors.amber.shade700), 'Active (Inside)'),
      ]),
      const SizedBox(height: 8),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 16, top: 4),
          child: LineChart(LineChartData(
            minY: 0,
            maxY: yMax,
            gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: hInterval,
                getDrawingHorizontalLine: (v) =>
                    FlLine(color: Tone.bg(Colors.grey.shade100), strokeWidth: 1)),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: labelInterval,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= data.length) return const SizedBox();
                  final d = data[idx]['date']?.toString() ?? '';
                  final parts = d.split('-');
                  return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          parts.length == 3 ? '${parts[2]}/${parts[1]}' : d,
                          style: GoogleFonts.inter(
                              fontSize: 9, color: Tone.fg(Colors.grey[500]))));
                },
              )),
              leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: hInterval,
                getTitlesWidget: (v, m) => Text('${v.toInt()}',
                    style: GoogleFonts.inter(
                        fontSize: 9, color: Tone.fg(Colors.grey[500]))),
              )),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => Tone.auto(Colors.blueGrey.shade800),
                getTooltipItems: (spots) => spots.map((spot) {
                  final d = data[spot.x.toInt()];
                  final labels = [
                    'In: ${spot.y.toInt()} bottles',
                    'Out: ${spot.y.toInt()} bottles',
                    'Active: ${spot.y.toInt()} bottles'
                  ];
                  final colors = [
                    Tone.auto(Colors.green.shade300),
                    Tone.auto(Colors.red.shade300),
                    Tone.auto(Colors.amber.shade300)
                  ];
                  return LineTooltipItem(
                    spot.barIndex == 0 ? '${d['date']}\n' : '',
                    GoogleFonts.inter(color: Tone.fg(Colors.white60), fontSize: 10),
                    children: [
                      TextSpan(
                        text: labels[spot.barIndex],
                        style: TextStyle(
                            color: colors[spot.barIndex],
                            fontWeight: FontWeight.w600,
                            fontSize: 11),
                      )
                    ],
                  );
                }).toList(),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: List.generate(
                    data.length,
                    (i) => FlSpot(i.toDouble(),
                        (data[i]['scans_in'] as num?)?.toDouble() ?? 0)),
                isCurved: true,
                curveSmoothness: 0.3,
                color: Tone.auto(Colors.green.shade500),
                barWidth: 2.5,
                dotData: FlDotData(
                    show: data.length <= 7,
                    getDotPainter: (s, p, b, i) => FlDotCirclePainter(
                        radius: 3,
                        color: Tone.auto(Colors.green.shade500),
                        strokeWidth: 0)),
                belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                        colors: [
                          Tone.auto(Colors.green).withValues(alpha: 0.15),
                          Tone.auto(Colors.green).withValues(alpha: 0.01)
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter)),
              ),
              LineChartBarData(
                spots: List.generate(
                    data.length,
                    (i) => FlSpot(i.toDouble(),
                        (data[i]['scans_out'] as num?)?.toDouble() ?? 0)),
                isCurved: true,
                curveSmoothness: 0.3,
                color: Tone.auto(Colors.red.shade400),
                barWidth: 2.5,
                dotData: FlDotData(
                    show: data.length <= 7,
                    getDotPainter: (s, p, b, i) => FlDotCirclePainter(
                        radius: 3, color: Tone.auto(Colors.red.shade400), strokeWidth: 0)),
              ),
              LineChartBarData(
                spots: List.generate(
                    data.length,
                    (i) => FlSpot(i.toDouble(),
                        (data[i]['active'] as num?)?.toDouble() ?? 0)),
                isCurved: true,
                curveSmoothness: 0.3,
                color: Tone.auto(Colors.amber.shade700),
                barWidth: 2.5,
                dashArray: [6, 3],
                dotData: FlDotData(
                    show: data.length <= 7,
                    getDotPainter: (s, p, b, i) => FlDotCirclePainter(
                        radius: 3,
                        color: Tone.auto(Colors.amber.shade700),
                        strokeWidth: 0)),
                belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                        colors: [
                          Tone.auto(Colors.amber).withValues(alpha: 0.12),
                          Tone.auto(Colors.amber).withValues(alpha: 0.01)
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter)),
              ),
            ],
          )),
        ),
      ),
    ]);
  }

  Widget _buildDevice7TrayBarChart(Map<String, dynamic> trayMap) {
    final trays = ['tray1', 'tray2', 'tray3', 'tray4'];
    final labels = ['Tray 1', 'Tray 2', 'Tray 3', 'Tray 4'];
    final colors = [
      Tone.auto(Colors.blue.shade400),
      Tone.auto(Colors.teal.shade400),
      Tone.auto(Colors.purple.shade400),
      Tone.auto(Colors.orange.shade400)
    ];

    final avgs = trays.map((t) {
      final d = Map<String, dynamic>.from(trayMap[t] as Map? ?? {});
      return (d['avg'] as num?)?.toDouble() ?? 0.0;
    }).toList();
    final maxAvg = avgs.isEmpty ? 1.0 : avgs.reduce((a, b) => a > b ? a : b);
    final yMax = (maxAvg * 1.3).clamp(0.1, double.infinity);

    return Column(children: [
      Wrap(
        spacing: 16,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        children:
            List.generate(4, (i) => _buildLegendItem(colors[i], labels[i])),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 16, top: 4),
          child: BarChart(BarChartData(
            alignment: BarChartAlignment.spaceAround,
            minY: 0,
            maxY: yMax,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => Tone.auto(Colors.blueGrey.shade800),
                getTooltipItem: (group, gi, rod, ri) {
                  final t = Map<String, dynamic>.from(
                      trayMap[trays[gi]] as Map? ?? {});
                  final avg = (t['avg'] as num?)?.toDouble() ?? 0.0;
                  final mn = (t['min'] as num?)?.toDouble() ?? 0.0;
                  final mx = (t['max'] as num?)?.toDouble() ?? 0.0;
                  return BarTooltipItem(
                    '${labels[gi]}\n',
                    GoogleFonts.inter(color: Tone.fg(Colors.white60), fontSize: 10),
                    children: [
                      TextSpan(
                          text: 'Avg: ${avg.toStringAsFixed(3)} kg\n',
                          style: TextStyle(
                              color: colors[gi].withValues(alpha: 0.9),
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      TextSpan(
                          text:
                              'Min: ${mn.toStringAsFixed(3)} kg   Max: ${mx.toStringAsFixed(3)} kg',
                          style:
                              TextStyle(color: Tone.fg(Colors.white54), fontSize: 10)),
                    ],
                  );
                },
              ),
            ),
            gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: yMax / 4,
                getDrawingHorizontalLine: (v) =>
                    FlLine(color: Tone.bg(Colors.grey.shade100), strokeWidth: 1)),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= labels.length) return const SizedBox();
                  return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(labels[idx].replaceAll('Tray ', 'T'),
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: colors[idx])));
                },
              )),
              leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                interval: yMax / 4,
                getTitlesWidget: (v, m) => Text('${v.toStringAsFixed(2)} kg',
                    style: GoogleFonts.inter(
                        fontSize: 9, color: Tone.fg(Colors.grey[500]))),
              )),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            barGroups: List.generate(4, (i) {
              return BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: avgs[i],
                  color: colors[i],
                  width: 48,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(8)),
                  backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: yMax,
                      color: colors[i].withValues(alpha: 0.06)),
                ),
              ]);
            }),
          )),
        ),
      ),
    ]);
  }

  Widget _buildDevice7HourlyChart() {
    final data = device7AnalyticsData!.hourlyActivity;
    if (data.isEmpty)
      return Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.access_time_outlined, size: 48, color: Tone.fg(Colors.grey.shade300)),
        const SizedBox(height: 8),
        Text('No hourly data available',
            style: GoogleFonts.inter(color: Tone.fg(Colors.grey[500]), fontSize: 14)),
      ]));

    String formatHour(String h) {
      try {
        final dt = DateTime.parse(h);
        return '${dt.hour.toString().padLeft(2, '0')}h';
      } catch (_) {
        return h.length >= 13 ? h.substring(11, 13) : h;
      }
    }

    final maxScans = data
        .map((d) => (d['scans'] as num?)?.toDouble() ?? 0.0)
        .reduce((a, b) => a > b ? a : b);
    final yMax = (maxScans * 1.3).clamp(2.0, double.infinity);
    final labelInterval =
        data.length > 12 ? (data.length / 6).ceilToDouble() : 1.0;
    final barWidth = (220.0 / data.length.clamp(1, 30)).clamp(3.0, 18.0);

    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _buildLegendItem(Tone.auto(Colors.indigo.shade400), 'Total Scans'),
        const SizedBox(width: 20),
        _buildLegendItem(Tone.auto(Colors.green.shade500), 'Verified'),
      ]),
      const SizedBox(height: 8),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 16, top: 4),
          child: BarChart(BarChartData(
            alignment: BarChartAlignment.spaceAround,
            minY: 0,
            maxY: yMax,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => Tone.auto(Colors.blueGrey.shade800),
                getTooltipItem: (group, gi, rod, ri) {
                  final d = data[gi];
                  final scans = d['scans'] ?? 0;
                  final verified = d['verified'] ?? 0;
                  return BarTooltipItem(
                    '${formatHour(d['hour']?.toString() ?? '')}\n',
                    GoogleFonts.inter(color: Tone.fg(Colors.white60), fontSize: 10),
                    children: [
                      TextSpan(
                          text: ri == 0
                              ? 'Total: $scans scans'
                              : 'Verified: $verified',
                          style: TextStyle(
                              color: ri == 0
                                  ? Tone.fg(Colors.indigo.shade200)
                                  : Tone.fg(Colors.green.shade300),
                              fontWeight: FontWeight.w600,
                              fontSize: 11)),
                    ],
                  );
                },
              ),
            ),
            gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: yMax / 4,
                getDrawingHorizontalLine: (v) =>
                    FlLine(color: Tone.bg(Colors.grey.shade100), strokeWidth: 1)),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: labelInterval,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= data.length) return const SizedBox();
                  return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          formatHour(data[idx]['hour']?.toString() ?? ''),
                          style: GoogleFonts.inter(
                              fontSize: 9, color: Tone.fg(Colors.grey[500]))));
                },
              )),
              leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: yMax / 4,
                getTitlesWidget: (v, m) => Text('${v.toInt()}',
                    style: GoogleFonts.inter(
                        fontSize: 9, color: Tone.fg(Colors.grey[500]))),
              )),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            barGroups: List.generate(data.length, (i) {
              final scans = (data[i]['scans'] as num?)?.toDouble() ?? 0.0;
              final verified = (data[i]['verified'] as num?)?.toDouble() ?? 0.0;
              return BarChartGroupData(x: i, barsSpace: 2, barRods: [
                BarChartRodData(
                  toY: scans,
                  gradient: LinearGradient(
                      colors: [Tone.auto(Colors.indigo.shade400), Tone.auto(Colors.indigo.shade200)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter),
                  width: barWidth,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(3)),
                ),
                BarChartRodData(
                  toY: verified,
                  gradient: LinearGradient(
                      colors: [Tone.auto(Colors.green.shade400), Tone.auto(Colors.green.shade200)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter),
                  width: barWidth,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(3)),
                ),
              ]);
            }),
          )),
        ),
      ),
    ]);
  }

  Widget _buildDevice7TempTrendChart() {
    final raw = device7AnalyticsData!.dailyData;
    final data =
        raw.where((d) => (d['avg_temp'] as num?)?.toDouble() != null).toList();
    if (data.isEmpty)
      return Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.thermostat_outlined, size: 48, color: Tone.fg(Colors.grey.shade300)),
        const SizedBox(height: 8),
        Text('No temperature data',
            style: GoogleFonts.inter(color: Tone.fg(Colors.grey[500]), fontSize: 14)),
      ]));

    final temps =
        data.map((d) => (d['avg_temp'] as num?)?.toDouble() ?? 0.0).toList();
    final minT = temps.reduce((a, b) => a < b ? a : b);
    final maxT = temps.reduce((a, b) => a > b ? a : b);
    final yMin = (minT - 2.0).clamp(-20.0, 100.0);
    final yMax = (maxT + 2.0).clamp(yMin + 4.0, 100.0);
    final hInterval = ((yMax - yMin) / 4).clamp(0.5, double.infinity);
    final labelInterval = data.length > 1
        ? (data.length / 5).ceilToDouble().clamp(1.0, double.infinity)
        : 1.0;

    Color tempColor(double t) {
      if (t <= 4) return Tone.auto(Colors.blue.shade500);
      if (t <= 8) return Tone.auto(Colors.orange.shade500);
      return Tone.auto(Colors.red.shade500);
    }

    return Column(children: [
      Wrap(
          spacing: 12,
          runSpacing: 4,
          alignment: WrapAlignment.center,
          children: [
            _buildLegendItem(Tone.auto(Colors.blue.shade500), '≤ 4°C Optimal'),
            _buildLegendItem(Tone.auto(Colors.orange.shade500), '4–8°C Warning'),
            _buildLegendItem(Tone.auto(Colors.red.shade500), '> 8°C Critical'),
          ]),
      const SizedBox(height: 8),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 16, top: 4),
          child: LineChart(LineChartData(
            minY: yMin,
            maxY: yMax,
            gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: hInterval,
                getDrawingHorizontalLine: (v) =>
                    FlLine(color: Tone.bg(Colors.grey.shade100), strokeWidth: 1)),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: labelInterval,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= data.length) return const SizedBox();
                  final d = data[idx]['date']?.toString() ?? '';
                  final parts = d.split('-');
                  return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          parts.length == 3 ? '${parts[2]}/${parts[1]}' : d,
                          style: GoogleFonts.inter(
                              fontSize: 9, color: Tone.fg(Colors.grey[500]))));
                },
              )),
              leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: hInterval,
                getTitlesWidget: (v, m) => Text('${v.toStringAsFixed(1)}°C',
                    style: GoogleFonts.inter(
                        fontSize: 9, color: Tone.fg(Colors.grey[500]))),
              )),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => Tone.auto(Colors.blueGrey.shade800),
                getTooltipItems: (spots) => spots.map((spot) {
                  final d = data[spot.x.toInt()];
                  final color = tempColor(spot.y);
                  return LineTooltipItem(
                    '${d['date']}\n',
                    GoogleFonts.inter(color: Tone.fg(Colors.white60), fontSize: 10),
                    children: [
                      TextSpan(
                        text: '${spot.y.toStringAsFixed(1)}°C avg fridge temp',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: 11),
                      )
                    ],
                  );
                }).toList(),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: List.generate(
                    data.length, (i) => FlSpot(i.toDouble(), temps[i])),
                isCurved: true,
                curveSmoothness: 0.3,
                barWidth: 2.5,
                color: Tone.auto(Colors.cyan.shade500),
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, pct, bar, i) => FlDotCirclePainter(
                    radius: 4,
                    color: tempColor(spot.y),
                    strokeWidth: 1.5,
                    strokeColor: Tone.bg(Colors.white),
                  ),
                ),
                shadow: Shadow(
                    color: Tone.auto(Colors.cyan).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2)),
                belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                        colors: [
                          Tone.auto(Colors.cyan).withValues(alpha: 0.15),
                          Tone.auto(Colors.cyan).withValues(alpha: 0.01)
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter)),
              ),
            ],
          )),
        ),
      ),
    ]);
  }

  // Device 1 Dashboard (Original refrigeration unit dashboard)
  Widget _buildDevice1Dashboard() {
    if (isPhoneLayout(context)) {
      Widget chartPanel(String title, Widget chart) => GPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: gasTitle(context)),
                  const SizedBox(height: 16),
                  chart,
                ]),
          );
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _buildRealTimeInsightsCards(),
          const SizedBox(height: 12),
          _buildEnhancedAnalyticsCards(),
          const SizedBox(height: 12),
          _buildPeakPerformanceCard(),
          _buildTemperatureChart(),
          _buildTemperatureStabilityChart(),
          _buildPowerConsumptionChart(),
          _buildPhaseBalanceChart(),
          _buildCompressorChart(),
          _buildEfficiencyChart(),
          _buildDoorAnalyticsChart(),
          chartPanel('Ice detection', _buildIceAnalyticsChart()),
          const SizedBox(height: 12),
          chartPanel('Maintenance alerts', _buildMaintenanceChart()),
          const SizedBox(height: 12),
          chartPanel('Pressure analytics', _buildPressureChart()),
          const SizedBox(height: 12),
          _buildCorrelationsChart(),
          chartPanel('Daily summary', _buildDailySummaryChart()),
        ]),
      );
    }

    final isMobile = _isMobile(context);
    final padding = isMobile ? 12.0 : 16.0;
    final spacing = isMobile ? 8.0 : 12.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        children: [
          // Real-time Insights Summary Cards
          _buildRealTimeInsightsCards(),
          SizedBox(height: spacing),

          // Enhanced Analytics Section
          _buildEnhancedAnalyticsCards(),
          SizedBox(height: spacing),

          // Peak Performance Summary Card
          _buildPeakPerformanceCard(),
          SizedBox(height: spacing),

          // Temperature Analytics Row
          Row(
            children: [
              Expanded(
                child:
                    _buildChart('Temperature Trends', _buildTemperatureChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),
          Row(
            children: [
              Expanded(
                child: _buildChart2(
                    'Temperature Stability', _buildTemperatureStabilityChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),

          // Power Analytics Row
          Row(
            children: [
              Expanded(
                child: _buildChart(
                    'Power Consumption', _buildPowerConsumptionChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),
          Row(
            children: [
              Expanded(
                child: _buildChart('Phase Balance', _buildPhaseBalanceChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),

          // Compressor Analytics Row
          Row(
            children: [
              Expanded(
                child: _buildChart(
                    'Compressor Performance', _buildCompressorChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),
          Row(
            children: [
              Expanded(
                child:
                    _buildChart('Energy Efficiency', _buildEfficiencyChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),

          // Door and Ice Analytics Row
          Row(
            children: [
              Expanded(
                child: _buildChart('Door Status', _buildDoorAnalyticsChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),
          Row(
            children: [
              Expanded(
                child: _buildChart('Ice Detection', _buildIceAnalyticsChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),

          // Maintenance and Pressure Row
          Row(
            children: [
              Expanded(
                child:
                    _buildChart('Maintenance Alerts', _buildMaintenanceChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),
          Row(
            children: [
              Expanded(
                child: _buildChart('Pressure Analytics', _buildPressureChart()),
              ),
            ],
          ),
          SizedBox(height: spacing),

          // Operational Cycles and Correlations Row
          Row(
            children: [
              Expanded(
                child: _buildChart('Correlations', _buildCorrelationsChart()),
              ),
            ],
          ),

          SizedBox(height: spacing),

          // Daily Summary
          _buildChart('Daily Summary', _buildDailySummaryChart()),
        ],
      ),
    );
  }

  Widget _buildDoorAnalysisCard() {
    final doorData = analyticsData!.doorAnalytics;
    final operationalData = analyticsData!.operationalCyclesAnalytics;
    final isMobile = _isMobile(context);

    // Calculate total door open time and statistics
    double totalDoorOpenTime = 0;
    double longestDoorOpenTime = 0;
    String longestDoorOpenTimestamp = '';

    // Calculate from operational data if available
    if (operationalData.avgDoorOpenDurationSeconds.isNotEmpty) {
      for (int i = 0;
          i < doorData.doorOpenCount.length &&
              i < operationalData.avgDoorOpenDurationSeconds.length;
          i++) {
        double sessionTime = (doorData.doorOpenCount[i] *
                operationalData.avgDoorOpenDurationSeconds[i]) /
            60; // Convert to minutes
        totalDoorOpenTime += sessionTime;

        if (operationalData.avgDoorOpenDurationSeconds[i] >
            longestDoorOpenTime) {
          longestDoorOpenTime = operationalData.avgDoorOpenDurationSeconds[i];
          if (i < doorData.labels.length) {
            longestDoorOpenTimestamp = doorData.labels[i];
          }
        }
      }
    }

    // Calculate door stability (based on variance of open percentages)
    double avgOpenPercentage = doorData.doorOpenPercentage.isNotEmpty
        ? doorData.doorOpenPercentage.reduce((a, b) => a + b) /
            doorData.doorOpenPercentage.length
        : 0;

    double variance = 0;
    if (doorData.doorOpenPercentage.length > 1) {
      for (double percentage in doorData.doorOpenPercentage) {
        variance +=
            (percentage - avgOpenPercentage) * (percentage - avgOpenPercentage);
      }
      variance = variance / doorData.doorOpenPercentage.length;
    }

    String stabilityStatus = variance < 5
        ? 'Stable'
        : variance < 15
            ? 'Moderate'
            : 'Unstable';

    bool isUnstable = variance >= 15;
    bool hasLongOpenings = longestDoorOpenTime > 300; // 5 minutes

    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (isUnstable || hasLongOpenings)
              ? Tone.bg(const Color(0xFFEF4444))
              : Tone.bg(const Color(0xFFF1F5F9)),
          width: (isUnstable || hasLongOpenings) ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (isUnstable || hasLongOpenings)
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.door_front_door_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Door Analysis',
                    style: GoogleFonts.inter(
                      fontSize: isMobile ? 14 : 16,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(const Color(0xFF0F172A)),
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isUnstable
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFF64748B)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    stabilityStatus.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.white),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Main door metrics - First row
            SizedBox(
              width: double.infinity,
              child: isMobile
                  ? Column(
                      children: [
                        _buildMetricCard(
                          'Total Opens',
                          '${doorData.doorOpenCount.fold(0, (sum, count) => sum + count)}',
                          'Avg: ${(doorData.doorOpenCount.fold(0, (sum, count) => sum + count) / doorData.doorOpenCount.length).toStringAsFixed(1)}/period',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'Total Closes',
                          '${doorData.doorClosedCount.fold(0, (sum, count) => sum + count)}',
                          'Avg: ${(doorData.doorClosedCount.fold(0, (sum, count) => sum + count) / doorData.doorClosedCount.length).toStringAsFixed(1)}/period',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'Total Open Time',
                          totalDoorOpenTime > 60
                              ? '${(totalDoorOpenTime / 60).toStringAsFixed(1)} hours'
                              : '${totalDoorOpenTime.toStringAsFixed(1)} minutes',
                          'Avg: ${avgOpenPercentage.toStringAsFixed(1)}% open',
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        _buildMetricCard(
                          'Total Opens',
                          '${doorData.doorOpenCount.fold(0, (sum, count) => sum + count)}',
                          'Avg: ${(doorData.doorOpenCount.fold(0, (sum, count) => sum + count) / doorData.doorOpenCount.length).toStringAsFixed(1)}/period',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'Total Closes',
                          '${doorData.doorClosedCount.fold(0, (sum, count) => sum + count)}',
                          'Avg: ${(doorData.doorClosedCount.fold(0, (sum, count) => sum + count) / doorData.doorClosedCount.length).toStringAsFixed(1)}/period',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'Total Open Time',
                          totalDoorOpenTime > 60
                              ? '${(totalDoorOpenTime / 60).toStringAsFixed(1)} hours'
                              : '${totalDoorOpenTime.toStringAsFixed(1)} minutes',
                          'Avg: ${avgOpenPercentage.toStringAsFixed(1)}% open',
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),

            // Second row
            isMobile
                ? _buildMetricCard(
                    'Longest Opening',
                    '${(longestDoorOpenTime / 60).toStringAsFixed(1)} minutes',
                    'Time: ${_formatTimestamp(longestDoorOpenTimestamp)}',
                  )
                : Row(
                    children: [
                      _buildMetricCard(
                        'Longest Opening',
                        '${(longestDoorOpenTime / 60).toStringAsFixed(1)} minutes',
                        'Time: ${_formatTimestamp(longestDoorOpenTimestamp)}',
                      ),
                      const SizedBox(width: 12),
                      // Add some padding to balance the row
                      Expanded(child: Container()),
                      Expanded(child: Container()),
                    ],
                  ),
            const SizedBox(height: 16),

            // Stability analysis
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isUnstable
                    ? Tone.bg(const Color(0xFFFEF2F2))
                    : Tone.bg(const Color(0xFFFAFAFA)),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isUnstable
                      ? Tone.bg(const Color(0xFFEF4444))
                      : Tone.bg(const Color(0xFFE2E8F0)),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.analytics_rounded,
                    color: isUnstable
                        ? Tone.fg(const Color(0xFFEF4444))
                        : Tone.fg(const Color(0xFF64748B)),
                    size: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stability Analysis (${variance.toStringAsFixed(1)}% variance)',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getDoorStabilityDescription(
                              stabilityStatus, variance),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Tone.fg(const Color(0xFF0F172A)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedAnalyticsCards() {
    final enhanced = analyticsData!.enhancedCompressorAnalytics;

    return Column(
      children: [
        // Temperature Details Card
        _buildTemperatureDetailsCard(),
        const SizedBox(height: 12),

        // Pressure Details Card
        _buildPressureDetailsCard(),
        const SizedBox(height: 12),

        // Compressor Details Card
        _buildCompressorDetailsCard(),
        const SizedBox(height: 12),

        // Door Analysis Card
        _buildDoorAnalysisCard(),
        const SizedBox(height: 12),

        // Enhanced Overview Card
        _buildEnhancedCompressorDetailsCard(),
      ],
    );
  }

  Widget _buildEnhancedCompressorDetailsCard() {
    final enhanced = analyticsData!.enhancedCompressorAnalytics;
    final tempAnalytics = analyticsData!.enhancedTemperatureAnalytics;
    final pressureAnalytics = analyticsData!.enhancedPressureAnalytics;
    final isMobile = _isMobile(context);

    // Check for any critical conditions
    bool hasCriticalCondition = enhanced.statistics.dutyCyclePercentage > 80 ||
        enhanced.currentStatus.currentTotalAmps > 30 ||
        tempAnalytics.avgTemperature > 8 ||
        pressureAnalytics.avgPressureDifferential > 50;

    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasCriticalCondition
              ? Tone.bg(const Color(0xFFEF4444))
              : Tone.bg(const Color(0xFFF1F5F9)),
          width: hasCriticalCondition ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hasCriticalCondition
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.analytics_outlined,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Enhanced Analytics Overview',
                    style: GoogleFonts.inter(
                      fontSize: isMobile ? 14 : 16,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(const Color(0xFF0F172A)),
                    ),
                  ),
                ),
                if (hasCriticalCondition)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Tone.bg(const Color(0xFFEF4444)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'CRITICAL',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Compressor Status Row
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: enhanced.currentStatus.isRunning
                    ? Tone.bg(const Color(0xFFFAFAFA))
                    : Tone.bg(const Color(0xFFFAFAFA)),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: enhanced.currentStatus.isRunning
                          ? Tone.bg(const Color(0xFF10B981))
                          : Tone.bg(const Color(0xFF6B7280)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Compressor Status',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                        Text(
                          enhanced.currentStatus.isRunning
                              ? "Currently Running"
                              : "Currently Stopped",
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Tone.fg(const Color(0xFF0F172A)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${enhanced.currentStatus.currentTotalAmps.toStringAsFixed(1)}A Total',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Tone.fg(const Color(0xFF64748B)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Statistics Grid
            SizedBox(
              width: double.infinity,
              child: isMobile
                  ? Column(
                      children: [
                        _buildMetricCard(
                          'Duty Cycle',
                          '${enhanced.statistics.dutyCyclePercentage.toStringAsFixed(1)}%',
                          '${enhanced.statistics.totalStartCycles} cycles',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'Avg Air Temperature',
                          '${tempAnalytics.avgAirTemperature.toStringAsFixed(1)}°C',
                          '±${tempAnalytics.temperatureVariance.toStringAsFixed(1)}',
                        ),
                        const SizedBox(height: 12),
                        _buildMetricCard(
                          'Avg Pressure',
                          '${pressureAnalytics.avgPressureDifferential.toStringAsFixed(1)} PSI',
                          'Differential',
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        _buildMetricCard(
                          'Duty Cycle',
                          '${enhanced.statistics.dutyCyclePercentage.toStringAsFixed(1)}%',
                          '${enhanced.statistics.totalStartCycles} cycles',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'Avg Air Temperature',
                          '${tempAnalytics.avgAirTemperature.toStringAsFixed(1)}°C',
                          '±${tempAnalytics.temperatureVariance.toStringAsFixed(1)}',
                        ),
                        const SizedBox(width: 12),
                        _buildMetricCard(
                          'Avg Pressure',
                          '${pressureAnalytics.avgPressureDifferential.toStringAsFixed(1)} PSI',
                          'Differential',
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _getDoorStabilityDescription(String status, double variance) {
    switch (status) {
      case 'Stable':
        return 'Door usage patterns are consistent with low variance. This indicates predictable usage patterns.';
      case 'Moderate':
        return 'Door usage shows moderate variation. Some fluctuation in usage patterns observed.';
      case 'Unstable':
        return 'Door usage is highly variable. Consider investigating usage patterns or potential issues.';
      default:
        return 'Door usage analysis unavailable.';
    }
  }

  Widget _buildRealTimeInsightsCards() {
    final insights = analyticsData!.realTimeInsights;
    final isMobile = _isMobile(context);

    // Check for any critical issues
    bool hasCriticalIssue =
        insights.maintenanceUrgency.urgencyLevel.toLowerCase() == 'critical' ||
            insights.deviceHealthScore.overallScore < 50 ||
            insights.efficiencyRating.efficiencyScore < 40;

    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasCriticalIssue
              ? Tone.bg(const Color(0xFFEF4444))
              : Tone.bg(const Color(0xFFF1F5F9)),
          width: hasCriticalIssue ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hasCriticalIssue
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.insights_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Real-Time Device Insights',
                    style: GoogleFonts.inter(
                      fontSize: isMobile ? 14 : 16,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(const Color(0xFF0F172A)),
                    ),
                  ),
                ),
                if (hasCriticalIssue)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Tone.bg(const Color(0xFFEF4444)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'CRITICAL',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Insights metrics
            SizedBox(
              width: double.infinity,
              child: isMobile
                  ? Column(
                      children: [
                        _buildInsightMetricCard(
                          'Health Score',
                          '${insights.deviceHealthScore.overallScore.toStringAsFixed(0)}/100',
                          insights.deviceHealthScore.healthGrade,
                          Icons.favorite_rounded,
                          _isHealthCritical(
                              insights.deviceHealthScore.healthGrade),
                        ),
                        const SizedBox(height: 12),
                        _buildInsightMetricCard(
                          'Efficiency',
                          '${insights.efficiencyRating.efficiencyScore.toStringAsFixed(0)}/100',
                          insights.efficiencyRating.efficiencyGrade,
                          Icons.eco_rounded,
                          _isEfficiencyCritical(
                              insights.efficiencyRating.efficiencyGrade),
                        ),
                        const SizedBox(height: 12),
                        _buildInsightMetricCard(
                          'Maintenance',
                          '${insights.maintenanceUrgency.totalAlerts} alerts',
                          insights.maintenanceUrgency.urgencyLevel,
                          Icons.build_rounded,
                          _isMaintenanceCritical(
                              insights.maintenanceUrgency.urgencyLevel),
                        ),
                        const SizedBox(height: 12),
                        _buildInsightMetricCard(
                          'Annual Cost',
                          'R${insights.energyCostEstimate.annualCostUsd.toStringAsFixed(0)}',
                          'Estimated',
                          Icons.attach_money_rounded,
                          false,
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        _buildInsightMetricCard(
                          'Health Score',
                          '${insights.deviceHealthScore.overallScore.toStringAsFixed(0)}/100',
                          insights.deviceHealthScore.healthGrade,
                          Icons.favorite_rounded,
                          _isHealthCritical(
                              insights.deviceHealthScore.healthGrade),
                        ),
                        const SizedBox(width: 12),
                        _buildInsightMetricCard(
                          'Efficiency',
                          '${insights.efficiencyRating.efficiencyScore.toStringAsFixed(0)}/100',
                          insights.efficiencyRating.efficiencyGrade,
                          Icons.eco_rounded,
                          _isEfficiencyCritical(
                              insights.efficiencyRating.efficiencyGrade),
                        ),
                        const SizedBox(width: 12),
                        _buildInsightMetricCard(
                          'Maintenance',
                          '${insights.maintenanceUrgency.totalAlerts} alerts',
                          insights.maintenanceUrgency.urgencyLevel,
                          Icons.build_rounded,
                          _isMaintenanceCritical(
                              insights.maintenanceUrgency.urgencyLevel),
                        ),
                        const SizedBox(width: 12),
                        _buildInsightMetricCard(
                          'Annual Cost',
                          'R${insights.energyCostEstimate.annualCostUsd.toStringAsFixed(0)}',
                          'Estimated',
                          Icons.attach_money_rounded,
                          false,
                        ),
                      ],
                    ),
            ),

            // Recommendation section
            if (insights.maintenanceUrgency.recommendedAction.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _isMaintenanceCritical(
                          insights.maintenanceUrgency.urgencyLevel)
                      ? Tone.bg(const Color(0xFFFEF2F2))
                      : Tone.bg(const Color(0xFFFAFAFA)),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isMaintenanceCritical(
                            insights.maintenanceUrgency.urgencyLevel)
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFFE2E8F0)),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: _isMaintenanceCritical(
                              insights.maintenanceUrgency.urgencyLevel)
                          ? Tone.fg(const Color(0xFFEF4444))
                          : Tone.fg(const Color(0xFF64748B)),
                      size: 18,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recommended Action',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Tone.fg(const Color(0xFF64748B)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            insights.maintenanceUrgency.recommendedAction,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Tone.fg(const Color(0xFF0F172A)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInsightMetricCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    bool isError,
  ) {
    final isMobile = _isMobile(context);

    final cardContent = Container(
      width: isMobile ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isError ? Tone.bg(const Color(0xFFFEF2F2)) : Tone.bg(const Color(0xFFFAFAFA)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError ? Tone.bg(const Color(0xFFEF4444)) : Tone.bg(const Color(0xFFE2E8F0)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color:
                  isError ? Tone.bg(const Color(0xFFEF4444)) : Tone.bg(const Color(0xFF1E293B)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: Tone.fg(Colors.white),
              size: 16,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Tone.fg(const Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Tone.fg(const Color(0xFF64748B)),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color:
                  isError ? Tone.bg(const Color(0xFFEF4444)) : Tone.bg(const Color(0xFF64748B)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 9,
                color: Tone.fg(Colors.white),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    return isMobile ? cardContent : Expanded(child: cardContent);
  }

  bool _isHealthCritical(String grade) {
    return grade.toUpperCase() == 'D' || grade.toUpperCase() == 'F';
  }

  bool _isEfficiencyCritical(String grade) {
    return grade.toLowerCase() == 'poor' || grade.toLowerCase() == 'critical';
  }

  bool _isMaintenanceCritical(String level) {
    return level.toLowerCase() == 'critical' || level.toLowerCase() == 'high';
  }

  Widget _buildOperationalCyclesChart() {
    final data = analyticsData!.operationalCyclesAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.bar_chart_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Operational Cycles',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            isPhoneLayout(context)
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                        _buildLegendItem(
                            Tone.auto(const Color(0xFF64748B)), 'Compressor Starts'),
                        _buildLegendItem(Tone.auto(const Color(0xFF94A3B8)), 'Door Opens'),
                      ])
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(
                          Tone.auto(const Color(0xFF64748B)), 'Compressor Starts'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Tone.auto(const Color(0xFF94A3B8)), 'Door Opens'),
                    ],
                  ),
            const SizedBox(height: 16),

            SizedBox(
              height: 190,
              child: BarChart(
                BarChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Cycle Count',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time Period',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  barGroups:
                      data.compressorStartCycles.asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value.toDouble(),
                          color: Tone.auto(const Color(0xFF64748B)),
                          width: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        BarChartRodData(
                          toY: data.doorOpenCycles[e.key].toDouble(),
                          color: Tone.auto(const Color(0xFF94A3B8)),
                          width: 8,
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
      ),
    );
  }

  Widget _buildCorrelationsChart() {
    final data = analyticsData!.correlationsAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.analytics_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Performance Correlations',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            isPhoneLayout(context)
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                        _buildLegendItem(Tone.auto(const Color(0xFF64748B)), 'Temp-Power'),
                        _buildLegendItem(
                            Tone.auto(const Color(0xFF94A3B8)), 'Door Impact'),
                      ])
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(Tone.auto(const Color(0xFF64748B)), 'Temp-Power'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Tone.auto(const Color(0xFF94A3B8)), 'Door Impact'),
                    ],
                  ),
            const SizedBox(height: 16),

            SizedBox(
              height: 190,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Correlation',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toStringAsFixed(2),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time Period',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: data.tempPowerCorrelation
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: Tone.auto(const Color(0xFF64748B)),
                      barWidth: 2,
                      dotData: FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: data.doorTempImpact
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: Tone.auto(const Color(0xFF94A3B8)),
                      barWidth: 2,
                      dotData: FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeakPerformanceCard() {
    final peak = analyticsData!.peakPerformanceAnalytics;

    // Check for critical peak values
    bool hasCriticalPeak =
        peak.peakPowerConsumption > 25 || peak.highestTemperatureReached > 10;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasCriticalPeak
              ? Tone.bg(const Color(0xFFEF4444))
              : Tone.bg(const Color(0xFFF1F5F9)),
          width: hasCriticalPeak ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hasCriticalPeak
                        ? Tone.bg(const Color(0xFFEF4444))
                        : Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.trending_up_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Peak Performance Summary',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(const Color(0xFF0F172A)),
                    ),
                  ),
                ),
                if (hasCriticalPeak)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Tone.bg(const Color(0xFFEF4444)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'HIGH PEAKS',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            Flex(
              direction: _isMobile(context) ? Axis.vertical : Axis.horizontal,
              children: [
                _buildMetricCard(
                  'Peak Power',
                  '${peak.peakPowerConsumption.toStringAsFixed(1)} A',
                  'Maximum consumption',
                ),
                SizedBox(
                    width: _isMobile(context) ? 0 : 12,
                    height: _isMobile(context) ? 12 : 0),
                _buildMetricCard(
                  'Lowest Air Temp',
                  '${peak.lowestTemperatureReached.toStringAsFixed(1)}°C',
                  'Minimum reached',
                ),
                SizedBox(
                    width: _isMobile(context) ? 0 : 12,
                    height: _isMobile(context) ? 12 : 0),
                _buildMetricCard(
                  'Highest Air Temp',
                  '${peak.highestTemperatureReached.toStringAsFixed(1)}°C',
                  'Maximum reached',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        if (isPhoneLayout(context))
          Flexible(
              child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Tone.fg(const Color(0xFF64748B)),
            ),
          ))
        else
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Tone.fg(const Color(0xFF64748B)),
            ),
          ),
      ],
    );
  }

  Widget _buildSummaryStatCard(
      String title, String value, IconData icon, Color color) {
    if (isPhoneLayout(context)) {
      return _phoneReadingCard(title: title, value: value, icon: icon, color: color);
    }
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
              color: Tone.bg(Colors.black).withOpacity(0.04),
              blurRadius: 4,
              offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title,
                    style: GoogleFonts.inter(
                        fontSize: 10,
                        color: Tone.fg(Colors.grey[600]),
                        fontWeight: FontWeight.w500)),
                SizedBox(height: 2),
                Text(value,
                    style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Tone.fg(Colors.black87))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(String title, Widget chart, {bool naturalHeight = false}) {
    final growWithContent = isPhoneLayout(context) && naturalHeight;
    return Container(
      height: growWithContent ? null : 500,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Tone.fg(const Color(0xFF1E293B)),
            ),
          ),
          const SizedBox(height: 16),
          if (growWithContent) chart else Expanded(child: chart),
        ],
      ),
    );
  }

  Widget _buildChart2(String title, Widget chart) {
    return Container(
      height: 700,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        border: isPhoneLayout(context)
            ? Border.all(color: GasPalette.border)
            : null,
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Tone.fg(const Color(0xFF1E293B)),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: chart),
        ],
      ),
    );
  }

  Widget _buildIceAnalyticsChart() {
    final data = analyticsData!.iceAnalytics;
    return Column(
      children: [
        // Legend
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(
                        Tone.auto(Colors.lightBlue), 'Ice Buildup Percentage'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(Tone.auto(Colors.lightBlue), 'Ice Buildup Percentage'),
                ],
              ),
        const SizedBox(height: 16),
        SizedBox(
          height: 190,
          child: BarChart(
            BarChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: true,
                drawHorizontalLine: true,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: Tone.bg(Colors.grey.shade300),
                  strokeWidth: 1,
                ),
                getDrawingVerticalLine: (value) => FlLine(
                  color: Tone.bg(Colors.grey.shade300),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  axisNameWidget: Text(
                    'Percentage (%)',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.grey.shade700),
                    ),
                  ),
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) => Text(
                      '${value.toStringAsFixed(2)}%',
                      style: GoogleFonts.inter(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  axisNameWidget: Text(
                    'Time Period',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.grey.shade700),
                    ),
                  ),
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: GoogleFonts.inter(fontSize: 10),
                    ),
                  ),
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(color: Tone.bg(Colors.grey.shade300), width: 1),
              ),
              barGroups: data.icePercentage.asMap().entries.map((e) {
                return BarChartGroupData(
                  x: e.key,
                  barRods: [
                    BarChartRodData(
                      toY: e.value,
                      color: Tone.auto(Colors.lightBlue),
                      width: 12,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMaintenanceChart() {
    final data = analyticsData!.maintenanceIndicatorsAnalytics;
    return Column(
      children: [
        // Legend
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(Tone.auto(Colors.red), 'High Temp'),
                    _buildLegendItem(Tone.auto(Colors.orange), 'High Pressure'),
                    _buildLegendItem(Tone.auto(Colors.purple), 'High Power'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(Tone.auto(Colors.red), 'High Temp'),
                  const SizedBox(width: 16),
                  _buildLegendItem(Tone.auto(Colors.orange), 'High Pressure'),
                  const SizedBox(width: 16),
                  _buildLegendItem(Tone.auto(Colors.purple), 'High Power'),
                ],
              ),
        const SizedBox(height: 16),
        SizedBox(
          height: 190,
          child: BarChart(
            BarChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: true,
                drawHorizontalLine: true,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: Tone.bg(Colors.grey.shade300),
                  strokeWidth: 1,
                ),
                getDrawingVerticalLine: (value) => FlLine(
                  color: Tone.bg(Colors.grey.shade300),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  axisNameWidget: Text(
                    'Alert Count',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.grey.shade700),
                    ),
                  ),
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: GoogleFonts.inter(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  axisNameWidget: Text(
                    'Time Period',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.grey.shade700),
                    ),
                  ),
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: GoogleFonts.inter(fontSize: 10),
                    ),
                  ),
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(color: Tone.bg(Colors.grey.shade300), width: 1),
              ),
              barGroups: data.highTempAlerts.asMap().entries.map((e) {
                return BarChartGroupData(
                  x: e.key,
                  barRods: [
                    BarChartRodData(
                      toY: e.value.toDouble(),
                      color: Tone.auto(Colors.red),
                      width: 6,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    BarChartRodData(
                      toY: data.highPressureAlerts[e.key].toDouble(),
                      color: Tone.auto(Colors.orange),
                      width: 6,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    BarChartRodData(
                      toY: data.highPowerConsumptionAlerts[e.key].toDouble(),
                      color: Tone.auto(Colors.purple),
                      width: 6,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPressureChart() {
    final data = analyticsData!.pressureAnalytics;
    return Column(
      children: [
        // Legend
        isPhoneLayout(context)
            ? Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                    _buildLegendItem(Tone.auto(Colors.red), 'High Pressure'),
                    _buildLegendItem(Tone.auto(Colors.blue), 'Low Pressure'),
                  ])
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(Tone.auto(Colors.red), 'High Pressure'),
                  const SizedBox(width: 16),
                  _buildLegendItem(Tone.auto(Colors.blue), 'Low Pressure'),
                ],
              ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: true,
                drawHorizontalLine: true,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: Tone.bg(Colors.grey.shade300),
                  strokeWidth: 1,
                ),
                getDrawingVerticalLine: (value) => FlLine(
                  color: Tone.bg(Colors.grey.shade300),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  axisNameWidget: Text(
                    'Pressure (PSI)',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.grey.shade700),
                    ),
                  ),
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: GoogleFonts.inter(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  axisNameWidget: Text(
                    'Time (Hours)',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Tone.fg(Colors.grey.shade700),
                    ),
                  ),
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: GoogleFonts.inter(fontSize: 10),
                    ),
                  ),
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(color: Tone.bg(Colors.grey.shade300), width: 1),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: data.avgPressureHigh
                      .asMap()
                      .entries
                      .map((e) => FlSpot(e.key.toDouble(), e.value))
                      .toList(),
                  isCurved: true,
                  color: Tone.auto(Colors.red),
                  barWidth: 2,
                  dotData: FlDotData(show: false),
                ),
                LineChartBarData(
                  spots: data.avgPressureLow
                      .asMap()
                      .entries
                      .map((e) => FlSpot(e.key.toDouble(), e.value))
                      .toList(),
                  isCurved: true,
                  color: Tone.auto(Colors.blue),
                  barWidth: 2,
                  dotData: FlDotData(show: false),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDailySummaryChart() {
    final data = analyticsData!.dailySummaryAnalytics;
    return Column(
      children: [
        // Legend

        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _buildLegendItem(Tone.auto(Colors.blue), 'Daily Avg Temperature'),
                    Text(
                      'Daily Average Temperature',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.grey.shade700),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: BarChart(
                        BarChartData(
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: true,
                            drawHorizontalLine: true,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: Tone.bg(Colors.grey.shade300),
                              strokeWidth: 1,
                            ),
                            getDrawingVerticalLine: (value) => FlLine(
                              color: Tone.bg(Colors.grey.shade300),
                              strokeWidth: 1,
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                getTitlesWidget: (value, meta) => Text(
                                  '${value.toStringAsFixed(2)}°C',
                                  style: GoogleFonts.inter(fontSize: 8),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 20,
                                getTitlesWidget: (value, meta) => Text(
                                  'D${value.toInt() + 1}',
                                  style: GoogleFonts.inter(fontSize: 8),
                                ),
                              ),
                            ),
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: Border.all(
                                color: Tone.bg(Colors.grey.shade300), width: 1),
                          ),
                          barGroups: data.dailyAvgTemp.asMap().entries.map((e) {
                            return BarChartGroupData(
                              x: e.key,
                              barRods: [
                                BarChartRodData(
                                  toY: e.value,
                                  color: Tone.auto(Colors.blue),
                                  width: 12,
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
              ),
            ],
          ),
        ),
        SizedBox(
          height: 200,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _buildLegendItem(Tone.auto(Colors.green), 'Daily Duty Cycle'),
                    Text(
                      'Daily Duty Cycle',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Tone.fg(Colors.grey.shade700),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: BarChart(
                        BarChartData(
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: true,
                            drawHorizontalLine: true,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: Tone.bg(Colors.grey.shade300),
                              strokeWidth: 1,
                            ),
                            getDrawingVerticalLine: (value) => FlLine(
                              color: Tone.bg(Colors.grey.shade300),
                              strokeWidth: 1,
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                getTitlesWidget: (value, meta) => Text(
                                  '${value.toStringAsFixed(2)}%',
                                  style: GoogleFonts.inter(fontSize: 8),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 20,
                                getTitlesWidget: (value, meta) => Text(
                                  'D${value.toInt() + 1}',
                                  style: GoogleFonts.inter(fontSize: 8),
                                ),
                              ),
                            ),
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: Border.all(
                                color: Tone.bg(Colors.grey.shade300), width: 1),
                          ),
                          barGroups:
                              data.dailyDutyCycle.asMap().entries.map((e) {
                            return BarChartGroupData(
                              x: e.key,
                              barRods: [
                                BarChartRodData(
                                  toY: e.value,
                                  color: Tone.auto(Colors.green),
                                  width: 12,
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
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Helper widget for creating legend items
  Widget _buildLegendItem2(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Tone.bg(Colors.grey.shade300), width: 1),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Tone.fg(Colors.grey.shade700),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Tone.bg(const Color(0xFFFAFAFA)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Tone.fg(const Color(0xFF64748B)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Tone.fg(const Color(0xFF0F172A)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem3(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Tone.fg(const Color(0xFF64748B)),
          ),
        ),
      ],
    );
  }

  Widget _buildTemperatureChart() {
    final data = analyticsData!.temperatureAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.thermostat_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Temperature Trends',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            isPhoneLayout(context)
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                        _buildLegendItem(Tone.auto(Colors.blue), 'Drain Temperature'),
                        _buildLegendItem(Tone.auto(Colors.orange), 'Air Temp'),
                        _buildLegendItem(Tone.auto(Colors.green), 'Coil Temp'),
                      ])
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(Tone.auto(Colors.blue), 'Drain Temperature'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Tone.auto(Colors.orange), 'Air Temp'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Tone.auto(Colors.green), 'Coil Temp'),
                    ],
                  ),
            const SizedBox(height: 16),

            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Temperature (°C)',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toStringAsFixed(1),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time of Day',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt().toString().padLeft(2, '0')}:00',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: data.avgDrainTemperature
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: Tone.auto(Colors.blue),
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: data.avgAirTemperature
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: Tone.auto(Colors.orange),
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: data.avgCoilTemperature
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: Tone.auto(Colors.green),
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemperatureStabilityChart() {
    final data = analyticsData!.temperatureStabilityAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.analytics_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Temperature Stability',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              children: [
                _buildLegendItem(Tone.auto(Colors.purple), 'Main Temp'),
                _buildLegendItem(Tone.auto(Colors.blue), 'Air Temp'),
                _buildLegendItem(Tone.auto(Colors.orange), 'Coil Temp'),
                _buildLegendItem(Tone.auto(Colors.green), 'Drain Temp'),
              ],
            ),
            const SizedBox(height: 16),

            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Variance (°C²)',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toStringAsFixed(2),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time Period',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          value.toStringAsFixed(0),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  barGroups: data.tempVariance.asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value,
                          color: Tone.auto(Colors.purple),
                          width: 3,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        BarChartRodData(
                          toY: e.key < data.airTempVariance.length
                              ? data.airTempVariance[e.key]
                              : 0,
                          color: Tone.auto(Colors.blue),
                          width: 3,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        BarChartRodData(
                          toY: e.key < data.coilTempVariance.length
                              ? data.coilTempVariance[e.key]
                              : 0,
                          color: Tone.auto(Colors.orange),
                          width: 3,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        BarChartRodData(
                          toY: e.key < data.drainTempVariance.length
                              ? data.drainTempVariance[e.key]
                              : 0,
                          color: Tone.auto(Colors.green),
                          width: 3,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Statistics Section
            Text(
              'Temperature Statistics',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Tone.fg(const Color(0xFF0F172A)),
              ),
            ),
            const SizedBox(height: 12),

            // Stats in single row
            Flex(
              direction: _isMobile(context) ? Axis.vertical : Axis.horizontal,
              children: [
                _buildMetricCard(
                  'Total Spikes',
                  data.tempSpikeCount
                      .fold(0, (sum, count) => sum + count)
                      .toString(),
                  'Temperature spikes',
                ),
                SizedBox(
                    width: _isMobile(context) ? 0 : 12,
                    height: _isMobile(context) ? 12 : 0),
                _buildMetricCard(
                  'Max Fluctuation',
                  data.tempFluctuationRate.isNotEmpty
                      ? '${data.tempFluctuationRate.reduce((a, b) => a > b ? a : b).toStringAsFixed(2)}°C/h'
                      : '0.00°C/h',
                  'Rate of change',
                ),
                SizedBox(
                    width: _isMobile(context) ? 0 : 12,
                    height: _isMobile(context) ? 12 : 0),
                _buildMetricCard(
                  'Air Temp Diff',
                  data.airTempDifference.isNotEmpty
                      ? '${data.airTempDifference.reduce((a, b) => a > b ? a : b).toStringAsFixed(2)}°C'
                      : '0.00°C',
                  'Air temperature delta',
                ),
                SizedBox(
                    width: _isMobile(context) ? 0 : 12,
                    height: _isMobile(context) ? 12 : 0),
                _buildMetricCard(
                  'Coil Temp Diff',
                  data.coilTempDifference.isNotEmpty
                      ? '${data.coilTempDifference.reduce((a, b) => a > b ? a : b).toStringAsFixed(2)}°C'
                      : '0.00°C',
                  'Coil temperature delta',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBlock(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              icon,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Tone.fg(const Color(0xFF64748B)),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPowerConsumptionChart() {
    final data = analyticsData!.powerConsumptionAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.bolt_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Power Consumption',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            isPhoneLayout(context)
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                        _buildLegendItem(Tone.auto(Colors.red), 'Total Power Consumption'),
                      ])
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(Tone.auto(Colors.red), 'Total Power Consumption'),
                    ],
                  ),
            const SizedBox(height: 16),

            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Power (kW)',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toStringAsFixed(2),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time of Day',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt().toString().padLeft(2, '0')}:00',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: data.totalPowerAvg
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: Tone.auto(Colors.red),
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhaseBalanceChart() {
    final data = analyticsData!.phaseBalanceAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.electrical_services_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Phase Balance',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            isPhoneLayout(context)
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                        _buildLegendItem(Tone.auto(Colors.red), 'Phase 1'),
                        _buildLegendItem(Tone.auto(Colors.yellow), 'Phase 2'),
                        _buildLegendItem(Tone.auto(Colors.blue), 'Phase 3'),
                      ])
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(Tone.auto(Colors.red), 'Phase 1'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Tone.auto(Colors.yellow), 'Phase 2'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Tone.auto(Colors.blue), 'Phase 3'),
                    ],
                  ),
            const SizedBox(height: 16),

            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Current (A)',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toStringAsFixed(1),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time of Day',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt().toString().padLeft(2, '0')}:00',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: data.avgPh1
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: false,
                      color: Tone.auto(Colors.red),
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: data.avgPh2
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: false,
                      color: Tone.auto(Colors.yellow),
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: data.avgPh3
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: false,
                      color: Tone.auto(Colors.blue),
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompressorChart() {
    final data = analyticsData!.compressorAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.settings_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Compressor Activity',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            isPhoneLayout(context)
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                        _buildLegendItem(Tone.auto(Colors.green), 'Compressor On'),
                        _buildLegendItem(Tone.auto(Colors.red.shade400), 'Compressor Off'),
                      ])
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(Tone.auto(Colors.green), 'Compressor On'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Tone.auto(Colors.red.shade400), 'Compressor Off'),
                    ],
                  ),
            const SizedBox(height: 16),

            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Count',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time Period',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  barGroups: data.compressorOnCount.asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        // Compressor On
                        BarChartRodData(
                          toY: e.value.toDouble(),
                          color: Tone.auto(Colors.green),
                          width: 12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        // Compressor Off
                        BarChartRodData(
                          toY: e.key < data.compressorOffCount.length
                              ? data.compressorOffCount[e.key].toDouble()
                              : 0.0,
                          color: Tone.auto(Colors.red.shade400),
                          width: 12,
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
      ),
    );
  }

  Widget _buildEfficiencyChart() {
    final data = analyticsData!.energyEfficiencyAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.eco_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Energy Efficiency',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            isPhoneLayout(context)
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                        _buildLegendItem(Tone.auto(Colors.teal), 'Compressor Duty Cycle'),
                      ])
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(Tone.auto(Colors.teal), 'Compressor Duty Cycle'),
                    ],
                  ),
            const SizedBox(height: 16),

            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Duty Cycle (%)',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toStringAsFixed(1)}%',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time of Day',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt().toString().padLeft(2, '0')}:00',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: data.compressorDutyCycle
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: Tone.auto(Colors.teal),
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoorAnalyticsChart() {
    final data = analyticsData!.doorAnalytics;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Tone.bg(Colors.white),
        borderRadius: BorderRadius.circular(isPhoneLayout(context) ? 14 : 16),
        border: Border.all(
            color: isPhoneLayout(context)
                ? GasPalette.border
                : Tone.bg(const Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Tone.bg(Colors.black).withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Tone.bg(const Color(0xFF1E293B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.door_front_door_rounded,
                    color: Tone.fg(Colors.white),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                  'Door Activity',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.fg(const Color(0xFF0F172A)),
                  ),
                )),
              ],
            ),
            const SizedBox(height: 20),

            // Legend
            isPhoneLayout(context)
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                        _buildLegendItem(Tone.auto(Colors.amber), 'Door Opens'),
                        _buildLegendItem(Tone.auto(Colors.blueGrey), 'Door Closes'),
                      ])
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(Tone.auto(Colors.amber), 'Door Opens'),
                      const SizedBox(width: 24),
                      _buildLegendItem(Tone.auto(Colors.blueGrey), 'Door Closes'),
                    ],
                  ),
            const SizedBox(height: 16),

            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    drawHorizontalLine: true,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Tone.bg(const Color(0xFFF1F5F9)),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Count',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      axisNameWidget: Text(
                        'Time Period',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.fg(const Color(0xFF64748B)),
                        ),
                      ),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) => Text(
                          value.toInt().toString(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Tone.fg(const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border:
                        Border.all(color: Tone.bg(const Color(0xFFF1F5F9)), width: 1),
                  ),
                  barGroups: data.doorOpenCount.asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        // Door Opens
                        BarChartRodData(
                          toY: e.value.toDouble(),
                          color: Tone.auto(Colors.amber),
                          width: 12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        // Door Closes
                        BarChartRodData(
                          toY: e.key < data.doorClosedCount.length
                              ? data.doorClosedCount[e.key].toDouble()
                              : 0.0,
                          color: Tone.auto(Colors.blueGrey),
                          width: 12,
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
      ),
    );
  }

  Widget _buildInfoCompressorSection(
      String title, String value, String subtitle, IconData icon) {
    final isMobile = _isMobile(context);
    return Container(
      width: isMobile ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.bg(const Color(0xFFFAFAFA)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Tone.bg(const Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Tone.fg(const Color(0xFF64748B))),
              const SizedBox(width: 6),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Tone.fg(const Color(0xFF64748B)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Tone.fg(const Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Tone.fg(const Color(0xFF64748B)),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatTimestamp(String isoString) {
  if (isoString.isEmpty) return 'Unknown';
  try {
    final dateTime = DateTime.parse(isoString);
    return '${dateTime.day}/${dateTime.month} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  } catch (e) {
    return 'Invalid Date';
  }
}
