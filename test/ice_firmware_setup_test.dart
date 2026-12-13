import 'dart:convert';
import 'package:artic_sentinel/device_setup/ice_firmware_config.dart';
import 'package:artic_sentinel/device_setup/ice_setup_api.dart';
import 'package:artic_sentinel/device_setup/ice_setup_screen.dart';
import 'package:artic_sentinel/models/device.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

final board = Device(
    id: 21, name: 'Ice machine 1', deviceId: '0X000020', deviceType: 'device3');
Map<String, dynamic> credentials() => {
      'device_id': '0X000020',
      'mqtt_host': 'api.articsentinel.com',
      'mqtt_client_id': 'AS_00000000000000000015',
      'mqtt_user': '0X000020',
      'mqtt_pass': 'test-secret-only',
      'mqtt_port': 8883,
      'mqtt_tls': true,
      'topic': 'device3/0X000020/data',
    };
IceFirmwareConfig config() => IceFirmwareConfig.validate(credentials(),
    registeredId: 21, deviceId: '0X000020');

class FakeIceApi extends IceSetupApi {
  int issues = 0, checks = 0;
  bool issued = false;
  DateTime? report;
  @override
  Future<IceFirmwareConfig> issue(Device device) async {
    issues++;
    issued = true;
    return config();
  }

  @override
  Future<Map<String, dynamic>> status(Device device) async {
    checks++;
    return {
      'success': true,
      'supported': true,
      'issued': issued,
      'transport': 'login',
      'mqtt_client_id': credentials()['mqtt_client_id'],
      'topic': credentials()['topic'],
      'last_login_report_at': report?.toIso8601String()
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues(
        {'BUSINESSUIDKEY': 12, 'AUTHTOKENKEY': 'test-token'});
  });
  test('rejects another board, shared topic and insecure credentials', () {
    for (final change in [
      {'device_id': '0X000072'},
      {'mqtt_user': 'surprise'},
      {'mqtt_client_id': 'ESP32Client3222'},
      {'topic': 'device3/data'},
      {'mqtt_port': 1883},
      {'mqtt_tls': false},
      {'mqtt_pass': ''},
      {'mqtt_host': 'other.example'},
    ]) {
      expect(
          () => IceFirmwareConfig.validate({...credentials(), ...change},
              registeredId: 21, deviceId: '0X000020'),
          throwsFormatException);
    }
  });
  test('header safely quotes Wi-Fi and uses only scoped server settings', () {
    final header =
        config().header(ssid: 'Kitchen "WiFi"\\\né', wifiPassword: 'abc"\\123');
    expect(header, contains(r'Kitchen \"WiFi\"\\\012\303\251'));
    expect(header, contains('ARTIC_MQTT_PORT = 8883'));
    expect(header, contains('device3/0X000020/data'));
    expect(() => config().header(ssid: 'x' * 33, wifiPassword: ''),
        throwsFormatException);
    expect(() => config().header(ssid: 'x', wifiPassword: 'a\u0000b'),
        throwsFormatException);
  });
  test('connection requires fresh own-board authenticated message', () {
    final start = DateTime.utc(2026, 11, 25, 20);
    final now = start.add(const Duration(minutes: 2));
    final status = <String, dynamic>{
      'supported': true,
      'issued': true,
      'transport': 'login',
      'mqtt_client_id': credentials()['mqtt_client_id'],
      'topic': credentials()['topic'],
      'last_login_report_at': now.toIso8601String()
    };
    bool check(Map<String, dynamic> s) => iceConnectionConfirmed(s,
        registeredId: 21, deviceId: '0X000020', startedAt: start, now: now);
    expect(check(status), isTrue);
    for (final change in [
      {'last_login_report_at': start.toIso8601String()},
      {
        'last_login_report_at':
            now.add(const Duration(minutes: 1)).toIso8601String()
      },
      {'last_login_report_at': null},
      {'transport': 'legacy'},
      {'issued': false},
      {'topic': 'device3/0X000072/data'},
      {'mqtt_client_id': 'ESP32Client3222'},
    ]) {
      expect(check({...status, ...change}), isFalse);
    }
  });
  test(
      'status is scoped and read-only; API errors never expose response secrets',
      () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      expect(request.headers['Authorization'], 'Token test-token');
      expect(jsonDecode(request.body), {'business_id': 12, 'device_id': 21});
      return http.Response(jsonEncode({'success': true, 'issued': false}), 200);
    });
    await http.runWithClient(
        () => const IceSetupApi().status(board), () => client);
    expect(paths, ['/api/devices/mqtt-login/status/']);
    await http.runWithClient(() async {
      try {
        await const IceSetupApi().status(board);
        fail('expected error');
      } on IceSetupException catch (e) {
        expect(e.message, isNot(contains('SECRET')));
      }
    }, () => MockClient((_) async => http.Response('SECRET', 403)));
  });
  testWidgets(
      'opening never rotates; existing login requires explicit replacement; copying and checking do not rotate',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? copied;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    final api = FakeIceApi()..issued = true;
    await tester
        .pumpWidget(MaterialApp(home: IceSetupScreen(device: board, api: api)));
    await tester.pumpAndSettle();
    expect(api.issues, 0);
    final generate =
        find.widgetWithText(FilledButton, 'Generate firmware settings');
    expect(tester.widget<FilledButton>(generate).onPressed, isNull);
    await tester.enterText(
        find.byType(TextFormField).first, 'Installation WiFi');
    await tester.enterText(
        find.byType(TextFormField).last, 'private-test-password');
    final replace =
        find.text('I am ready to replace the login and reflash this board.');
    await tester.ensureVisible(replace);
    await tester.tap(replace);
    await tester.pumpAndSettle();
    await tester.tap(generate);
    await tester.pumpAndSettle();
    expect(api.issues, 1);
    final copy = find.text('Copy private firmware header');
    await tester.ensureVisible(copy);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copied, contains('private-test-password'));
    await tester.tap(find.text('I have flashed the board'));
    await tester.pumpAndSettle();
    api.report = DateTime.utc(2020);
    await tester.tap(find.text('Check connection'));
    await tester.pumpAndSettle();
    expect(find.text('Your board has checked in'), findsNothing);
    api.report = DateTime.now().toUtc().add(const Duration(seconds: 1));
    await tester.tap(find.text('Check connection'));
    await tester.pumpAndSettle();
    expect(find.text('Your board has checked in'), findsOneWidget);
    expect(api.issues, 1);
    expect(tester.takeException(), isNull);
  });
  for (final width in [320.0, 430.0, 1100.0]) {
    testWidgets('prepare layout fits width $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
          MaterialApp(home: IceSetupScreen(device: board, api: FakeIceApi())));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
