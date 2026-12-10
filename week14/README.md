# Laporan Praktikum Minggu 14: Deployment dan Monitoring

---

## 1. Langkah pengerjaan dan bukti

### Step 0 — Persiapan proyek dan versi beta

1. Memeriksa toolchain: **Flutter 3.47.6 (stable)**, **Dart 3.13.5**, Android SDK 36.1,
   dan Java 21.
2. Menetapkan versi kandidat pada `pubspec.yaml`:

   ```yaml
   version: 1.3.0+22
   ```

3. Menambahkan konfigurasi non-rahasia `BuildConfig` (`APP_ENV`, `APP_VERSION`,
   `RELEASE_CHANNEL`, `GIT_COMMIT`, `API_BASE_URL`) yang diinjeksikan lewat
   `--dart-define`.
4. Memastikan material signing (`android/key.properties`, `android/*.jks`) dan
   `google-services.json` tidak masuk repository (lihat `android/.gitignore`).

![Step 0 — Persiapan proyek dan versi kandidat](screenshots/step1-project-setup.png)

---

### Step 1 — Quality gate pada commit kandidat

Perintah yang dijalankan dan hasil aktualnya:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
```

| Gate | Hasil |
|---|---|
| `flutter pub get` | Dependensi terselesaikan |
| `dart format` | `31` file, `0` berubah |
| `flutter analyze --fatal-infos` | **No issues found** |
| `flutter test --coverage` | **51/51 test lulus** |
| Coverage | **453/554 baris (81,8%)** |

![Step 1 — Format, analyze, dan test](screenshots/step2-quality-gates.png)

Detail cakupan:

| Berkas | Cakupan |
|---|---:|
| `lib/pages/telemetry_debug_page.dart` | 100,0% (58/58) |
| `lib/telemetry/analytics_event.dart` | 100,0% (8/8) |
| `lib/validators/task_validator.dart` | 100,0% (13/13) |
| `lib/telemetry/telemetry_entry.dart` | 100,0% (18/18) |
| `lib/widgets/beta_feedback_dialog.dart` | 96,3% (26/27) |
| `lib/widgets/task_tile.dart` | 95,7% (44/46) |
| `lib/widgets/task_input_form.dart` | 95,2% (40/42) |
| `lib/services/task_service.dart` | 92,9% (26/28) |
| `lib/telemetry/memory_telemetry_sink.dart` | 92,3% (12/13) |
| `lib/telemetry/pii_redactor.dart` | 93,8% (30/32) |
| `lib/pages/task_page.dart` | 85,4% (129/151) |
| `lib/telemetry/telemetry_service.dart` | 69,6% (16/23) |
| **Total** | **81,8% (453/554)** |

---

### Step 2 — Build AAB bertanda tangan dan bukti rilis

Build dijalankan melalui skrip kandidat rilis agar gate, versi, commit, dan hash
terekam otomatis:

```powershell
dart run tool/release_candidate.dart --channel internal
```

Hasil:

- **AAB**: `build/app/outputs/bundle/release/app-release.aab`
- **Ukuran**: {{AAB_BYTES}} bytes ({{AAB_MB}} MB)
- **SHA-256**: `{{AAB_SHA256}}`
- **Signing**: `jarsigner -verify` → `jar verified`
- **Bukti**: `docs/release-evidence/{{EVIDENCE_FILE}}`

Skrip **tidak mengunggah** apa pun secara otomatis. Unggahan ke Play Console/Firebase
tetap manual agar tidak ada bukti distribusi palsu.

![Step 2 — Build kandidat rilis dan verifikasi AAB](screenshots/step3-release-candidate.png)

---

### Step 3 — Distribusi dan pengujian beta

**Status: tidak dieksekusi pada layanan distribusi.** Lingkungan praktikum tidak
memiliki akses Google Play Console, project Firebase, maupun perangkat Android
(`flutter devices` hanya Windows/Chrome/Edge; `adb devices` kosong).

Demonstrasi alternatif yang benar-benar dilakukan:

1. AAB release dibangun dan diverifikasi tanda tangannya.
2. Aplikasi dijalankan pada lingkungan web/desktop dan dirender menjadi screenshot
   dari kode kandidat yang sama.
3. Alur utama diuji otomatis oleh 51 unit/widget test.
4. Integration test end-to-end telah disiapkan di `integration_test/app_test.dart`
   untuk dijalankan saat perangkat tersedia.

![Step 3 — Keterbatasan lingkungan distribusi](screenshots/step8-limitations.png)

Tampilan aplikasi beta:

| Halaman utama | Dialog umpan balik |
|---|---|
| ![Home](screenshots/app-home.png) | ![Umpan balik](screenshots/app-beta-feedback.png) |

Umpan balik beta hanya mengirim **rating** dan **nama layar**; isi komentar atau data
pribadi tidak pernah dikirim.

---

### Step 4 — Firebase Crashlytics dan Analytics

Paket yang digunakan:

```yaml
firebase_core: ^5.2.0
firebase_crashlytics: ^6.1.0
firebase_analytics: ^13.1.0
```

Penanganan error dipasang setelah inisialisasi aplikasi:

```dart
FlutterError.onError = (details) {
  if (kDebugMode) FlutterError.presentError(details);
  unawaited(telemetry.recordFlutterFatalError(details));
};

PlatformDispatcher.instance.onError = (error, stack) {
  unawaited(
    telemetry.recordError(error, stack, fatal: true, reason: 'PlatformDispatcher'),
  );
  return true;
};
```

Katalog event membatasi parameter yang boleh dikirim. Contoh event non-sensitif:

```dart
await telemetry.logEvent(
  AnalyticsEvent.betaFeedbackSent,
  parameters: {'screen_name': 'home', 'rating': 5},
);
```

Jika `google-services.json` belum tersedia, `FirebaseTelemetrySink.initialize()`
menangkap kegagalan dan aplikasi tetap berjalan dengan **buffer lokal**. Status ini
ditampilkan jujur pada halaman Telemetry Debug.

![Step 4 — Verifikasi telemetry lokal dan redaksi PII](screenshots/app-telemetry-debug.png)

Bukti otomatis:

- `test/unit/telemetry_test.dart` — sanitasi parameter dan redaksi PII.
- `test/unit/telemetry_service_test.dart` — isolasi kegagalan sink dan buffer lokal.
- `test/widget/telemetry_debug_page_test.dart` — event uji, error non-fatal, redaksi.
- `test/widget/beta_feedback_test.dart` — event hanya berisi `screen_name` + `rating`.

**Catatan:** dashboard Firebase tidak dapat ditampilkan karena belum ada project
Firebase pada lingkungan ini. Jangan menganggap screenshot lokal sebagai dashboard.

---

### Step 5 — Laporan rilis, triage, dan keputusan

Laporan lengkap ada di [`docs/release-report.md`](docs/release-report.md) dan bukti
mesin di [`docs/release-evidence/`](docs/release-evidence/).

Ringkasan keputusan:

- **Temuan:** 4 berkas belum terformat; judul AppBar terpotong; kartu terakhir
  tertutup FAB. Semua sudah diperbaiki dan diverifikasi ulang.
- **Dampak:** tidak ada bug kritis pada alur utama; kendala utama adalah belum adanya
  distribusi ke perangkat dan verifikasi dashboard.
- **Keputusan:** **HOLD** perluasan distribusi sampai ada bukti instalasi, event
  Analytics, dan crash report dari perangkat tester.
- **Langkah berikutnya:** konfigurasi Firebase, unggah AAB ke Internal testing,
  jalankan integration test di perangkat, lalu pantau crash-free users/sessions.

---

## 2. Pengujian

| Jenis | Berkas | Jumlah |
|---|---|---:|
| Unit test | `build_config`, `task_service`, `task_validator`, `telemetry`, `telemetry_service` | 41 |
| Widget test | `task_page`, `telemetry_debug_page`, `beta_feedback` | 10 |
| **Total** | | **51** |

Seluruh test lulus pada kandidat `1.3.0+22`. Integration test tersedia tetapi belum
dijalankan karena tidak ada perangkat Android.

---

## 3. Refleksi

### 1. Bukti apa yang diperlukan sebelum memperluas distribusi beta?

Sebelum menambah tester, saya memerlukan: (a) AAB bertanda tangan yang dapat
ditelusuri ke commit dan versi, (b) seluruh quality gate lulus, (c) bukti instalasi
dan alur utama berjalan pada perangkat tester, (d) event Analytics non-sensitif
terlihat di dashboard/DebugView, (e) crash/non-fatal report terverifikasi dengan
versi yang benar, dan (f) tidak ada PII/kredensial pada log. Tanpa bukti (c)–(e),
distribusi belum boleh diperluas.

### 2. Bagaimana memutuskan menahan atau melanjutkan rilis?

Saya membandingkan dampak temuan terhadap alur utama. Tidak ada kegagalan kritis pada
kode, tetapi bukti beta eksternal belum ada. Karena itu keputusannya **HOLD**, bukan
karena aplikasi crash, melainkan karena kriteria bukti distribusi belum terpenuhi.
Jika crash rate tinggi atau alur utama gagal pada tester, distribusi dihentikan dan
perbaikan dirilis dengan build number baru.

### 3. Data apa yang tidak perlu dikirim ke monitoring?

Isi judul/deskripsi tugas, email, nomor telepon, token/JWT, password/secret, URL
privat, IP address, UUID perangkat, dan payload formulir bebas tidak boleh dikirim.
Yang dikirim hanya nama event yang terdaftar serta parameter non-sensitif seperti
`screen_name`, `rating`, `priority`, dan `app_env`.

