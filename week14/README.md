# Laporan Praktikum Minggu 14: Deployment dan Monitoring

**Mata Kuliah:** Pemrograman Mobile  
**Program Studi:** D4 Teknik Informatika — Jurusan Teknologi Informasi, Politeknik Negeri Malang  
**Topik:** Kandidat rilis beta, Android App Bundle (AAB), distribusi internal, Firebase Crashlytics & Analytics, dan triage sinyal rilis  
**Referensi Codelab:** [Minggu 14: Deployment dan Monitoring](https://jti-polinema.github.io/flutter-codelab/14-minggu-14-deployment-monitoring/index.html)  
**Tanggal:** 10 Desember 2026

---

## 1. Ringkasan

Pada praktikum Minggu 14, proyek Task Manager disiapkan sebagai **kandidat rilis beta**
yang dapat ditelusuri dari commit sampai artefak:

- Versi kandidat ditetapkan **`1.3.0+22`**; build number `22` dipakai untuk unggahan
  kandidat beta ini dan wajib dinaikkan lagi pada unggahan berikutnya.
- Dibuat **AAB release bertanda tangan** dengan release keystore lokal yang tidak
  di-commit.
- Seluruh quality gate dijalankan pada commit kandidat: format, analisis statis,
  **51 unit/widget test**, build AAB, `bundletool`, dan `jarsigner`.
- Ditambahkan **Firebase Crashlytics + Analytics** beserta katalog event non-sensitif,
  sanitasi parameter, dan penyamaran PII.
- Dibuat **halaman Telemetry Debug** untuk memverifikasi event/error dan redaksi pada
  build beta.
- Bukti lengkap dirangkum pada [`docs/release-report.md`](docs/release-report.md) dan
  [`docs/release-evidence/`](docs/release-evidence/).

**Status:** kandidat **lulus quality gate**, tetapi distribusi ke tester **ditahan**
karena lingkungan tidak memiliki akses Play Console/Firebase maupun perangkat Android.
Bagian [Keterbatasan](#8-keterbatasan-yang-dicatat-jujur) menjelaskan demonstrasi
alternatifnya. Tidak ada dashboard atau distribusi yang dibuat-buat.

| Item | Nilai |
|---|---|
| Commit kandidat | `42ded7f` |
| Versi / build | `1.3.0+22` |
| AAB | 51.476.434 bytes (49,09 MB) |
| SHA-256 AAB | `95930d4f6edf22fe3955eb14f4d3cee67b5d5a8389f7ca85d0b385ae055b8085` |
| Bukti mesin | [`rc-1.3.0+22-42ded7f.json`](docs/release-evidence/rc-1.3.0+22-42ded7f.json) |
| Log gate | [`rc-run.txt`](docs/release-evidence/rc-run.txt) |

Commit `42ded7f` adalah commit saat AAB dibangun. Commit setelahnya hanya menambah
dokumentasi, screenshot, dan bukti; kode aplikasi (`lib/`, `pubspec.yaml`, `android/app`)
tidak berubah, sehingga artefak tetap sesuai kandidat tersebut.

---

## 2. Alur kandidat rilis

```text
commit kandidat
      │
      ▼
flutter pub get → dart format → flutter analyze → flutter test
      │
      ▼
flutter build appbundle --release (signed)
      │
      ├── AAB + SHA-256 + commit  → docs/release-evidence/*.json
      │
      ▼
Internal testing / Firebase App Distribution
      │
      ▼
Crashlytics + Analytics → triage → lanjut / tahan rilis
```

Artefak yang dihasilkan:

| Artefak | Lokasi |
|---|---|
| AAB release | `build/app/outputs/bundle/release/app-release.aab` |
| Bukti gate + hash | `docs/release-evidence/rc-1.3.0+22-42ded7f.json` |
| Log eksekusi | `docs/release-evidence/rc-run.txt` |
| Laporan rilis | `docs/release-report.md` |
| Screenshot | `screenshots/` |
| Workflow CI rilis | `.github/workflows/flutter-week14-release.yml` |

---

## 3. Langkah pengerjaan dan bukti

> **Transparansi bukti visual:** screenshot UI di bawah adalah render widget test
> dari kode kandidat (`tool/screenshots/app_screenshots_test.dart`), bukan foto
> perangkat. Screenshot bertema terminal adalah **rekonstruksi tampilan** dari output
> perintah yang benar-benar dijalankan (log mentah tersedia di
> `docs/release-evidence/rc-run.txt` dan JSON bukti), bukan tangkapan layar mentah.
> Tidak ada dashboard layanan yang difabrikasi.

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
   `google-services.json` tidak masuk repository (lihat `android/.gitignore` dan
   `.gitignore` root proyek).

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
- **Ukuran**: 51.476.434 bytes (49,09 MB)
- **SHA-256**: `95930d4f6edf22fe3955eb14f4d3cee67b5d5a8389f7ca85d0b385ae055b8085`
- **Manifest**: `bundletool dump manifest` → `versionCode=22`, `versionName=1.3.0`,
  package `com.polinema.week14.week14_monitoring`
- **Signing**: `jarsigner -verify` → `jar verified` (exit 0)
- **Gate**: 5/5 lulus, working tree bersih
- **Bukti**: `docs/release-evidence/rc-1.3.0+22-42ded7f.json`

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

- **Temuan:** 4 berkas belum terformat; path keystore salah sehingga build release
  gagal; judul AppBar terpotong; kartu terakhir tertutup FAB. Semua sudah diperbaiki
  dan diverifikasi ulang.
- **Dampak:** tidak ada bug kritis pada alur utama; kendala utama adalah belum adanya
  distribusi ke perangkat dan verifikasi dashboard.
- **Keputusan:** **HOLD** perluasan distribusi sampai ada bukti instalasi, event
  Analytics, dan crash report dari perangkat tester.
- **Langkah berikutnya:** konfigurasi Firebase, unggah AAB ke Internal testing,
  jalankan integration test di perangkat, lalu pantau crash-free users/sessions.

![Step 5 — Ringkasan bukti rilis](screenshots/step7-release-evidence.png)

---

## 4. Pengujian

| Jenis | Berkas | Jumlah |
|---|---|---:|
| Unit test | `build_config`, `task_service`, `task_validator`, `telemetry`, `telemetry_service` | 41 |
| Widget test | `task_page`, `telemetry_debug_page`, `beta_feedback` | 10 |
| **Total** | | **51** |

Seluruh test lulus pada kandidat `1.3.0+22`. Integration test tersedia tetapi belum
dijalankan karena tidak ada perangkat Android.

---

## 5. Refleksi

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

---

## 6. Penggunaan AI

| Item | Keterangan |
|---|---|
| Alat | Asisten coding AI (OpenCode) |
| Penggunaan | Meninjau desain telemetry, sanitasi PII, gate rilis, dan menyusun laporan |
| Konteks | Kode sumber, output `analyze`/`test`, struktur workflow, pesan error build |
| Data sensitif | Tidak ada; password keystore tidak dibaca, log PII memakai data fiktif |
| Verifikasi | Setiap saran diuji ulang dengan format, analyze, 51 test, build AAB, `jarsigner` |
| Batasan | AI tidak diminta mengarang dashboard/distribusi; klaim tanpa bukti ditolak |

---

## 7. Cara menjalankan ulang

```powershell
cd week14

# Quality gate
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage

# Kandidat rilis (AAB + evidence)
dart run tool/release_candidate.dart --channel internal

# Screenshot UI (golden)
flutter test tool/screenshots/app_screenshots_test.dart --update-goldens

# Verifikasi AAB
jarsigner -verify build/app/outputs/bundle/release/app-release.aab

# Opsional: validasi bundle + metadata
java -jar bundletool.jar validate --bundle=build/app/outputs/bundle/release/app-release.aab
java -jar bundletool.jar dump manifest --bundle=build/app/outputs/bundle/release/app-release.aab `
  --xpath="/manifest/@android:versionCode | /manifest/@android:versionName | /manifest/@package"
```

Untuk mengaktifkan Firebase:

```powershell
flutterfire configure
flutter build appbundle --release
```

---

## 8. Keterbatasan yang dicatat jujur

1. **Tidak ada akses Play Console/Firebase App Distribution** — distribusi internal
   belum dilakukan; hanya build AAB dan verifikasi lokal.
2. **Tidak ada perangkat Android/emulator** — integration test belum dijalankan dan
   tidak diklaim lulus.
3. **Firebase runtime nonaktif** — `google-services.json` belum tersedia, sehingga
   Crashlytics/Analytics belum mengirim data. Kode, katalog event, dan redaksi PII
   sudah diverifikasi melalui test dan halaman debug lokal.
4. **Screenshot UI** berasal dari render widget test pada kode kandidat, bukan dari
   dashboard layanan. Tidak ada bukti dashboard yang difabrikasi.
