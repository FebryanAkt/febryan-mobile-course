// Harness screenshot UI untuk laporan praktikum.
//
// File ini sengaja diletakkan di luar folder `test/` agar tidak ikut pada
// `flutter test` biasa (golden image bergantung pada font/platform). Jalankan:
//
//   flutter test tool/screenshots/app_screenshots_test.dart --update-goldens
//
// Hasil PNG ditulis ke folder `screenshots/`.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week14_monitoring/pages/task_page.dart';
import 'package:week14_monitoring/telemetry/memory_telemetry_sink.dart';
import 'package:week14_monitoring/telemetry/telemetry_service.dart';

const _phoneSize = Size(390, 844);

Future<void> _loadFonts() async {
  const fontDir = r'C:\src\flutter\bin\cache\artifacts\material_fonts';
  final fonts = <String, List<String>>{
    'Roboto': ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf'],
    'MaterialIcons': ['materialicons-regular.otf'],
  };

  for (final entry in fonts.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      final bytes = await File('$fontDir\\$file').readAsBytes();
      loader.addFont(
        Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)),
      );
    }
    await loader.load();
  }
}

Future<void> _pumpApp(
  WidgetTester tester, {
  TelemetryService? telemetry,
  MemoryTelemetrySink? memorySink,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        platform: TargetPlatform.android,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
      ),
      home: TaskPage(telemetry: telemetry, memorySink: memorySink),
    ),
  );
  await tester.pumpAndSettle();
}

/// flutter_test menonaktifkan shadow demi determinisme, sehingga elevasi
/// digambar sebagai garis hitam tebal. Untuk laporan, shadow asli diaktifkan
/// sebelum widget di-pump, lalu dikembalikan sebelum test berakhir agar
/// invariant bawaan test framework tetap valid.
Future<void> _withRealShadows(Future<void> Function() body) async {
  debugDisableShadows = false;
  try {
    await body();
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('screenshot home', (tester) async {
    tester.view.physicalSize = _phoneSize * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await _withRealShadows(() async {
      await _pumpApp(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../screenshots/app-home.png'),
      );
    });
  });

  testWidgets('screenshot beta feedback dialog', (tester) async {
    tester.view.physicalSize = _phoneSize * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await _withRealShadows(() async {
      await _pumpApp(tester);
      await tester.tap(find.byKey(const Key('beta-feedback-button')));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../screenshots/app-beta-feedback.png'),
      );
    });
  });

  testWidgets('screenshot telemetry debug', (tester) async {
    tester.view.physicalSize = _phoneSize * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await _withRealShadows(() async {
      final sink = MemoryTelemetrySink();
      final telemetry = TelemetryService(sinks: [sink]);

      await _pumpApp(tester, telemetry: telemetry, memorySink: sink);
      await tester.tap(find.byKey(const Key('open-telemetry-debug-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('send-test-event-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('send-non-fatal-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('send-redaction-button')));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../screenshots/app-telemetry-debug.png'),
      );
    });
  });
}
