/// Client for the gas-cylinder endpoints (api/gas/*): the device's Cylinder
/// setup and the scale readings ingested over MQTT. Produces the same
/// [GasDeviceData] the dashboard renders. Missing readings remain empty.
library;

import '../services/offline_read_client.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/Constants.dart';
import '../services/shared_preferences.dart';
import 'gas_core.dart';
import 'gas_demo_data.dart';

/// A device's Cylinder setup, as stored by api/gas/config/.
class GasConfig {
  const GasConfig({
    required this.gasCapacityKg,
    required this.tareKg,
    required this.pricePerKg,
    required this.lowPct,
    required this.warningPct,
    required this.isDefault,
    this.updatedAt,
    this.calibrationCoefficient = 1.0,
    this.calibrationSupported = true,
  });

  factory GasConfig.fromJson(Map<String, dynamic> j) => GasConfig(
        gasCapacityKg: (j['gas_capacity_kg'] as num).toDouble(),
        tareKg: (j['tare_kg'] as num).toDouble(),
        pricePerKg: (j['price_per_kg'] as num).toDouble(),
        lowPct: (j['low_threshold_pct'] as num).toDouble(),
        warningPct: (j['warning_threshold_pct'] as num).toDouble(),
        calibrationCoefficient:
            (j['calibration_coefficient'] as num?)?.toDouble() ?? 1.0,
        calibrationSupported: j.containsKey('calibration_coefficient'),
        isDefault: j['is_default'] == true,
        updatedAt: j['updated_at'] as String?,
      );

  final double gasCapacityKg;
  final double tareKg;
  final double pricePerKg;
  final double lowPct;
  final double warningPct;
  final double calibrationCoefficient;
  final bool calibrationSupported;

  /// True until the setup has been saved for this device.
  final bool isDefault;
  final String? updatedAt;

  GasSpec get spec => GasSpec(
        gasKg: gasCapacityKg.round(),
        tareKg: tareKg,
        fullKg: tareKg + gasCapacityKg,
      );

  Map<String, dynamic> toJson() => {
        'gas_capacity_kg': gasCapacityKg,
        'tare_kg': tareKg,
        'price_per_kg': pricePerKg,
        'low_threshold_pct': lowPct,
        'warning_threshold_pct': warningPct,
        if (calibrationSupported)
          'calibration_coefficient': calibrationCoefficient,
      };
}

/// Broker login issued by api/gas/credentials/issue/, in the shape the scale
/// receives over Bluetooth: device_id, mqtt_host, mqtt_port, mqtt_user,
/// mqtt_pass, mqtt_client_id, mqtt_tls and topic.
class ScaleCredentials {
  const ScaleCredentials(this.settings);

  final Map<String, dynamic> settings;

  String get host => settings['mqtt_host'] as String;
  int get port => settings['mqtt_port'] as int;
}

class GasApiException implements Exception {
  GasApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class GasApi {
  static const int historyDays = 90;

  static Future<Map<String, String>> _headers() async {
    final token = await Sharedprefs.getAuthTokenPreference();
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      if (token != null) 'Authorization': 'Token $token',
    };
  }

  static Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body,
      {OfflineReadClient? reader}) async {
    final businessId = await Sharedprefs.getBusinessUidSharedPreference();
    final response = await (reader?.post ?? http.post)(
      Uri.parse('${Constants.articBaseUrl2}api/gas/$path'),
      headers: await _headers(),
      body: jsonEncode({'business_id': businessId, ...body}),
    );
    final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw GasApiException(_describeError(decoded, response.statusCode));
    }
    return decoded as Map<String, dynamic>;
  }

  /// Flattens DRF-style errors ({"error": {"field": ["msg"]}}) to one line.
  static String _describeError(dynamic body, int status) {
    final err = body is Map ? body['error'] ?? body['detail'] : null;
    if (err is String) return err;
    if (err is Map) {
      return err.values
          .map((v) => v is List ? v.join(' ') : v.toString())
          .join(' ');
    }
    return 'Request failed ($status)';
  }

  /// Returns only reported telemetry and the saved cylinder setup.
  /// An empty series means the scale has not supplied a reading yet.
  static Future<({GasDeviceData data, GasConfig config})> load({
    required int deviceId,
    required String demoKey,
    OfflineReadClient? reader,
    int? days, // defaults to [historyDays]; the API serves at most 400
  }) async {
    final resp = await _post(
            'readings/',
            {
              'device_id': deviceId,
              'days': days ?? historyDays,
            },
            reader: reader)
        .timeout(
      const Duration(seconds: 20),
      onTimeout: () => throw GasApiException(
        'The scale readings request timed out. Check your connection and retry.',
      ),
    );
    final config = GasConfig.fromJson(resp['config'] as Map<String, dynamic>);
    final rows = (resp['readings'] as List).cast<Map<String, dynamic>>();
    final latest = resp['latest'] as Map<String, dynamic>?;

    final spec = config.spec;
    // Readings are normalised onto the current tare via the stored net
    // weight, so a cylinder swapped for a different model still reads right.
    GasReading toReading(Map<String, dynamic> r) => GasReading(
          at: DateTime.parse(r['time'] as String).toLocal(),
          weightKg: (r['net_kg'] as num).toDouble() + spec.tareKg,
        );
    final readings = rows.map(toReading).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    if (latest != null) {
      final l = toReading(latest);
      if (readings.isEmpty || l.at.isAfter(readings.last.at)) {
        readings.add(l);
      }
    }

    return (
      data: GasDeviceData(
        spec: spec,
        readings: readings,
        alerts: deriveGasAlerts(readings,
            spec: spec, lowPct: config.lowPct, warningPct: config.warningPct),
        pricePerKg: config.pricePerKg,
        live: true,
        scaleGrossKg: (latest?['gross_kg'] as num?)?.toDouble(),
        scaleRawGrossKg: (latest?['raw_gross_kg'] as num?)?.toDouble(),
        batteryPct: (latest?['battery_pct'] as num?)?.toDouble(),
        lowPct: config.lowPct,
        warningPct: config.warningPct,
      ),
      config: config,
    );
  }

  /// Bypass offline snapshots when calculating a coefficient from a known load.
  static Future<double> calibrationWeight({required int deviceId}) async {
    final response =
        await _post('readings/', {'device_id': deviceId, 'days': 1})
            .timeout(const Duration(seconds: 20));
    final latest = response['latest'] as Map<String, dynamic>?;
    final at = DateTime.tryParse(latest?['time'] as String? ?? '');
    final raw = (latest?['raw_gross_kg'] as num?)?.toDouble();
    final now = DateTime.now();
    if (at == null ||
        raw == null ||
        !raw.isFinite ||
        raw <= 0 ||
        now.difference(at) > const Duration(minutes: 1) ||
        at.isAfter(now.add(const Duration(seconds: 30)))) {
      throw GasApiException(
          'Wait for a new, positive scale reading with the known weight in place, then try again.');
    }
    return raw;
  }

  /// Has the server issue (or rotate) the scale's broker login. The password
  /// is returned only here, so pass it straight to the scale; it replaces any
  /// earlier one.
  static Future<ScaleCredentials> issueCredentials(
      {required int deviceId}) async {
    final resp = await _post('credentials/issue/', {
      'device_id': deviceId
    }).timeout(const Duration(seconds: 20),
        onTimeout: () => throw GasApiException(
            'Connection setup timed out. Check your internet connection and retry.'));
    return ScaleCredentials(
        Map<String, dynamic>.from(resp['credentials'] as Map));
  }

  static Future<GasConfig> saveConfig({
    required int deviceId,
    required GasConfig config,
  }) async {
    final resp = await _post('config/update/', {
      'device_id': deviceId,
      ...config.toJson(),
    });
    return GasConfig.fromJson(resp['config'] as Map<String, dynamic>);
  }
}
