/// Tujuan pengiriman telemetry (Firebase, buffer lokal, atau test double).
abstract interface class TelemetrySink {
  Future<void> logEvent(String name, Map<String, Object> parameters);

  Future<void> recordError(
    Object error,
    StackTrace stack, {
    required bool fatal,
    String? reason,
  });
}
