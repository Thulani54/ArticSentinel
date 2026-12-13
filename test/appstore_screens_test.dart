// App Store screenshot harness (not a regression test).
//
// Renders real app screens offscreen with demo data for a fictional business
// and writes PNGs. Run:
//   flutter test test/appstore_screens_test.dart \
//     --dart-define=SHOTS_OUT=tmp/appstore-screenshots/raw
// Safe to delete; nothing else depends on it.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:artic_sentinel/constants/Constants.dart';
import 'package:artic_sentinel/layouts/main_layout.dart';
import 'package:artic_sentinel/models/business.dart';
import 'package:artic_sentinel/screens/dashboard_home.dart' as dashboard;
import 'package:artic_sentinel/screens/device_perfomance_tracking.dart'
    as performance;
import 'package:artic_sentinel/screens/alert.dart';
import 'package:artic_sentinel/screens/maintanance.dart';
import 'package:artic_sentinel/widgets/app_tone.dart';
import 'package:iconsax/iconsax.dart';
import 'package:artic_sentinel/widgets/mobile_theme.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
// ignore: implementation_imports
import 'package:google_fonts/src/google_fonts_base.dart' as gf;
// ignore: depend_on_referenced_packages
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _out = String.fromEnvironment('SHOTS_OUT',
    defaultValue: 'tmp/appstore-screenshots/raw');
const _only = String.fromEnvironment('SHOTS_ONLY');
const _tall = bool.fromEnvironment('SHOTS_TALL');

class _NoMap extends GoogleMapsFlutterPlatform {
  @override
  Widget buildViewWithConfiguration(
          int id, PlatformViewCreatedCallback callback,
          {required MapWidgetConfiguration widgetConfiguration,
          MapConfiguration mapConfiguration = const MapConfiguration(),
          MapObjects mapObjects = const MapObjects()}) =>
      Container(color: const Color(0xFFE8EEF2));
}

/// The chat panel styles code spans with GoogleFonts.robotoMono, which is not
/// bundled; offline that load fails the test. Serve Inter under that name
/// (no code spans are shown) so the run stays clean.
class _ManifestWithMono implements AssetManifest {
  _ManifestWithMono(this._inner);
  final AssetManifest _inner;
  static const mono = 'fonts/RobotoMono-Regular.ttf';
  @override
  List<String> listAssets() => [..._inner.listAssets(), mono];
  @override
  List<AssetMetadata>? getAssetVariants(String key) =>
      _inner.getAssetVariants(key);
}

Future<void> _serveMonoFont() async {
  gf.assetManifest = _ManifestWithMono(
      await AssetManifest.loadFromAssetBundle(rootBundle));
  final inter = File('lib/assets/fonts/inter/Inter-Regular.ttf')
      .readAsBytesSync();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
    final key = utf8.decode(message!.buffer.asUint8List());
    final file = key == _ManifestWithMono.mono
        ? null
        : File('build/unit_test_assets/${Uri.decodeFull(key)}');
    final bytes = file == null ? inter : file.readAsBytesSync();
    return ByteData.sublistView(Uint8List.fromList(bytes));
  });
}

Future<void> _loadAllFonts() async {
  await _serveMonoFont();
  final manifest = jsonDecode(
      await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    final loader = FontLoader(family);
    for (final f in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(f['asset'] as String));
    }
    await loader.load();
  }
  // Text styles without a family fall back to the platform font on a device
  // (SF Pro on iOS). The test engine's fallback is a box font, so map the
  // fallback names to Inter, the closest bundled face.
  for (final family in ['Roboto', 'FlutterTest', '.SF UI Text']) {
    final loader = FontLoader(family);
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('lib/assets/fonts/inter/Inter-$w.ttf'));
    }
    await loader.load();
  }
}

// ---------------------------------------------------------------------------
// Demo data: "Harbour Fresh Foods"
// ---------------------------------------------------------------------------

final _now = DateTime.now().toUtc();
String _ago(Duration d) => _now.subtract(d).toIso8601String();

Map<String, dynamic> _dev(int id, String deviceId, String name, String type,
        {bool online = true,
        String? location,
        double? tMin,
        double? tMax}) =>
    {
      'id': id,
      'device_id': deviceId,
      'name': name,
      'device_type': type,
      'is_online': online,
      'is_active': true,
      'current_status': 'Active',
      'location': location ?? 'Harbour Fresh Foods DC',
      'building': 'Distribution centre',
      'latitude': '-33.9180',
      'longitude': '18.4232',
      'manufacturer': 'Artic Sentinel',
      'target_temp_min': tMin,
      'target_temp_max': tMax,
      'last_ping': _ago(Duration(minutes: online ? 1 : 300)),
      'created_at': '2025-03-04T08:00:00Z',
      'updated_at': _ago(const Duration(hours: 3)),
    };

final _devices = <Map<String, dynamic>>[
  _dev(1, 'HF-CS-01', 'Main cold store', 'device2', tMin: 0, tMax: 5),
  _dev(2, 'HF-CR-02', 'Produce cold room', 'device1', tMin: 1, tMax: 4),
  _dev(3, 'HF-FZ-01', 'Blast freezer', 'device1', tMin: -24, tMax: -18),
  _dev(4, 'HF-FZ-02', 'Frozen goods room', 'device1', tMin: -22, tMax: -18),
  _dev(5, 'HF-CP-01', 'Compressor rack A', 'device4'),
  _dev(6, 'HF-IM-01', 'Seafood ice machine', 'device3'),
  _dev(7, 'HF-PR-01', 'Refrigerant pressures', 'device6'),
  _dev(8, 'HF-RL-01', 'Defrost controller', 'device5'),
  _dev(9, 'HF-DC-01', 'Dispatch chiller', 'device1',
      online: false, tMin: 1, tMax: 5),
  _dev(10, 'HF-GAS-01', 'Kitchen LPG 48 kg', 'gas_cylinder'),
  _dev(11, 'HF-GAS-02', 'Bakery oven LPG', 'gas_cylinder'),
  _dev(12, 'HF-GAS-03', 'Forklift LPG', 'gas_cylinder'),
];

const _zoneLabels = {
  'zone_1': 'Produce',
  'zone_2': 'Dairy',
  'zone_3': 'Meat & poultry',
  'zone_4': 'Seafood',
  'zone_5': 'Freezer A',
  'zone_6': 'Freezer B',
  'zone_7': 'Bakery chiller',
  'zone_8': 'Dispatch bay',
};
const _zoneNow = [3.2, 2.8, 1.6, 0.9, -19.8, -21.2, 3.9, 2.5];

Map<String, dynamic> _readingFor(Map<String, dynamic> d) {
  final id = d['device_id'] as String;
  final type = d['device_type'] as String;
  final base = <String, dynamic>{
    'device_id': id,
    'device_type': type,
    'time': _ago(const Duration(minutes: 2)),
    'performanceScore': 94,
    'systemStatus': 'running_normal',
    'efficiencyRatio': 0.92,
  };
  switch (type) {
    case 'device2':
      return {
        ...base,
        'custom_labels': _zoneLabels,
        for (var i = 1; i <= 8; i++) ...{
          'temp$i': _zoneNow[i - 1],
          'temp${i}_min': _zoneNow[i - 1] - (i == 5 || i == 6 ? 1.6 : 0.9),
          'temp${i}_max': _zoneNow[i - 1] + (i == 5 || i == 6 ? 1.9 : 1.1),
          'temp${i}_min_time': _ago(Duration(hours: 4 + i)),
          'temp${i}_max_time': _ago(Duration(hours: 11 + i)),
        },
      };
    case 'device1':
      final frozen = (d['target_temp_max'] as num? ?? 4) < 0;
      return {
        ...base,
        'temperatureAir': frozen ? -20.4 : 3.1,
        'temperatureCoil': frozen ? -26.2 : -2.4,
        'temperatureDrain': frozen ? -8.1 : 4.6,
        'temperature': frozen ? -20.4 : 3.1,
        'door': false,
        'iceBuiltUp': false,
        'comp': true,
        'compressorLow': frozen ? 1.4 : 2.9,
        'compressorHigh': frozen ? 15.2 : 13.6,
        'compAmpPh1': 6.2,
        'compAmpPh2': 6.0,
        'compAmpPh3': 6.3,
      };
    case 'device3':
      return {
        ...base,
        'hs_temp': 41.8,
        'ls_temp': -6.1,
        'ice_temp': -9.4,
        'air_temp': 21.6,
        'wtrlvl': 72.0,
        'harvsw': false,
        'amps': 5.1,
        'harvest_count': 46,
        'last_harvest_time': _ago(const Duration(minutes: 18)),
        'wtrlvlLastEmpty': _ago(const Duration(hours: 9)),
        'wtrlvlLastFull': _ago(const Duration(minutes: 40)),
        'power_kw': 1.2,
        'energy_consumed_24h': 27.4,
        'daily_cost_estimate': 68.5,
        'energy_cost_24h': 68.5,
      };
    case 'device4':
      return {
        ...base,
        for (var c = 1; c <= 4; c++)
          for (var ph = 1; ph <= 3; ph++)
            '${c}comph$ph': 8.0 + c * 0.6 + ph * 0.15,
        for (var c = 1; c <= 4; c++) 'comp${c}_avg_min': 6.8,
        for (var c = 1; c <= 4; c++) 'comp${c}_avg_max': 11.2,
        'power_kw': 14.8,
        'energy_consumed_24h': 312.0,
        'daily_cost_estimate': 780.0,
      };
    case 'device5':
      return {
        ...base,
        for (var i = 1; i <= 8; i++) 'relay$i': i % 3 != 0,
        for (var i = 1; i <= 8; i++) 'relay${i}_on_pct': 40.0 + i * 3,
      };
    case 'device6':
      return {
        ...base,
        for (var i = 1; i <= 4; i++) 'prs$i': [3.1, 14.2, 2.8, 13.6][i - 1],
        for (var i = 1; i <= 4; i++)
          'prs${i}_min': [2.7, 12.9, 2.4, 12.8][i - 1],
        for (var i = 1; i <= 4; i++)
          'prs${i}_max': [3.6, 15.8, 3.3, 15.1][i - 1],
      };
  }
  return base;
}

// Gas cylinders: 90 days of readings with one refill, ending at a target level.
Map<String, dynamic> _gasPayload(int deviceId) {
  final (capacity, tare, endPct, refillDaysAgo, price) = switch (deviceId) {
    10 => (48.0, 34.0, 0.68, 19.0, 31.5),
    11 => (19.0, 16.0, 0.34, 26.0, 32.0),
    _ => (9.0, 9.0, 0.86, 4.0, 33.5),
  };
  final rng = math.Random(deviceId);
  final readings = <Map<String, dynamic>>[];
  const totalHours = 90 * 24;
  final burnAfter = capacity * (1 - endPct) / (refillDaysAgo * 24);
  final startPct = 0.62;
  final floorPct = 0.09;
  final burnBefore =
      capacity * (startPct - floorPct) / ((90 - refillDaysAgo) * 24);
  var net = capacity * startPct;
  for (var h = 0; h <= totalHours; h += 3) {
    final hoursAgo = totalHours - h;
    final afterRefill = hoursAgo <= refillDaysAgo * 24;
    if (afterRefill && hoursAgo + 3 > refillDaysAgo * 24) net = capacity;
    final burn = (afterRefill ? burnAfter : burnBefore) *
        3 *
        (0.7 + 0.6 * rng.nextDouble());
    net = math.max(capacity * 0.05, net - burn);
    readings.add({
      'time': _ago(Duration(hours: hoursAgo, minutes: 4)),
      'net_kg': double.parse(net.toStringAsFixed(2)),
    });
  }
  final last = readings.last;
  return {
    'config': {
      'gas_capacity_kg': capacity,
      'tare_kg': tare,
      'price_per_kg': price,
      'low_threshold_pct': 20,
      'warning_threshold_pct': 35,
      'is_default': false,
      'updated_at': _ago(const Duration(days: 40)),
    },
    'readings': readings,
    'latest': {
      ...last,
      'gross_kg': (last['net_kg'] as double) + tare,
      'battery_pct': 88,
    },
  };
}

// 24 h of hourly zone temperatures for the multi-zone cold store, with a
// gentle defrost bump in the freezers and door-traffic wobble in cold rooms.
Map<String, dynamic> _metricsFor(String deviceId) {
  final d = _devices.firstWhere((e) => e['device_id'] == deviceId,
      orElse: () => _devices.first);
  final type = d['device_type'] as String;
  const points = 48;
  final start = _now.subtract(const Duration(hours: 24));
  String label(int i) {
    final t = start.add(Duration(minutes: 30 * i)).add(const Duration(hours: 2));
    final s = t.toIso8601String();
    return '${s.substring(0, 10)} ${s.substring(11, 19)}';
  }

  List<double> series(int zone) {
    final base = _zoneNow[zone - 1];
    final frozen = base < -10;
    return [
      for (var i = 0; i < points; i++)
        double.parse((base +
                (frozen ? 0.7 : 0.45) * math.sin((i + zone * 3) / 3.1) +
                (frozen && (i % 16 == 5) ? 2.2 : 0) +
                (!frozen && i > 14 && i < 30 ? 0.4 * math.sin(i / 1.3) : 0))
            .toStringAsFixed(2))
    ];
  }

  final zones = {for (var z = 1; z <= 8; z++) z: series(z)};
  return {
    'device_type': type,
    'custom_labels': _zoneLabels,
    'temperature_analytics': {
      'labels': [for (var i = 0; i < points; i++) label(i)],
      for (var z = 1; z <= 8; z++) 'zone$z': zones[z],
      'min_temperature': [
        for (var i = 0; i < points; i++)
          [for (var z = 1; z <= 8; z++) zones[z]![i]].reduce(math.min)
      ],
      'max_temperature': [
        for (var i = 0; i < points; i++)
          [for (var z = 1; z <= 8; z++) zones[z]![i]].reduce(math.max)
      ],
    },
    'zone_summary': {
      'total_readings': 2880,
      'zones': [
        for (var z = 1; z <= 8; z++)
          {
            'zone': z,
            'min': zones[z]!.reduce(math.min),
            'max': zones[z]!.reduce(math.max),
            'avg': zones[z]!.reduce((a, b) => a + b) / points,
            'min_time': _ago(Duration(hours: 4 + z)),
            'max_time': _ago(Duration(hours: 11 + z)),
          }
      ],
    },
    'real_time_insights': {
      'device_health_score': {
        'overall_score': 96.0,
        'health_grade': 'Excellent',
        'contributing_factors': ['Stable zone temperatures'],
        'recommendation': 'No action needed',
      },
      'efficiency_rating': {'rating': 'High', 'score': 92.0},
      'maintenance_urgency': {
        'urgency_level': 'Low',
        'urgency_score': 8.0,
        'total_alerts': 0,
        'alert_breakdown': {},
      },
    },
  };
}

// Alerts: a few active, most handled quickly.
final _alerts = <Map<String, dynamic>>[
  {
    'id': 4108,
    'device_id': 11,
    'device_name': 'Bakery oven LPG',
    'company_id': 123,
    'title': 'Gas level below 35%',
    'message': 'Bakery oven LPG is at 34% (6.5 kg). At the current rate it '
        'lasts about 5 days. Order a refill.',
    'severity': 'medium',
    'status': 'active',
    'triggered_at': _ago(const Duration(minutes: 26)),
    'email_sent': true,
  },
  {
    'id': 4107,
    'device_id': 9,
    'device_name': 'Dispatch chiller',
    'company_id': 123,
    'title': 'Device stopped reporting',
    'message': 'No readings from Dispatch chiller for 5 hours. Check power '
        'and Wi-Fi at the dispatch bay.',
    'severity': 'high',
    'status': 'acknowledged',
    'triggered_at': _ago(const Duration(hours: 5)),
    'acknowledged_at': _ago(const Duration(hours: 4, minutes: 41)),
    'acknowledged_by_name': 'Sipho Ndlovu',
    'email_sent': true,
    'sms_sent': true,
  },
  {
    'id': 4102,
    'device_id': 2,
    'device_name': 'Produce cold room',
    'company_id': 123,
    'title': 'Temperature above 5 °C',
    'message': 'Air temperature reached 6.1 °C during a delivery. Back in '
        'range after 11 minutes.',
    'severity': 'high',
    'status': 'resolved',
    'triggered_at': _ago(const Duration(hours: 9, minutes: 12)),
    'resolved_at': _ago(const Duration(hours: 9, minutes: 1)),
    'email_sent': true,
  },
  {
    'id': 4097,
    'device_id': 3,
    'device_name': 'Blast freezer',
    'company_id': 123,
    'title': 'Door open for 6 minutes',
    'message': 'Blast freezer door was left open during loading. Closed by '
        'the dispatch team.',
    'severity': 'medium',
    'status': 'resolved',
    'triggered_at': _ago(const Duration(days: 1, hours: 3)),
    'resolved_at': _ago(const Duration(days: 1, hours: 2, minutes: 54)),
  },
  {
    'id': 4090,
    'device_id': 5,
    'device_name': 'Compressor rack A',
    'company_id': 123,
    'title': 'Phase imbalance on compressor 3',
    'message': 'Current imbalance of 11% between phases. A technician '
        'tightened the terminal connections.',
    'severity': 'low',
    'status': 'resolved',
    'triggered_at': _ago(const Duration(days: 2, hours: 6)),
    'resolved_at': _ago(const Duration(days: 2, hours: 1)),
  },
];

Map<String, dynamic> _job(
  String id,
  int deviceId,
  String type,
  String category,
  Duration offset, {
  String status = 'scheduled',
  String priority = 'normal',
  String? who,
  String description = '',
}) {
  final d = _devices.firstWhere((e) => e['id'] == deviceId);
  final when = DateTime.now()
      .add(offset)
      .copyWith(minute: 0, second: 0, millisecond: 0, microsecond: 0)
      .toUtc()
      .toIso8601String();
  return {
    'id': id,
    'device': {
      'id': deviceId,
      'name': d['name'],
      'device_id': d['device_id'],
      'device_type': d['device_type'],
    },
    'maintenance_type': {
      'id': 'type-$category',
      'name': type,
      'category': category,
      'category_display': category[0].toUpperCase() + category.substring(1),
    },
    'scheduled_date': when,
    'status': status,
    'status_display': switch (status) {
      'in_progress' => 'In Progress',
      'completed' => 'Completed',
      _ => 'Scheduled',
    },
    'priority': priority,
    'priority_display': priority[0].toUpperCase() + priority.substring(1),
    'work_description': description,
    'assigned_to': who == null
        ? null
        : {'id': 7, 'full_name': who, 'username': who.split(' ').first},
    'parts_used': [],
    'materials_used': [],
    'observations': [],
    'before_photos': [],
    'after_photos': [],
    'documents': [],
    'checklist_items': [],
    'created_at': _ago(const Duration(days: 10)),
    'updated_at': _ago(const Duration(days: 1)),
    if (status == 'completed') 'completed_date': when,
  };
}

final _jobs = <Map<String, dynamic>>[
  _job('m-1', 4, 'Defrost heater check', 'inspection',
      const Duration(hours: 2),
      status: 'in_progress',
      who: 'Sipho Ndlovu',
      description: 'Check heater elements and drain line'),
  _job('m-2', 5, 'Condenser coil clean', 'cleaning', const Duration(days: 1),
      priority: 'high',
      who: 'Coastal Refrigeration',
      description: 'Clean condenser coils and check fan motors'),
  _job('m-3', 3, 'Door seal inspection', 'inspection', const Duration(days: 3),
      who: 'Sipho Ndlovu', description: 'Inspect gaskets and hinges'),
  _job('m-4', 1, 'Quarterly refrigeration service', 'preventive',
      const Duration(days: 5),
      who: 'Coastal Refrigeration',
      description: 'Full service of the main cold store'),
  _job('m-5', 2, 'Probe calibration', 'calibration', const Duration(days: 12),
      who: 'Naledi Khumalo', description: 'Calibrate air and coil probes'),
  _job('m-6', 10, 'Gas scale inspection', 'inspection',
      const Duration(days: -3),
      status: 'completed', who: 'Sipho Ndlovu'),
  _job('m-7', 9, 'Evaporator fan replacement', 'repair',
      const Duration(days: -8),
      status: 'completed',
      priority: 'high',
      who: 'Coastal Refrigeration'),
];

const _chatAnswer = '''Yes — the **Main cold store** is healthy this week.

- All 8 zones stayed inside their target ranges.
- Freezers A and B averaged **−19.7 °C** and **−21.0 °C**, with normal defrost peaks.
- The cold rooms held **1–4 °C**; the warmest moment was 4.5 °C in the Bakery chiller during a delivery, back in range within 10 minutes.

No action needed. The next quarterly service is booked for Thursday.''';

const _chatAnswer2 = '''Over the last 7 days the **Main cold store** used about **2,140 kWh**, roughly **R5,350** at your tariff.

- That is **6% lower** than the week before.
- Compressor runtime averaged **62%**, well within the normal band.
- The biggest saving came from shorter defrost cycles in Freezer B.''';

const _chatHistory = [
  {
    'role': 'user',
    'content': 'Any issues with this unit?',
  },
  {
    'role': 'assistant',
    'content': _chatAnswer,
  },
];

final _unknown = <String>{};

MockClient _client() => MockClient((req) async {
      final path = req.url.path;
      Object? result;
      if (path.startsWith('/get_devices_by_client/')) {
        result = _devices;
      } else if (path.startsWith('/latest-device-data/')) {
        result = [
          for (final d in _devices)
            if (!(d['device_type'] as String).startsWith('gas'))
              _readingFor(d)
        ];
      } else if (path == '/dashboard-data/') {
        result = {
          'daily_aggregates': [
            for (final d in _devices)
              {
                'device_id': d['device_id'],
                'device_type': d['device_type'],
                'day_bucket': _now.toIso8601String().substring(0, 10),
                'data_transmission_percentage': 99.4,
                'device_uptime_percentage': 99.8,
                'compressor_runtime_percentage': 62.5,
                'total_readings': 1430,
              }
          ],
          'hourly_aggregates': [],
          'current_data': [],
          'alerts': [],
          'timestamp': _now.toIso8601String(),
        };
      } else if (path == '/alerts/') {
        result = {'alerts': []};
      } else if (path == '/api/gas/readings/') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        result = _gasPayload(body['device_id'] as int);
      } else if (path.startsWith('/api/companies/') &&
          path.endsWith('/devices/')) {
        result = {'devices': _devices};
      }
      if (path == '/api/alerts/list/') {
        result = {'alerts': _alerts, 'count': _alerts.length};
      } else if (path == '/api/alerts/statistics/') {
        result = {
          'total': 37,
          'active': 1,
          'acknowledged': 1,
          'critical': 0,
          'high': 6,
          'medium': 14,
          'low': 17,
          'resolved': 35,
        };
      } else if (path == '/api/devices/list/') {
        result = {'devices': _devices};
      } else if (path == '/api/units/management/list/') {
        result = {
          'units': [
            {'id': 'unit-1', 'name': 'Main cold store', 'location': 'DC'},
            {'id': 'unit-2', 'name': 'Blast freezer', 'location': 'DC'},
          ]
        };
      } else if (path == '/api/maintenance/dashboard/') {
        result = {
          'dashboard': {
            'summary': {
              'total_maintenance': 24,
              'completed_maintenance': 19,
              'overdue_maintenance': 0,
              'scheduled_maintenance': 4,
            },
            'upcoming_maintenance': [
              for (final j in _jobs)
                if (j['status'] != 'completed') j
            ],
          }
        };
      } else if (path == '/api/maintenance/list/') {
        result = {
          'maintenance_records': _jobs,
          'pagination': {'has_next': false},
        };
      } else if (path == '/api/maintenance/types/') {
        result = {'maintenance_types': []};
      } else if (path == '/api/maintenance/reminders/') {
        result = {'reminders': {}};
      } else if (path == '/api/maintenance/schedules/') {
        result = {'schedules': []};
      } else if (path == '/api/ai/chat/') {
        result = {
          'session_id': 'demo-session',
          'answer': _chatAnswer2,
          'suggested_followups': [
            'Compare with last month',
            'When is the next defrost?',
            'Show energy use this week',
          ],
          'tool_calls': [],
        };
      } else if (path == '/api/ai/settings/get/') {
        result = {'enabled': true};
      }
      if (path == '/api/device-metrics/') {
        result = _metricsFor(req.url.queryParameters['device_id'] ?? '');
      }
      if (result == null) {
        _unknown.add('${req.method} $path?${req.url.query}');
        result = <String, dynamic>{};
      }
      return http.Response(jsonEncode(result), 200,
          headers: {'content-type': 'application/json'});
    });

/// Scrolls the page so [text] sits [y] logical pixels from the top.
Future<void> _scrollTextTo(WidgetTester tester, String text, double y) async {
  final f = find.text(text).first;
  final scrollable = Scrollable.of(tester.element(f));
  final dy = tester.getTopLeft(f).dy - y;
  final pos = scrollable.position;
  pos.jumpTo((pos.pixels + dy).clamp(pos.minScrollExtent, pos.maxScrollExtent));
  await tester.pump();
}

// ---------------------------------------------------------------------------
// Rendering
// ---------------------------------------------------------------------------

enum _Form { iphone, ipad }

void _setView(WidgetTester tester, _Form form) {
  if (form == _Form.iphone) {
    tester.view.physicalSize = Size(1320, _tall ? 2868 * 3 : 2868);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
    tester.view.viewPadding =
        const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
  } else {
    tester.view.physicalSize = Size(2064, _tall ? 2752 * 2 : 2752);
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 20 * 2);
    tester.view.viewPadding =
        const FakeViewPadding(top: 24 * 2, bottom: 20 * 2);
  }
  addTearDown(tester.view.reset);
}

GoRouter _router(String location, Map<String, WidgetBuilder> screens) =>
    GoRouter(initialLocation: location, routes: [
      ShellRoute(
        builder: (context, state, child) =>
            MainLayout(currentRoute: state.matchedLocation, child: child),
        routes: [
          for (final e in screens.entries)
            GoRoute(path: e.key, builder: (context, _) => e.value(context)),
        ],
      ),
    ]);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)));
    for (var j = 0; j < 8; j++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = (element.widget as Image).image;
      await precacheImage(image, element);
    }
    final ctx = find.byType(MainLayout).evaluate().firstOrNull;
    if (ctx != null) {
      await precacheImage(
          const AssetImage('lib/assets/artic_logo.png'), ctx);
    }
  });
  for (var j = 0; j < 10; j++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Text styled without a font family renders in the platform font on a
/// device, but as solid boxes in the test engine. Record where such text is
/// so the compositor can redraw it in Inter (see compose.py).
List<Map<String, dynamic>> _platformFontText(WidgetTester tester, _Form form) {
  final out = <Map<String, dynamic>>[];
  final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
  void visit(RenderObject o) {
    if (o is RenderParagraph && o.attached && o.hasSize) {
      final style = o.text.style;
      final plain = o.text.toPlainText();
      if (style != null &&
          style.fontFamily == null &&
          plain.trim().isNotEmpty) {
        final boxes = o.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: plain.length));
        if (boxes.isNotEmpty) {
          var r = boxes.first.toRect();
          for (final b in boxes.skip(1)) {
            r = r.expandToInclude(b.toRect());
          }
          final g = MatrixUtils.transformRect(o.getTransformTo(null), r);
          if (g.overlaps(Offset.zero & screen)) {
            out.add({
              'text': plain,
              'left': g.left,
              'top': g.top,
              'width': g.width,
              'height': g.height,
              'fontSize': (style.fontSize ?? 14) *
                  (g.height / (r.height == 0 ? 1 : r.height)),
              'weight': (style.fontWeight ?? FontWeight.w400).value,
              'align': o.textAlign.name,
            });
          }
        }
      }
    }
    o.visitChildren(visit);
  }

  visit(tester.binding.renderViews.first);
  return out;
}

Future<void> _capture(WidgetTester tester, String name, _Form form) async {
  final dir = Directory('$_out/${form.name}')..createSync(recursive: true);
  final fixups = _platformFontText(tester, form);
  final fixFile = File('${dir.path}/$name.fixups.json');
  if (fixups.isEmpty) {
    if (fixFile.existsSync()) fixFile.deleteSync();
  } else {
    fixFile.writeAsStringSync(jsonEncode({
      'scale': form == _Form.iphone ? 3 : 2,
      'items': fixups,
    }));
    // ignore: avoid_print
    print('$name/${form.name}: ${fixups.length} platform-font labels');
  }
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')));
    final image =
        await boundary.toImage(pixelRatio: form == _Form.iphone ? 3 : 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('${dir.path}/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('wrote ${dir.path}/$name.png');
}

Future<void> _shootRoute(
  WidgetTester tester, {
  required String name,
  required _Form form,
  required String route,
  required WidgetBuilder screen,
  /// Returns false when the screen must be captured without settling.
  Future<bool> Function(WidgetTester tester)? interact,
}) async {
  _setView(tester, form);
  final router = _router(route, {route: screen});
  await tester.pumpWidget(RepaintBoundary(
    key: const ValueKey('shot'),
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: articMobileTheme(),
      routerConfig: router,
    ),
  ));
  await _settle(tester);
  if (interact != null) {
    if (await interact(tester)) await _settle(tester);
  }
  final error = tester.takeException();
  if (error != null) {
    // ignore: avoid_print
    print('EXCEPTION in $name/${form.name}: $error');
  }
  await _capture(tester, name, form);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 30));
  router.dispose();
}

void main() {
  setUpAll(_loadAllFonts);
  tearDownAll(() {
    // ignore: avoid_print
    print('Unmocked requests:\n  ${_unknown.join('\n  ')}');
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'AUTHTOKENKEY': 'demo-token',
      'USEREUIDKEY': 42,
      'BUSINESSUIDKEY': 123,
      'ai_chat_history_v1_123_HF-CS-01': jsonEncode(_chatHistory),
    });
    GoogleFonts.config.allowRuntimeFetching = false;
    GoogleMapsFlutterPlatform.instance = _NoMap();
    Tone.dark = false;
    Constants.myBusiness = Business(
        businessUid: 123,
        businessName: 'Harbour Fresh Foods',
        isActive: true,
        activeDevicesCount: 12,
        isPrimary: true);
    Constants.business_name = 'Harbour Fresh Foods';
    Constants.business_uid = 123;
    Constants.myDisplayname = 'Naledi Khumalo';
    Constants.myFirstname = 'Naledi';
    Constants.myEmail = 'naledi@harbourfresh.example';
    dashboard.latestDeviceDataList = [];
    dashboard.selectedDeviceId = null;
  });

  bool want(String name) => _only.isEmpty || _only.split(',').contains(name);

  final shots = <({
    String name,
    String route,
    WidgetBuilder screen,
    Future<bool> Function(WidgetTester, _Form)? interact
  })>[
    (
      name: 'dashboard',
      route: '/dashboard-home',
      screen: (_) => const dashboard.ArticDashboardTab(),
      interact: null,
    ),
    (
      name: 'alerts',
      route: '/alerts',
      screen: (_) => const NotificationPage(),
      interact: null,
    ),
    (
      name: 'maintenance',
      route: '/maintenance',
      screen: (_) => MaintenanceDashboard(),
      interact: null,
    ),
    (
      name: 'gas',
      route: '/dashboard-home',
      screen: (_) => const dashboard.ArticDashboardTab(),
      interact: (t, form) async {
        final card = find.text('Kitchen LPG 48 kg').first;
        if (form == _Form.iphone) {
          await t.ensureVisible(card);
          await t.pump();
        }
        await t.tap(card);
        return true;
      },
    ),
    (
      name: 'assistant',
      route: '/dashboard-home',
      screen: (_) => const dashboard.ArticDashboardTab(),
      interact: (t, form) async {
        if (form == _Form.iphone) {
          await t.tap(find.byTooltip('Ask the assistant'));
        } else {
          await t.tap(find.text('Ask the assistant'));
        }
        await _settle(t);
        await t.enterText(find.byType(TextField).last,
            'How much energy did it use this week?');
        await t.pump();
        await t.tap(find.byIcon(Iconsax.send_1));
        return true;
      },
    ),
    (
      name: 'performance',
      route: '/device-performance',
      screen: (_) =>
          const performance.DevicePeformanceDashboard(companyId: 123),
      // The 4-column zone grid only fits beside a narrow sidebar, and the
      // fully collapsed sidebar header is 4 px too tight, so stop the
      // collapse animation at ~86 px (260 of 300 ms).
      interact: (t, form) async {
        if (form != _Form.ipad) {
          await _scrollTextTo(t, 'All Zones Temperature Trends', 410);
          return true;
        }
        await t.tap(find.byIcon(CupertinoIcons.chevron_left));
        await t.pump();
        await t.pump(const Duration(milliseconds: 260));
        await t.pump();
        return false;
      },
    ),
  ];

  for (final form in _Form.values) {
    for (final shot in shots) {
      if (!want(shot.name)) continue;
      testWidgets('${shot.name} ${form.name}',
          (tester) => http.runWithClient(
              () => _shootRoute(tester,
                  name: shot.name,
                  form: form,
                  route: shot.route,
                  screen: shot.screen,
                  interact: shot.interact == null
                      ? null
                      : (t) => shot.interact!(t, form)),
              _client));
    }
  }
}
