import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;
import 'package:artic_sentinel/screens/reports.dart';
import 'package:artic_sentinel/widgets/mobile_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
      'mobile report library fits narrow screen with search and real actions',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await tester.runAsync(() async {
      final manifest =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      for (final entry in manifest) {
        final loader = FontLoader(entry['family']);
        for (final font in entry['fonts']) {
          loader.addFont(rootBundle.load(font['asset']));
        }
        await loader.load();
      }
      for (final family in ['Roboto', 'FlutterTest', '.SF UI Text']) {
        final loader = FontLoader(family)
          ..addFont(
              rootBundle.load('lib/assets/fonts/inter/Inter-Regular.ttf'));
        await loader.load();
      }
    });
    tester.view.physicalSize = const Size(390, 1350);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
          theme: articMobileTheme(),
          home: RepaintBoundary(
              key: key, child: const Scaffold(body: Reports()))));
      await tester.pumpAndSettle();
      expect(find.text('Ice production'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('tmp/reports-modernization').createSync(recursive: true);
        File('tmp/reports-modernization/mobile-reports-screen.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    },
        () => MockClient((request) async => http.Response(
            '{"reports":[{"report_id":"test","report_type":"device_performance","report_name":"TEST FIXTURE - Ice machine production","generated_at":"2026-12-05T08:00:00Z"}]}',
            200)));
  });
}
