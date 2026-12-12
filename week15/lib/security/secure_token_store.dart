import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'token_store.dart';

/// Menyimpan token di Android Keystore / iOS Keychain melalui
/// `flutter_secure_storage`.
///
/// Nilai tidak pernah ditulis ke `SharedPreferences` biasa, file JSON, atau log.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: true),
          );

  final FlutterSecureStorage _storage;

  static const _accessKey = 'secure_access_token';
  static const _refreshKey = 'secure_refresh_token';

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessKey);

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _refreshKey);

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  /// Uji tulis-baca-hapus dengan nilai acak non-sensitif.
  ///
  /// Dipakai halaman Security Status untuk membuktikan secure storage aktif
  /// pada perangkat/emulator yang sedang menjalankan aplikasi.
  Future<bool> selfTest() async {
    const key = 'secure_storage_self_test';
    final probe = 'probe-${DateTime.now().microsecondsSinceEpoch}';
    try {
      await _storage.write(key: key, value: probe);
      final readBack = await _storage.read(key: key);
      await _storage.delete(key: key);
      return readBack == probe;
    } catch (_) {
      return false;
    }
  }
}
