/// Konfigurasi build non-rahasia yang dapat diteruskan melalui `--dart-define`.
///
/// Penting: jangan menyimpan secret, password, token privat, atau keystore di sini
/// karena nilai `--dart-define` dapat diekstrak dari biner aplikasi klien.
class BuildConfig {
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.4.0+23',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.example.com/v1',
  );

  /// Commit kandidat rilis yang diinjeksikan CI saat build AAB.
  static const String gitCommit = String.fromEnvironment(
    'GIT_COMMIT',
    defaultValue: 'local',
  );

  /// Kanal distribusi: `internal`, `closed`, atau `production`.
  static const String releaseChannel = String.fromEnvironment(
    'RELEASE_CHANNEL',
    defaultValue: 'internal',
  );

  static bool get isProduction => appEnv == 'production';
}
