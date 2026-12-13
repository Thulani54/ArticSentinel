import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:artic_sentinel/gasmon/gas_api.dart';
import 'package:artic_sentinel/gasmon/gas_setup_card.dart';
import 'package:artic_sentinel/gasmon/scale_calibration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const config = GasConfig(
    gasCapacityKg: 9,
    tareKg: 12,
    pricePerKg: 30,
    lowPct: 20,
    warningPct: 50,
    isDefault: false,
    calibrationCoefficient: 1.05);

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  test('preview and known weight preserve zero and reject invalid numbers', () {
    expect(previewCalibratedWeight(20, 1.05), 21);
    expect(previewCalibratedWeight(0, 1.05), 0);
    expect(previewCalibratedWeight(null, 1), isNull);
    expect(coefficientFromKnownWeight(21, 20), 1.05);
    expect(coefficientFromKnownWeight(10, 0), isNull);
    for (final value in [double.nan, double.infinity, 0.0, -1.0, 11.0]) {
      expect(validCalibrationCoefficient(value), isFalse);
    }
  });
  test(
      'known-weight calculation requests fresh raw telemetry, rejecting stale or zero',
      () async {
    SharedPreferences.setMockInitialValues({});
    for (final minutes in [0, 5]) {
      await http.runWithClient(() async {
        if (minutes == 0) {
          expect(await GasApi.calibrationWeight(deviceId: 42), 20);
        } else {
          await expectLater(GasApi.calibrationWeight(deviceId: 42),
              throwsA(isA<GasApiException>()));
        }
      },
          () => MockClient((request) async => http.Response(
              jsonEncode({
                'latest': {
                  'time': DateTime.now()
                      .toUtc()
                      .subtract(Duration(minutes: minutes))
                      .toIso8601String(),
                  'raw_gross_kg': 20,
                  'gross_kg': 21,
                }
              }),
              200)));
    }
  });
  test('config round trips coefficient and preserves old server compatibility',
      () {
    expect(GasConfig.fromJson(config.toJson()).calibrationCoefficient, 1.05);
    final legacy = config.toJson()..remove('calibration_coefficient');
    final parsed = GasConfig.fromJson(legacy);
    expect(parsed.calibrationCoefficient, 1);
    expect(parsed.calibrationSupported, isFalse);
    expect(parsed.toJson().containsKey('calibration_coefficient'), isFalse);
  });
  testWidgets(
      'mobile preview uses raw weight; calculate, reset and save are explicit',
      (tester) async {
    tester.view.physicalSize = const Size(375, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    GasConfig? saved;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
      child: GasSetupCard(
          config: config,
          scaleGrossKg: 21,
          rawGrossKg: 20,
          readingIsFresh: true,
          onSave: (value) async {
            saved = value;
          }),
    ))));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('20.000 kg → 21.000 kg adjusted'), findsOneWidget);
    final known = find.widgetWithText(TextField, 'Known total weight (kg)');
    await tester.ensureVisible(known);
    await tester.enterText(known, '22');
    await tester.ensureVisible(find.text('Calculate coefficient'));
    await tester.tap(find.text('Calculate coefficient'));
    await tester.pump();
    expect(
        find.textContaining('20.000 kg → 22.000 kg adjusted'), findsOneWidget);
    expect(saved, isNull);
    await tester.ensureVisible(find.text('Save setup'));
    await tester.tap(find.text('Save setup'));
    await tester.pumpAndSettle();
    expect(saved?.calibrationCoefficient, 1.1);
    await tester.ensureVisible(find.text('Reset to 1.0'));
    await tester.tap(find.text('Reset to 1.0'));
    await tester.pump();
    expect(
        find.textContaining('20.000 kg → 20.000 kg adjusted'), findsOneWidget);
    expect(saved?.calibrationCoefficient, 1.1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('calculate fetches a new reading instead of the dialog snapshot', (tester) async {
    int fetched = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: GasSetupCard(config: config, rawGrossKg: 20,
        refreshReading: () async { fetched++; return 25; },
        onSave: (_) async {}),
    ))));
    await tester.pumpAndSettle();
    final known = find.widgetWithText(TextField, 'Known total weight (kg)');
    await tester.ensureVisible(known);
    await tester.enterText(known, '27.5');
    await tester.ensureVisible(find.text('Calculate coefficient'));
    await tester.tap(find.text('Calculate coefficient'));
    await tester.pumpAndSettle();
    expect(fetched, 1);
    expect(find.textContaining('Captured scale weight: 25.000 kg → 27.500 kg adjusted'), findsOneWidget);
    final field = tester.widget<TextField>(find.widgetWithText(TextField, 'Calibration coefficient'));
    expect(field.controller!.text, '1.100000');
    expect(tester.takeException(), isNull);
  });

}
