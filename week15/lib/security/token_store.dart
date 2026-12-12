/// Abstraksi penyimpanan token sesi.
///
/// Implementasi nyata memakai secure storage sistem operasi. Implementasi
/// in-memory dipakai pada test sehingga logika sesi dapat diuji tanpa
/// menyentuh perangkat.
abstract interface class TokenStore {
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  });

  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  Future<void> clear();
}

/// Implementasi palsu untuk unit/widget test.
class InMemoryTokenStore implements TokenStore {
  String? _accessToken;
  String? _refreshToken;

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<String?> readAccessToken() async => _accessToken;

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
  }
}
