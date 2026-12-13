import 'package:artic_sentinel/screens/reports.dart';
import 'package:artic_sentinel/widgets/mobile_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  for (final empty in [false, true]) {
    testWidgets(
        'ice report picker ${empty ? 'explains missing equipment' : 'only offers ice devices and relevant metrics'}',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, dynamic> device(int id, String type, String name) => {
            'id': id,
            'device_id': 'TEST-$id',
            'name': name,
            'device_type': type,
            'created_at': '2026-12-01T00:00:00Z',
            'updated_at': '2026-12-01T00:00:00Z',
            'current_status': 'Online',
            'latitude': '0',
            'longitude': '0',
          };
      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(
            theme: articMobileTheme(), home: const Scaffold(body: Reports())));
        await tester.pumpAndSettle();
        final card =
            find.byKey(const ValueKey('configure-report-ice_production'));
        await tester.ensureVisible(card);
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (empty) {
          expect(find.text('No ice machines linked'), findsOneWidget);
          expect(find.text('Generate Report'), findsNothing);
        } else {
          expect(find.text('Ice production report'), findsOneWidget);
          final dropdowns = tester
              .widgetList<DropdownButton<String>>(
                  find.byType(DropdownButton<String>))
              .toList();
          final devices = dropdowns
              .firstWhere((d) => d.items!.any((i) => i.value == 'TEST-1'));
          expect(devices.items!.map((i) => i.value), ['all', 'TEST-1']);
          final metrics = dropdowns
              .firstWhere((d) => d.items!.any((i) => i.value == 'harvest'));
          expect(metrics.items!.map((i) => i.value),
              containsAll(['all', 'harvest', 'temperature', 'water', 'amps']));
          expect(
              metrics.items!.any(
                  (i) => ['pressure', 'power', 'uptime'].contains(i.value)),
              isFalse);
        }
      },
          () => MockClient((request) async => http.Response(
              request.url.path.contains('get_devices_by_client')
                  ? jsonEncode([
                      if (!empty) device(1, 'device3', 'TEST Ice machine'),
                      device(2, 'gas_cylinder', 'TEST Gas')
                    ])
                  : '{"reports":[]}',
              200)));
    });
  }
  testWidgets('refrigeration report offers only refrigeration units',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic> device(int id, String type, String name) => {
          'id': id,
          'device_id': 'TEST-$id',
          'name': name,
          'device_type': type,
          'created_at': '2026-12-01T00:00:00Z',
          'updated_at': '2026-12-01T00:00:00Z',
          'current_status': 'Online',
          'latitude': '0',
          'longitude': '0',
        };
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
          theme: articMobileTheme(), home: const Scaffold(body: Reports())));
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('configure-report-refrigeration'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Refrigeration report'), findsOneWidget);
      final devices = tester
          .widgetList<DropdownButton<String>>(find.byType(DropdownButton<String>))
          .firstWhere((d) => d.items!.any((i) => i.value == 'all' && i.child is Text && (i.child as Text).data == 'All refrigeration units'));
      expect(devices.items!.map((i) => i.value), ['all', 'TEST-1']);
    },
        () => MockClient((request) async => http.Response(
            request.url.path.contains('get_devices_by_client')
                ? jsonEncode([
                    device(1, 'device1', 'TEST Cold room'),
                    device(2, 'device4', 'TEST Compressor'),
                    device(3, 'gas_cylinder', 'TEST Gas'),
                  ])
                : '{"reports":[]}',
            200)));
  });
  testWidgets('phone report history keeps view and download actions reachable',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
          theme: articMobileTheme(), home: const Scaffold(body: Reports())));
      await tester.pumpAndSettle();
      final actions = find.byTooltip('Report actions');
      await tester.ensureVisible(actions);
      await tester.tap(actions);
      await tester.pumpAndSettle();
      expect(find.text('View report'), findsOneWidget);
      expect(find.text('Download report'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
        () => MockClient((request) async => http.Response(
            '{"reports":[{"report_name":"Kitchen performance","generated_at":"2026-10-03T10:00:00Z"}]}',
            200)));
  });
  for (final index in [0, 1, 2]) {
    testWidgets('report $index uses full-width rounded phone controls',
        (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(
            theme: articMobileTheme(), home: const Scaffold(body: Reports())));
        await tester.pumpAndSettle();
        final type = [
          'device_performance',
          'temperature_analytics',
          'alerts_summary'
        ][index];
        final button = find.byKey(ValueKey('configure-report-$type'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final dropdowns = find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(DropdownButton<String>));
        expect(dropdowns, findsAtLeastNWidgets(1));
        for (final dropdown in dropdowns.evaluate()) {
          final decorated = find
              .ancestor(
                  of: find.byWidget(dropdown.widget),
                  matching: find.byType(InputDecorator))
              .first;
          final decoration =
              tester.widget<InputDecorator>(decorated).decoration;
          expect(decoration.fillColor, const Color(0xFFF7F8FA));
          expect((decoration.enabledBorder! as OutlineInputBorder).borderRadius,
              BorderRadius.circular(32));
          expect(tester.getSize(decorated).width, 272);
        }
        if (index == 0) {
          await tester.tap(dropdowns.last);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Temperature Only').last);
          await tester.pumpAndSettle();
          expect(tester.widget<DropdownButton<String>>(dropdowns.last).value,
              'temperature');
        }
        expect(tester.takeException(), isNull);
      },
          () => MockClient((request) async => http.Response(
              request.url.path.contains('get_devices_by_client')
                  ? '[]'
                  : '{"reports":[]}',
              200)));
    });
  }
}
