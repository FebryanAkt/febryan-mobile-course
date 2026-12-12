import 'package:flutter/foundation.dart';

import '../security/secure_logger.dart';
import 'analytics_event.dart';
import 'firebase_telemetry_sink.dart';
import 'pii_redactor.dart';
import 'telemetry_sink.dart';

/// Facade telemetry aplikasi.
///
/// Semua event melewati katalog [AnalyticsEvent] sebelum diteruskan ke sink.
/// Kegagalan satu sink tidak boleh menghentikan aplikasi atau sink lainnya.
class TelemetryService {
  TelemetryService({List<TelemetrySink> sinks = const []})
    : _sinks = List<TelemetrySink>.of(sinks);

  final List<TelemetrySink> _sinks;

  bool get hasFirebaseSink =>
      _sinks.any((sink) => sink is FirebaseTelemetrySink);

  int get sinkCount => _sinks.length;

  void addSink(TelemetrySink sink) => _sinks.add(sink);

  Future<void> logEvent(
    AnalyticsEvent event, {
    Map<String, Object> parameters = const {},
  }) async {
    final sanitized = event.sanitize(parameters);
    for (final sink in _sinks) {
      try {
        await sink.logEvent(event.eventName, sanitized);
      } catch (error) {
        SecureLogger.debug(
          'Telemetry sink gagal mencatat event: '
          '${PiiRedactor.redactError(error)}',
          name: 'telemetry.event',
        );
      }
    }
  }

  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
  }) async {
    final safeReason = reason == null ? null : PiiRedactor.redact(reason);
    for (final sink in _sinks) {
      try {
        await sink.recordError(error, stack, fatal: fatal, reason: safeReason);
      } catch (reportingError) {
        SecureLogger.debug(
          'Telemetry sink gagal mencatat error: '
          '${PiiRedactor.redactError(reportingError)}',
          name: 'telemetry.error',
        );
      }
    }
  }

  Future<void> recordFlutterFatalError(FlutterErrorDetails details) {
    return recordError(
      details.exception,
      details.stack ?? StackTrace.empty,
      fatal: true,
      reason: details.context?.toDescription(),
    );
  }
}
