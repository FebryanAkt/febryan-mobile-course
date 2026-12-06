import 'package:flutter_test/flutter_test.dart';
import 'package:week13_ci_cd/config/build_config.dart';

void main() {
  group('BuildConfig - Konfigurasi Non-Secret (--dart-define)', () {
    test('Nilai default appEnv adalah development', () {
      expect(BuildConfig.appEnv, equals('development'));
      expect(BuildConfig.isProduction, isFalse);
    });

    test('Nilai default appVersion sesuai pubspec.yaml (1.1.0+2)', () {
      expect(BuildConfig.appVersion, equals('1.1.0+2'));
    });

    test('Nilai default apiBaseUrl menggunakan HTTPS publik non-secret', () {
      expect(BuildConfig.apiBaseUrl, startsWith('https://'));
    });
  });
}
