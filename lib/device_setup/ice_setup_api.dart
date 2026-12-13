import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/Constants.dart';
import '../models/device.dart';
import '../services/shared_preferences.dart';
import 'ice_firmware_config.dart';

class IceSetupException implements Exception {
  const IceSetupException(this.message);
  final String message;
  @override
  String toString() => message;
}

class IceSetupApi {
  const IceSetupApi();

  Future<Map<String, dynamic>> _post(Device device, String action) async {
    if (device.id == null ||
        device.id! <= 0 ||
        device.deviceType != 'device3') {
      throw const IceSetupException(
          'Save this ice device in your workspace first.');
    }
    final token = await Sharedprefs.getAuthTokenPreference();
    final businessId = await Sharedprefs.getBusinessUidSharedPreference();
    if (token == null || token.isEmpty || businessId == null) {
      throw const IceSetupException(
          'Sign in and select your workspace before setting up a board.');
    }
    try {
      final response = await http
          .post(
            Uri.parse(
                '${Constants.articBaseUrl2}api/devices/mqtt-login/$action/'),
            headers: {
              'Authorization': 'Token $token',
              'Content-Type': 'application/json',
              'Cache-Control': 'no-store'
            },
            body:
                jsonEncode({'business_id': businessId, 'device_id': device.id}),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw IceSetupException(switch (response.statusCode) {
          401 => 'Your session expired. Sign in again.',
          403 => 'You do not have access to set up this device.',
          404 => 'This device is not registered in the selected workspace.',
          _ =>
            'The server could not prepare the connection. Retry when your internet connection is available.',
        });
      }
      final result = jsonDecode(response.body);
      if (result is! Map<String, dynamic> || result['success'] != true) {
        throw const IceSetupException(
            'The server could not confirm the device settings.');
      }
      return result;
    } on TimeoutException {
      throw const IceSetupException(
          'The request timed out. Check your internet connection. No firmware settings were copied.');
    } on FormatException {
      throw const IceSetupException(
          'The server returned an unexpected response. Please retry.');
    } on http.ClientException {
      throw const IceSetupException(
          'Could not reach the server. Check your internet connection.');
    }
  }

  Future<Map<String, dynamic>> status(Device device) => _post(device, 'status');

  Future<IceFirmwareConfig> issue(Device device) async {
    final response = await _post(device, 'issue');
    final credentials = response['credentials'];
    if (credentials is! Map<String, dynamic>) {
      throw const IceSetupException('No connection settings were returned.');
    }
    return IceFirmwareConfig.validate(credentials,
        registeredId: device.id!, deviceId: device.deviceId);
  }
}
