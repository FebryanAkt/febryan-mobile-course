import 'pii_redactor.dart';

enum TelemetryEntryType { event, error }

/// Satu catatan telemetry yang disimpan di buffer lokal perangkat.
///
/// Buffer ini dipakai untuk verifikasi beta dan halaman debug; isinya sudah
/// melewati [PiiRedactor] sehingga tidak menampilkan email/token/URL privat.
class TelemetryEntry {
  const TelemetryEntry({
    required this.type,
    required this.name,
    required this.timestamp,
    this.parameters = const {},
    this.message,
    this.stackTrace,
    this.fatal = false,
    this.reason,
  });

  factory TelemetryEntry.event({
    required String name,
    required Map<String, Object> parameters,
    DateTime? timestamp,
  }) {
    return TelemetryEntry(
      type: TelemetryEntryType.event,
      name: name,
      parameters: Map<String, Object>.unmodifiable(parameters),
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  factory TelemetryEntry.error({
    required Object error,
    required StackTrace stack,
    required bool fatal,
    String? reason,
    DateTime? timestamp,
  }) {
    return TelemetryEntry(
      type: TelemetryEntryType.error,
      name: fatal ? 'fatal_error' : 'non_fatal_error',
      message: PiiRedactor.redactError(error),
      stackTrace: PiiRedactor.redact(stack.toString()),
      fatal: fatal,
      reason: reason == null ? null : PiiRedactor.redact(reason),
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  final TelemetryEntryType type;
  final String name;
  final DateTime timestamp;
  final Map<String, Object> parameters;
  final String? message;
  final String? stackTrace;
  final bool fatal;
  final String? reason;

  String get summary {
    if (type == TelemetryEntryType.event) {
      final paramText = parameters.entries
          .map((entry) => '${entry.key}=${entry.value}')
          .join(', ');
      return paramText.isEmpty ? name : '$name ($paramText)';
    }
    return '${fatal ? 'FATAL' : 'NON-FATAL'} ${reason ?? name}: $message';
  }
}
