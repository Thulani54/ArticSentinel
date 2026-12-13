import 'package:artic_sentinel/ice_output/ice_output.dart';
import 'package:artic_sentinel/ice_output/ice_output_card.dart';
import 'package:artic_sentinel/models/device.dart';
import 'package:artic_sentinel/screens/device_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  test('factor validation, calculation and clearing preserve missing values',
      () {
    expect(parseIceFactor(''), isNull);
    expect(parseIceFactor('2.5'), 2.5);
    expect(parseIceFactor('0.001'), .001);
    for (final value in ['0', '-1', '10001', 'NaN', 'Infinity', '2.1234']) {
      expect(() => parseIceFactor(value), throwsFormatException);
    }
    expect(estimatedIceKg(32, 2.5), 80);
    expect(estimatedIceKg(3, .123), .369);
    expect(estimatedIceKg(0, 2.5), 0);
    expect(estimatedIceKg(null, 2.5), isNull);
    expect(estimatedIceKg(32, null), isNull);
    expect(iceKg(80), '80 kg');
    expect(iceKg(0), '0 kg');
    final device = Device.fromJson({
      'id': 23,
      'name': 'Ice',
      'device_id': 'test',
      'device_type': 'device3',
      'ice_kg_per_harvest': '2.500'
    });
    expect(device.iceKgPerHarvest, 2.5);
    expect(device.toJson()['ice_kg_per_harvest'], 2.5);
    expect(
        Device(id: 23, name: 'Ice', deviceId: 'test', deviceType: 'device3')
            .toJson()['ice_kg_per_harvest'],
        isNull);
  });
  testWidgets('output card fits a narrow phone with enlarged text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
                body: SingleChildScrollView(
                    child: IceOutputCard(harvests: 32, factor: 2.5))))));
    expect(find.text('80 kg'), findsOneWidget);
    expect(find.textContaining('32 harvests today'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('editor saves the measured factor', (tester) async {
    Device? saved;
    await tester.pumpWidget(MaterialApp(
        home: DeviceEditorScreen(
      device: Device(
          id: 23,
          name: 'Ice',
          deviceId: 'test',
          deviceType: 'device3',
          iceKgPerHarvest: 1),
      onSave: (device, unit) async {
        saved = device;
      },
    )));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextFormField, 'Kilograms per harvest');
    await tester.ensureVisible(field);
    await tester.enterText(field, '2.5');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(saved?.iceKgPerHarvest, 2.5);
    expect(tester.takeException(), isNull);
  });
}
