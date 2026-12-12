/// Katalog event Analytics yang diizinkan untuk rilis beta.
///
/// Setiap event hanya boleh membawa parameter yang sudah didaftarkan di sini.
/// Parameter lain dibuang sebelum dikirim ke Firebase Analytics agar isi tugas,
/// email, token, atau data pribadi tidak pernah ikut terkirim.
enum AnalyticsEvent {
  appOpen('app_open', {'app_env'}),
  homeViewed('home_viewed', {'app_env'}),
  betaFeedbackSent('beta_feedback_sent', {'screen_name', 'rating'}),
  taskCreated('task_created', {'priority'}),
  taskCompleted('task_completed', {'priority'}),
  taskReopened('task_reopened', {'priority'}),
  taskDeleted('task_deleted', {'priority'}),
  telemetryTest('telemetry_test', {'source'});

  const AnalyticsEvent(this.eventName, this.allowedParameters);

  /// Nama event yang dikirim ke Firebase Analytics (snake_case).
  final String eventName;

  /// Daftar parameter non-sensitif yang boleh dikirim untuk event ini.
  final Set<String> allowedParameters;

  /// Menyaring parameter agar hanya nilai yang diizinkan dan bertipe didukung
  /// Firebase Analytics (`String`, `int`, `double`) yang lolos.
  ///
  /// Parameter lain — termasuk yang tidak ada di katalog maupun bertipe
  /// `bool`/objek — dibuang, sehingga isi tugas atau data pribadi tidak
  /// pernah terkirim.
  Map<String, Object> sanitize(Map<String, Object> parameters) {
    final sanitized = <String, Object>{};

    for (final entry in parameters.entries) {
      if (!allowedParameters.contains(entry.key)) continue;

      final value = entry.value;
      if (value is String || value is int || value is double) {
        sanitized[entry.key] = value;
      }
    }

    return Map<String, Object>.unmodifiable(sanitized);
  }
}
