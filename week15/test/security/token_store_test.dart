import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week15_security/security/secure_token_store.dart';
import 'package:week15_security/security/token_store.dart';

void main() {
  group('InMemoryTokenStore', () {
    test('menyimpan, membaca, dan menghapus token', () async {
      final store = InMemoryTokenStore();
      await store.save(accessToken: 'access', refreshToken: 'refresh');

      expect(await store.readAccessToken(), equals('access'));
      expect(await store.readRefreshToken(), equals('refresh'));

      await store.clear();

      expect(await store.readAccessToken(), isNull);
      expect(await store.readRefreshToken(), isNull);
    });
  });

  group('SecureTokenStore', () {
    late Map<String, String> backingStore;
    late SecureTokenStore store;

    setUp(() {
      backingStore = <String, String>{};
      FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
        backingStore,
      );
      store = SecureTokenStore(const FlutterSecureStorage());
    });

    test('menulis token ke secure storage, bukan penyimpanan biasa', () async {
      await store.save(
        accessToken: 'access-token-uji',
        refreshToken: 'refresh-token-uji',
      );

      expect(backingStore['secure_access_token'], equals('access-token-uji'));
      expect(backingStore['secure_refresh_token'], equals('refresh-token-uji'));
    });

    test('logout menghapus access dan refresh token', () async {
      await store.save(accessToken: 'access', refreshToken: 'refresh');

      await store.clear();

      expect(await store.readAccessToken(), isNull);
      expect(await store.readRefreshToken(), isNull);
      expect(backingStore, isEmpty);
    });

    test('self-test menulis, membaca, lalu membersihkan nilai uji', () async {
      expect(await store.selfTest(), isTrue);
      expect(backingStore.containsKey('secure_storage_self_test'), isFalse);
    });
  });
}
