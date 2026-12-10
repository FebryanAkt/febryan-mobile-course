import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week14_monitoring/pages/telemetry_debug_page.dart';
import 'package:week14_monitoring/telemetry/memory_telemetry_sink.dart';
import 'package:week14_monitoring/telemetry/telemetry_entry.dart';
import 'package:week14_monitoring/telemetry/telemetry_service.dart';

void main() {
  late MemoryTelemetrySink sink;
  late TelemetryService telemetry;

  setUp(() {
    sink = MemoryTelemetrySink();
    telemetry = TelemetryService(sinks: [sink]);
  });

  Widget createPage() {
    return MaterialApp(
      home: TelemetryDebugPage(telemetry: telemetry, memorySink: sink),
    );
  }

  group('TelemetryDebugPage', () {
    testWidgets('menampilkan status buffer lokal saat Firebase tidak aktif', (
      tester,
    ) async {
      await tester.pumpWidget(createPage());

      expect(
        find.text('Firebase tidak aktif — hanya buffer lokal'),
        findsOneWidget,
      );
      expect(find.text('Belum ada entri telemetry'), findsOneWidget);
    });

    testWidgets('tombol event uji menambahkan entri non-sensitif', (
      tester,
    ) async {
      await tester.pumpWidget(createPage());

      await tester.tap(find.byKey(const Key('send-test-event-button')));
      await tester.pumpAndSettle();

      expect(sink.entries, hasLength(1));
      expect(sink.entries.single.name, equals('telemetry_test'));
      expect(
        sink.entries.single.parameters,
        equals({'source': 'debug_screen'}),
      );
      expect(find.text('telemetry_test (source=debug_screen)'), findsOneWidget);
    });

    testWidgets('error non-fatal dan redaksi tampil tanpa data pribadi', (
      tester,
    ) async {
      await tester.pumpWidget(createPage());

      await tester.tap(find.byKey(const Key('send-non-fatal-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('send-redaction-button')));
      await tester.pumpAndSettle();

      expect(sink.entries, hasLength(2));
      expect(
        sink.entries.every((e) => e.type == TelemetryEntryType.error),
        isTrue,
      );

      final redaction = sink.entries.last;
      expect(redaction.summary, contains('[EMAIL_REDACTED]'));
      expect(redaction.summary, contains('[SECRET_REDACTED]'));
      expect(redaction.summary, contains('[URL_REDACTED]'));
      expect(redaction.summary, isNot(contains('beta.tester@example.com')));
      expect(redaction.summary, isNot(contains('rahasia')));
    });
  });
}
