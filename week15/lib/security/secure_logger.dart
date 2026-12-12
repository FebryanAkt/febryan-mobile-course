import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../telemetry/pii_redactor.dart';

/// Logger yang hanya aktif pada build debug dan selalu meredaksi data
/// sensitif sebelum ditulis.
///
/// Pada build release tidak ada output log ke console; error tetap dikirim ke
/// Crashlytics melalui `TelemetryService` dengan redaksi yang sama.
class SecureLogger {
  const SecureLogger._();

  static void debug(String message, {String name = 'app.debug'}) {
    if (!kDebugMode) return;
    developer.log(PiiRedactor.redact(message), name: name);
  }

  static void error(
    Object error,
    StackTrace stackTrace, {
    String name = 'app.error',
  }) {
    if (!kDebugMode) return;
    developer.log(
      PiiRedactor.redactError(error),
      name: name,
      stackTrace: stackTrace,
    );
  }
}
