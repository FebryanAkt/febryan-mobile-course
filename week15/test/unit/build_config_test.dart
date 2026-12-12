import 'package:flutter_test/flutter_test.dart';
import 'package:week15_security/config/build_config.dart';

void main() {
  group('BuildConfig - Konfigurasi Non-Secret (--dart-define)', () {
    test('Nilai default appEnv adalah development', () {
      expect(BuildConfig.appEnv, equals('development'));
      expect(BuildConfig.isProduction, isFalse);
    });

    test('Nilai default appVersion adalah kandidat rilis 1.4.0+23', () {
      expect(BuildConfig.appVersion, equals('1.4.0+23'));
      expect(BuildConfig.appVersion, matches(RegExp(r'^\d+\.\d+\.\d+\+\d+$')));
    });

    test('Nilai default apiBaseUrl menggunakan HTTPS publik non-secret', () {
      expect(BuildConfig.apiBaseUrl, startsWith('https://'));
    });

    test('Kanal rilis default adalah internal testing', () {
      expect(BuildConfig.releaseChannel, equals('internal'));
      expect(BuildConfig.gitCommit, equals('local'));
    });
  });
}
