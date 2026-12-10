import 'package:flutter_test/flutter_test.dart';
import 'package:week14_monitoring/telemetry/analytics_event.dart';
import 'package:week14_monitoring/telemetry/pii_redactor.dart';

void main() {
  group('AnalyticsEvent.sanitize', () {
    test('membuang parameter yang tidak terdaftar pada katalog event', () {
      final result = AnalyticsEvent.betaFeedbackSent.sanitize({
        'screen_name': 'home',
        'rating': 5,
        'user_email': 'beta@example.com',
        'task_title': 'Rahasia',
      });

      expect(result, equals({'screen_name': 'home', 'rating': 5}));
      expect(result.containsKey('user_email'), isFalse);
      expect(result.containsKey('task_title'), isFalse);
    });

    test('membuang parameter bertipe yang tidak didukung Analytics', () {
      final result = AnalyticsEvent.telemetryTest.sanitize({
        'source': 'debug_screen',
        'flag': true,
        'payload': <String, Object>{'nested': 'value'},
      });

      expect(result, equals({'source': 'debug_screen'}));
    });

    test('hasil sanitize bersifat unmodifiable', () {
      final result = AnalyticsEvent.appOpen.sanitize({'app_env': 'internal'});

      expect(() => result['app_env'] = 'production', throwsUnsupportedError);
    });

    test('setiap nama event unik dan memakai snake_case', () {
      final names = AnalyticsEvent.values.map((e) => e.eventName).toList();
      expect(names.toSet().length, equals(names.length));
      for (final name in names) {
        expect(name, matches(RegExp(r'^[a-z][a-z0-9_]*$')));
      }
    });
  });

  group('PiiRedactor', () {
    test('menyamarkan email, token, dan URL privat', () {
      final redacted = PiiRedactor.redact(
        'user=beta.tester@example.com '
        'Authorization: Bearer abc.def.ghi '
        'reset=https://private.example.com/reset?token=s3cret',
      );

      expect(redacted, contains('[EMAIL_REDACTED]'));
      expect(redacted, contains('[TOKEN_REDACTED]'));
      expect(redacted, contains('[URL_REDACTED]'));
      expect(redacted, isNot(contains('beta.tester@example.com')));
      expect(redacted, isNot(contains('abc.def.ghi')));
      expect(redacted, isNot(contains('private.example.com')));
    });

    test('menyamarkan JWT, UUID, dan IP address', () {
      final redacted = PiiRedactor.redact(
        'jwt=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0In0.c2lnbmF0dXJl '
        'id=3f2504e0-4f89-11d3-9a0c-0305e82c3301 ip=192.168.1.24',
      );

      expect(redacted, contains('[JWT_REDACTED]'));
      expect(redacted, contains('[UUID_REDACTED]'));
      expect(redacted, contains('[IP_REDACTED]'));
      expect(redacted, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(redacted, isNot(contains('192.168.1.24')));
    });

    test('menyamarkan pasangan key=value sensitif', () {
      final redacted = PiiRedactor.redact('api_key=ABCD1234 password=hunter2');

      expect(redacted, contains('api_key=[SECRET_REDACTED]'));
      expect(redacted, contains('password=[SECRET_REDACTED]'));
      expect(redacted, isNot(contains('ABCD1234')));
      expect(redacted, isNot(contains('hunter2')));
    });

    test('teks tanpa data sensitif tidak berubah', () {
      const message = 'Gagal memuat tugas: koneksi terputus';
      expect(PiiRedactor.redact(message), equals(message));
    });
  });
}
