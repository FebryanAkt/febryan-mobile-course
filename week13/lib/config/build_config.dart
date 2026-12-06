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
    defaultValue: '1.1.0+2',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.example.com/v1',
  );

  static bool get isProduction => appEnv == 'production';
}
