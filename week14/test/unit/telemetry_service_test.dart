import 'package:flutter_test/flutter_test.dart';
import 'package:week14_monitoring/telemetry/analytics_event.dart';
import 'package:week14_monitoring/telemetry/memory_telemetry_sink.dart';
import 'package:week14_monitoring/telemetry/telemetry_entry.dart';
import 'package:week14_monitoring/telemetry/telemetry_service.dart';
import 'package:week14_monitoring/telemetry/telemetry_sink.dart';

class _FailingSink implements TelemetrySink {
  int eventCalls = 0;
  int errorCalls = 0;

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async {
    eventCalls++;
    throw StateError('sink mati');
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    required bool fatal,
    String? reason,
  }) async {
    errorCalls++;
    throw StateError('sink mati');
  }
}

void main() {
  group('TelemetryService', () {
    test('meneruskan event tersanitasi ke seluruh sink', () async {
      final memorySink = MemoryTelemetrySink();
      final service = TelemetryService(sinks: [memorySink]);

      await service.logEvent(
        AnalyticsEvent.taskCreated,
        parameters: {'priority': 'Tinggi', 'task_title': 'Rahasia'},
      );

      expect(memorySink.entries, hasLength(1));
      final entry = memorySink.entries.single;
      expect(entry.type, TelemetryEntryType.event);
      expect(entry.name, 'task_created');
      expect(entry.parameters, equals({'priority': 'Tinggi'}));
    });

    test('kegagalan satu sink tidak menghentikan sink lain', () async {
      final memorySink = MemoryTelemetrySink();
      final failing = _FailingSink();
      final service = TelemetryService(sinks: [failing, memorySink]);

      await service.logEvent(AnalyticsEvent.appOpen, parameters: {});
      await service.recordError(
        StateError('boom'),
        StackTrace.current,
        fatal: false,
      );

      expect(failing.eventCalls, equals(1));
      expect(failing.errorCalls, equals(1));
      expect(memorySink.entries, hasLength(2));
    });

    test('error dan alasan disamarkan sebelum masuk buffer', () async {
      final memorySink = MemoryTelemetrySink();
      final service = TelemetryService(sinks: [memorySink]);

      await service.recordError(
        Exception('login gagal untuk beta@example.com token=abc123'),
        StackTrace.current,
        fatal: true,
        reason: 'login beta@example.com',
      );

      final entry = memorySink.entries.single;
      expect(entry.type, TelemetryEntryType.error);
      expect(entry.fatal, isTrue);
      expect(entry.message, contains('[EMAIL_REDACTED]'));
      expect(entry.message, isNot(contains('beta@example.com')));
      expect(entry.reason, isNot(contains('beta@example.com')));
    });

    test('buffer lokal membatasi jumlah entri', () async {
      final memorySink = MemoryTelemetrySink(maxEntries: 2);
      final service = TelemetryService(sinks: [memorySink]);

      for (var i = 0; i < 5; i++) {
        await service.logEvent(
          AnalyticsEvent.telemetryTest,
          parameters: {'source': 'test_$i'},
        );
      }

      expect(memorySink.entries, hasLength(2));
      expect(
        memorySink.entries.map((e) => e.parameters['source']),
        equals(['test_3', 'test_4']),
      );
    });
  });
}
