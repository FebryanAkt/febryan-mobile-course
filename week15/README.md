# Praktikum Minggu 15 - Secure Mobile Development

## Langkah pengerjaan dan bukti

### Step 0 - Menyiapkan project

Project dibuat dari aplikasi tugas minggu sebelumnya, lalu versi dinaikkan dan
dependensi keamanan ditambahkan:

```yaml
name: week15_security
version: 1.4.0+23
dependencies:
  flutter_secure_storage: ^11.2.0
```

`flutter pub get` berhasil menyelesaikan seluruh dependensi.

---

### Step 1 - Threat model dan pemetaan OWASP

Membuat `docs/threat-model.md` berisi 5 aset (token, data tugas, log/telemetry,
artefak build, konfigurasi API), ancaman, jalur serangan, kontrol, dan risiko
awal. Pemetaan OWASP Mobile Top 10 (2024) yang paling relevan:

| Kode | Risiko | Temuan pada aplikasi |
|---|---|---|
| M1 | Improper Credential Usage | Token berisiko disimpan di `SharedPreferences`, log error verbose |
| M5 | Insecure Communication | Cleartext/backup belum dibatasi |
| M6 | Inadequate Privacy Controls | Exception dan log dapat memuat data sensitif |
| M7 | Insufficient Binary Protections | Build release belum di-obfuscate |
| M8 | Security Misconfiguration | Manifest Android belum di-hardening |
| M9 | Insecure Data Storage | Belum ada secure storage token |

---

### Step 2 - Secure storage untuk token

Menambahkan abstraksi `TokenStore` dan implementasi `SecureTokenStore`:

```dart
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(resetOnError: true),
            );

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
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
```

Halaman **Security Status** menyediakan self-test tulis-baca-hapus nilai acak
non-sensitif. Tidak ada token atau data pribadi yang ditampilkan.

**Verifikasi:** `test/security/token_store_test.dart` (4 test) dan
`test/widget/security_status_page_test.dart` (1 test) lulus.

---

### Step 3 - Secrets dan konfigurasi

- Konfigurasi non-rahasia tetap memakai `--dart-define` (`APP_ENV`,
  `APP_VERSION`, `API_BASE_URL`, `RELEASE_CHANNEL`, `GIT_COMMIT`).
- `.gitignore` ditambah untuk `.env`, `.env.*`, `key.properties`, `*.jks`,
  `*.keystore`, dan `google-services.json`.
- Tidak ada API key/password yang ditanam di kode. Secret scanning `lib/`
  hanya menemukan nama variabel (`token`, `password`) pada kode redaksi.

```powershell
flutter build apk --release --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=https://api.example.ac.id
```

---

### Step 4 - Hardening konfigurasi Android

`AndroidManifest.xml`:

```xml
<application
    android:allowBackup="false"
    android:fullBackupContent="false"
    android:usesCleartextTraffic="false"
    android:networkSecurityConfig="@xml/network_security_config">
```

`network_security_config.xml` menolak cleartext dan hanya mempercayai CA sistem.

**Bukti pada APK release** (`aapt2 dump xmltree`):

```text
A: android:allowBackup=false
A: android:usesCleartextTraffic=false
A: android:networkSecurityConfig=@0x7f100000
```

Atribut `android:debuggable` tidak ada pada manifest release.

---

### Step 5 - Redaksi log dan pesan error

`SecureLogger` hanya menulis pada `kDebugMode` dan selalu menjalankan
`PiiRedactor`:

```dart
static void debug(String message, {String name = 'app.debug'}) {
  if (!kDebugMode) return;
  developer.log(PiiRedactor.redact(message), name: name);
}
```

Seluruh `debugPrint` pada telemetry dan Firebase sink diganti. Pesan error ke
pengguna juga dibuat generik; detail exception hanya masuk log debug yang sudah
diredaksi.

**Verifikasi:**

- `test/unit/telemetry_test.dart` menguji redaksi email, Bearer token, JWT, URL,
  API key, password, UUID, dan IP.
- `test/widget/error_sanitization_test.dart` memastikan `password=hunter2`,
  token, dan host internal tidak muncul di UI.
- `test/widget/task_page_widget_test.dart` diperbarui: error mentah tidak lagi
  ditampilkan.

---

### Step 6 - Hardening build release

Build release dijalankan dengan obfuscation dan pemisahan simbol:

```powershell
flutter build apk --release --obfuscate `
  --split-debug-info=build/symbols `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=https://api.example.ac.id `
  --dart-define=APP_VERSION=1.4.0+23
```

Hasil aktual:

| Item | Nilai |
|---|---|
| APK | `build/app/outputs/flutter-apk/app-release.apk` |
| Ukuran | `48.971.985` byte (46,7 MB) |
| SHA-256 | `5C60688BFD7CEFF5B406942FB6560722A821918F6441D726F49E5258C5605DF1` |
| Simbol | `build/symbols/app.android-arm*.symbols` |

Catatan: build praktikum memakai debug key karena keystore produksi tidak
disalin ke repository. Artefak ini tidak untuk distribusi nyata. Pada mesin ini
`kotlin.incremental=false` di `android/gradle.properties` diperlukan karena pub
cache berada di drive `C:` sedangkan project di drive `D:`; tanpa itu cache
incremental Kotlin gagal ditutup saat build release.

---

### Step 7 - Quality gate dan test

```powershell
dart format lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
```

Hasil:

```text
Formatted 36 files (0 changed)
No issues found! (ran in 11.2s)
00:27 +57: All tests passed!
Coverage: 550/657 baris (83,7%)
```

Test baru yang relevan:

- `test/security/token_store_test.dart` - simpan/baca/hapus token dan self-test.
- `test/widget/security_status_page_test.dart` - status self-test `LULUS`.
- `test/widget/error_sanitization_test.dart` - error mentah tidak bocor ke UI.

---

### Step 8 - Screenshot bukti

Screenshot dibuat dari build web release yang benar-benar dijalankan, memakai
Chrome headless melalui `tool/capture_screenshots.js`.

| Halaman utama | Security Status | Self-test secure storage |
|---|---|---|
| ![Halaman utama](screenshots/app-home.png) | ![Security Status](screenshots/security-status.png) | ![Self-test LULUS](screenshots/security-status-self-test.png) |

Pada screenshot ketiga, secure storage berstatus **LULUS** setelah menulis,
membaca, dan menghapus nilai uji. Halaman tersebut juga menampilkan konfigurasi
build dan daftar kontrol keamanan yang aktif.

---

## Keterbatasan

1. **Tidak ada perangkat/emulator Android.** `flutter devices` hanya menyediakan
   Windows, Chrome, dan Edge. Self-test secure storage dijalankan pada build web
   release (WebCrypto), sedangkan build Android diverifikasi statis dengan
   `aapt2`. Uji runtime Keystore/Keychain perlu dilakukan saat perangkat
   tersedia.
2. **Belum ada backend nyata.** Certificate pinning belum diterapkan karena CA
   yang dipin tidak tersedia. Risiko ini dicatat dan diterima sementara pada
   `docs/risk-register.md`.
3. **Build release memakai debug signing key** untuk keperluan praktikum. Untuk
   distribusi, gunakan keystore rilis melalui CI secret.
4. **Firebase tidak aktif** tanpa `google-services.json`; telemetry berjalan
   dengan buffer lokal dan tidak mengirim data sensitif.

## Cara menjalankan

```powershell
cd week15
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter run -d chrome
```

Membuat ulang screenshot:

```powershell
flutter build web --release
node tool/capture_screenshots.js
```

## Catatan penggunaan AI

AI dipakai untuk review awal dan penyusunan perbaikan. Setiap temuan diverifikasi
manual terhadap kode, dokumentasi paket, dan hasil test. Satu rekomendasi AI
ditolak: memakai `--dart-define` untuk API key rahasia. Nilai `--dart-define`
ikut terkompilasi ke aplikasi, sehingga hanya dipakai untuk konfigurasi
non-rahasia. Detail ada di `docs/security-review.md`.
