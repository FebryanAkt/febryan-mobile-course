import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import '../security/secure_logger.dart';
import 'pii_redactor.dart';
import 'telemetry_sink.dart';

/// Sink Firebase untuk Analytics dan Crashlytics.
///
/// [initialize] mengembalikan `null` bila konfigurasi Firebase belum tersedia
/// (misalnya `google-services.json`/`firebase_options.dart` belum dipasang).
/// Aplikasi tetap berjalan dengan buffer lokal agar pengujian tidak gagal.
class FirebaseTelemetrySink implements TelemetrySink {
  FirebaseTelemetrySink._(this._analytics, this._crashlytics);

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;

  static Future<FirebaseTelemetrySink?> initialize() async {
    try {
      await Firebase.initializeApp();
      final crashlytics = FirebaseCrashlytics.instance;
      await crashlytics.setCrashlyticsCollectionEnabled(true);
      return FirebaseTelemetrySink._(FirebaseAnalytics.instance, crashlytics);
    } catch (error) {
      SecureLogger.debug(
        'Firebase telemetry tidak aktif: ${PiiRedactor.redactError(error)}',
        name: 'firebase.init',
      );
      return null;
    }
  }

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async {
    try {
      await _analytics.logEvent(name: name, parameters: parameters);
    } catch (error) {
      SecureLogger.debug(
        'Analytics logEvent gagal: ${PiiRedactor.redactError(error)}',
        name: 'firebase.analytics',
      );
    }
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    required bool fatal,
    String? reason,
  }) async {
    try {
      await _crashlytics.recordError(
        error,
        stack,
        fatal: fatal,
        reason: reason == null ? null : PiiRedactor.redact(reason),
      );
    } catch (reportingError) {
      SecureLogger.debug(
        'Crashlytics recordError gagal: '
        '${PiiRedactor.redactError(reportingError)}',
        name: 'firebase.crashlytics',
      );
    }
  }
}
