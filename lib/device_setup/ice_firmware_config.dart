import 'dart:convert';
import '../gasmon/scale_connection_identity.dart';

/// Provisioning for hardcoded ice firmware; no Bluetooth transport is used.
class IceFirmwareConfig {
  IceFirmwareConfig._(this.settings);
  final Map<String, dynamic> settings;

  factory IceFirmwareConfig.validate(Map<String, dynamic> value,
      {required int registeredId, required String deviceId}) {
    const keys = [
      'device_id',
      'mqtt_host',
      'mqtt_client_id',
      'mqtt_user',
      'mqtt_pass',
      'topic'
    ];
    if (keys.any(
            (key) => value[key] is! String || (value[key] as String).isEmpty) ||
        value['device_id'] != deviceId ||
        value['mqtt_client_id'] != assignedScaleClientId(registeredId) ||
        value['mqtt_user'] != deviceId ||
        value['topic'] != 'device3/$deviceId/data' ||
        value['mqtt_host'] != 'api.articsentinel.com' ||
        value['mqtt_port'] != 8883 ||
        value['mqtt_tls'] != true) {
      throw const FormatException(
          'The server did not return matching ice-device settings. Nothing was copied.');
    }
    return IceFirmwareConfig._(Map.unmodifiable({
      for (final key in [...keys, 'mqtt_port', 'mqtt_tls']) key: value[key],
    }));
  }

  String get clientId => settings['mqtt_client_id'] as String;
  String get topic => settings['topic'] as String;

  /// ASCII-only C++ literals, with fixed-width octal escapes for UTF-8 bytes.
  /// Quotes, newlines and backslashes in Wi-Fi credentials cannot become code.
  static String cppString(String value) {
    final out = StringBuffer('"');
    for (final byte in utf8.encode(value)) {
      if (byte == 34 || byte == 92) {
        out.write('\\${String.fromCharCode(byte)}');
      } else if (byte >= 32 && byte <= 126) {
        out.write(String.fromCharCode(byte));
      } else {
        out.write('\\${byte.toRadixString(8).padLeft(3, '0')}');
      }
    }
    return '${out.toString()}"';
  }

  String header({required String ssid, required String wifiPassword}) {
    if (ssid.isEmpty ||
        utf8.encode(ssid).length > 32 ||
        ssid.contains('\u0000') ||
        wifiPassword.contains('\u0000')) {
      throw const FormatException(
          'Enter a Wi-Fi name of 1–32 bytes, without null characters.');
    }
    final values = {
      'ARTIC_WIFI_SSID': ssid,
      'ARTIC_WIFI_PASSWORD': wifiPassword,
      'ARTIC_DEVICE_ID': settings['device_id'] as String,
      'ARTIC_MQTT_HOST': settings['mqtt_host'] as String,
      'ARTIC_MQTT_CLIENT_ID': clientId,
      'ARTIC_MQTT_USER': settings['mqtt_user'] as String,
      'ARTIC_MQTT_PASSWORD': settings['mqtt_pass'] as String,
      'ARTIC_MQTT_TOPIC': topic,
    };
    return '''#pragma once
// Artic Sentinel: private settings for ONE ice board. Do not commit or share publicly.
// Use WiFiClientSecure with a trusted CA certificate. Do not use setInsecure().
${values.entries.map((e) => 'static const char ${e.key}[] = ${cppString(e.value)};').join('\n')}
static const unsigned short ARTIC_MQTT_PORT = 8883;
static const bool ARTIC_MQTT_TLS = true;
''';
  }
}

bool iceConnectionConfirmed(Map<String, dynamic> value,
    {required int registeredId,
    required String deviceId,
    required DateTime startedAt,
    required DateTime now}) {
  final at = DateTime.tryParse(value['last_login_report_at'] as String? ?? '');
  return value['supported'] == true &&
      value['issued'] == true &&
      value['transport'] == 'login' &&
      value['mqtt_client_id'] == assignedScaleClientId(registeredId) &&
      value['topic'] == 'device3/$deviceId/data' &&
      isReadingAfterSetup(at, startedAt, now) &&
      now.difference(at!) <= const Duration(minutes: 6);
}
