# Security Review - Week 15

Review dilakukan pada source code, konfigurasi Android, dan build release yang
benar-benar dibangun dari repository ini. Setiap temuan menyertakan bukti dan
cara verifikasi.

## Ringkasan temuan

| ID | Temuan | Severity | Status |
|---|---|---|---|
| SEC-001 | Belum ada penyimpanan token aman (rawan `SharedPreferences`) | Tinggi | Diperbaiki |
| SEC-002 | Manifest Android mengizinkan backup dan belum membatasi cleartext | Tinggi | Diperbaiki |
| SEC-003 | `debugPrint` dapat membocorkan detail error pada build release | Sedang | Diperbaiki |
| SEC-004 | Exception mentah ditampilkan ke pengguna | Sedang | Diperbaiki |
| SEC-005 | Build release belum memakai obfuscation dan pemisahan simbol | Sedang | Diperbaiki |
| SEC-006 | Certificate pinning belum diterapkan | Sedang | Diterima (lihat risk register) |

---

## SEC-001 - Penyimpanan token belum aman

**Kategori OWASP:** M1 Improper Credential Usage, M9 Insecure Data Storage.

**Bukti sebelum:** aplikasi belum memiliki abstraksi penyimpanan token dan
`flutter_secure_storage` belum ada pada `pubspec.yaml`. Jika token ditambahkan
secara langsung, cara termudah adalah `SharedPreferences` yang menyimpan nilai
sebagai teks biasa.

**Dampak:** token sesi dapat dibaca pada perangkat di-root atau dari backup tanpa
proteksi, lalu dipakai untuk mengambil alih sesi.

**Perbaikan:**
- Menambahkan `lib/security/token_store.dart` (kontrak `TokenStore` dan
  `InMemoryTokenStore` untuk test).
- Menambahkan `lib/security/secure_token_store.dart` yang memakai
  `flutter_secure_storage` (Android Keystore / iOS Keychain).
- `clear()` menghapus access token dan refresh token sekaligus.

**Verifikasi:**
- `test/security/token_store_test.dart` memverifikasi tulis, baca, hapus, dan
  self-test secure storage.
- `test/widget/security_status_page_test.dart` memverifikasi status self-test
  berubah menjadi `LULUS`.
- Screenshot `screenshots/security-status-self-test.png` menunjukkan self-test
  secure storage berhasil pada build web release (WebCrypto).

**Catatan keterbatasan:** pengujian runtime pada Keystore/Keychain Android tidak
dapat dilakukan karena tidak tersedia perangkat/emulator Android. Build Android
diverifikasi secara statis melalui `aapt2`; self-test runtime dilakukan pada
target web.

---

## SEC-002 - Backup dan cleartext belum dibatasi

**Kategori OWASP:** M5 Insecure Communication, M8 Security Misconfiguration.

**Bukti sebelum:** `android/app/src/main/AndroidManifest.xml` hanya memiliki
`android:label`, `android:name`, dan `android:icon` pada elemen `<application>`.
Tidak ada `allowBackup`, `usesCleartextTraffic`, atau network security config.

**Dampak:** data aplikasi dapat ikut backup, dan trafik HTTP/CA tidak tepercaya
berpotensi diterima.

**Perbaikan:**
```xml
<application
    android:allowBackup="false"
    android:fullBackupContent="false"
    android:usesCleartextTraffic="false"
    android:networkSecurityConfig="@xml/network_security_config">
```
```xml
<network-security-config>
    <base-config cleartextTrafficPermitted="false">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
</network-security-config>
```

**Verifikasi:** APK release diperiksa dengan `aapt2`:
```text
A: android:allowBackup=false
A: android:usesCleartextTraffic=false
A: android:networkSecurityConfig=@0x7f100000
```
Atribut `android:debuggable` tidak muncul pada manifest release (default false).

---

## SEC-003 - Log debug dapat membocorkan detail error

**Kategori OWASP:** M1 Improper Credential Usage, M6 Inadequate Privacy Controls.

**Bukti sebelum:** `lib/telemetry/firebase_telemetry_sink.dart` memakai
`debugPrint` untuk error inisialisasi Firebase, Analytics, dan Crashlytics.
`debugPrint` tidak otomatis hilang pada build release.

**Dampak:** pesan error dapat memuat URL privat, token, atau detail internal pada
console/log perangkat.

**Perbaikan:** menambahkan `lib/security/secure_logger.dart`. Logger:
- hanya menulis saat `kDebugMode`,
- selalu menjalankan `PiiRedactor.redact` sebelum menulis.

Seluruh `debugPrint` pada `FirebaseTelemetrySink` diganti `SecureLogger.debug`.

**Verifikasi:** `test/unit/telemetry_test.dart` menguji redaksi email, Bearer
token, JWT, URL privat, API key, password, UUID, dan IP. Tidak ada lagi
`debugPrint` pada `lib/`:
```powershell
Select-String -Path lib/**/*.dart -Pattern 'debugPrint'
# tidak ada hasil
```

---

## SEC-004 - Exception mentah ditampilkan ke pengguna

**Kategori OWASP:** M4 Insufficient Input/Output Validation, M8 Security
Misconfiguration.

**Bukti sebelum:** `task_page.dart` menampilkan `'Gagal memuat tugas: $e'`,
`'Error: $e'`, dan `'Gagal menghapus tugas: $e'` pada UI.

**Dampak:** detail internal (nama host, path, pesan database) terlihat pengguna
dan dapat membantu penyerang memetakan sistem.

**Perbaikan:** UI hanya menampilkan pesan generik, sedangkan detail diredaksi dan
dicatat lewat `SecureLogger` (debug saja). Contoh:
```dart
} catch (e, stackTrace) {
  SecureLogger.error(e, stackTrace, name: 'task_page.load');
  if (mounted) {
    setState(() {
      _errorMessage = 'Gagal memuat tugas. Periksa koneksi lalu coba lagi.';
      _isLoading = false;
    });
  }
}
```

**Verifikasi:** `test/widget/error_sanitization_test.dart` memastikan pesan
`password=hunter2`, token, dan host internal tidak muncul pada UI; hanya pesan
generik yang tampil.

---

## SEC-005 - Build release belum di-obfuscate

**Kategori OWASP:** M7 Insufficient Binary Protections.

**Bukti sebelum:** belum ada perintah/artefak build yang memakai `--obfuscate`
dan `--split-debug-info`.

**Dampak:** simbol dan nama kelas mudah dibaca sehingga logika aplikasi lebih
mudah dianalisis dan dimodifikasi.

**Perbaikan dan verifikasi:** build release dijalankan dengan:
```powershell
flutter build apk --release --obfuscate `
  --split-debug-info=build/symbols `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=https://api.example.ac.id `
  --dart-define=APP_VERSION=1.4.0+23
```

Hasil aktual:
- APK: `build/app/outputs/flutter-apk/app-release.apk`
- Ukuran: `48.971.985` byte (46,7 MB)
- SHA-256: `5C60688BFD7CEFF5B406942FB6560722A821918F6441D726F49E5258C5605DF1`
- Simbol: `build/symbols/app.android-arm.symbols`,
  `app.android-arm64.symbols`, `app.android-x64.symbols`

**Catatan:** build ini ditandatangani dengan debug key karena keystore produksi
sengaja tidak disalin ke repository. Untuk distribusi nyata, gunakan keystore
rilis dan simpan di CI secret.

---

## SEC-006 - Certificate pinning belum diterapkan

**Kategori OWASP:** M5 Insecure Communication.

**Bukti:** aplikasi belum memiliki backend/endpoint nyata maupun sertifikat CA
yang stabil untuk dipin. Mem-pin sertifikat contoh akan membuat aplikasi gagal
terhubung dan tidak dapat diverifikasi secara jujur.

**Keputusan:** diterima sebagai risiko sisa untuk praktikum. Kontrol yang sudah
ada adalah TLS wajib, cleartext ditolak, dan hanya CA sistem yang dipercaya.
Rencana perbaikan saat backend tersedia: simpan CA pemilik sebagai aset, aktifkan
`SecurityContext` + `badCertificateCallback => false`, sediakan backup pin dan
prosedur rotasi.

---

## Hasil quality gate

| Pemeriksaan | Hasil |
|---|---|
| `dart format` | 36 file, format konsisten |
| `flutter analyze --fatal-infos` | `No issues found!` |
| `flutter test --coverage` | **57/57 test lulus** |
| Coverage | **550/657 baris (83,7%)** |
| `flutter build apk --release` + obfuscate | Berhasil, 46,7 MB |
| `flutter pub outdated` | Tidak ada dependensi langsung yang usang selain `cupertino_icons` (tidak dipakai untuk keamanan) |
| Secret scan `lib/` | Hanya nama variabel token/password; tidak ada nilai rahasia |

## Catatan review AI

Prompt yang dipakai untuk review awal meminta pemetaan potongan kode ke OWASP
Mobile Top 10 dan menandai ketidakpastian. Temuan AI yang diterima: `debugPrint`
pada build release dan exception mentah di UI. Temuan AI yang ditolak: klaim
bahwa `--dart-define` dapat dipakai sebagai tempat API key rahasia. Setelah
verifikasi dokumentasi Flutter, nilai `--dart-define` ikut terkompilasi ke
aplikasi sehingga tetap bukan tempat menyimpan secret; rekomendasi tersebut
ditolak dan diganti dengan backend perantara/token berumur pendek.
