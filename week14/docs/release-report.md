# Release Report — Beta Internal Minggu 14

**Aplikasi:** `week14_monitoring` (Task Manager Beta)  
**Kanal:** Internal testing (rencana)  
**Versi / build:** `1.3.0+22` (`versionName` 1.3.0, `versionCode` 22)  
**Commit kandidat:** `42ded7f`  
**Tanggal pemeriksaan:** 10 Desember 2026  
**Status keputusan:** **HOLD — kandidat layak secara teknis, tetapi perluasan distribusi ditahan** sampai akses distribusi, Firebase, dan perangkat uji tersedia.

> Dokumen ini hanya memuat bukti yang benar-benar dijalankan pada lingkungan praktikum.
> Dashboard Firebase/Play Console **tidak** ditampilkan karena tidak ada akses akun pada
> lingkungan ini. Bagian [Keterbatasan dan demonstrasi alternatif](#6-keterbatasan-dan-demonstrasi-alternatif)
> menjelaskan penggantinya secara eksplisit.

---

## 1. Ringkasan kandidat rilis

| Item | Nilai |
|---|---|
| Nama paket Android | `com.polinema.week14.week14_monitoring` |
| Versi aplikasi | `1.3.0` |
| Build number | `22` |
| Kanal | `internal` |
| Commit kandidat | `42ded7f` (`42ded7f063e6c57482aacffe31fbf1711c712397`) |
| Artefak | `build/app/outputs/bundle/release/app-release.aab` |
| Ukuran AAB | `51.476.434` bytes (49,09 MB) |
| SHA-256 AAB | `95930d4f6edf22fe3955eb14f4d3cee67b5d5a8389f7ca85d0b385ae055b8085` |
| Signing | Release keystore lokal `android/beta-release.jks` (alias `beta`, RSA 2048, berlaku s.d. 2054), tidak di-commit |
| Fingerprint sertifikat (SHA-256) | `72:0E:17:BB:1C:B5:59:F5:97:B8:B2:7D:4E:85:9C:A6:BD:D1:97:DC:AF:C2:10:05:A0:23:5B:A3:7D:AA:5C:3D` |
| Bukti mesin | [`docs/release-evidence/rc-1.3.0+22-42ded7f.json`](release-evidence/rc-1.3.0+22-42ded7f.json) |
| Log eksekusi | [`docs/release-evidence/rc-run.txt`](release-evidence/rc-run.txt) |

Commit `42ded7f` adalah commit saat gate dan AAB dijalankan. Commit dokumentasi
setelahnya tidak mengubah `lib/`, `pubspec.yaml`, maupun `android/app`, sehingga AAB
dan hash di atas tetap mewakili kandidat tersebut.

Konfigurasi non-rahasia diinjeksikan melalui `--dart-define`: `APP_ENV=beta`,
`APP_VERSION=1.3.0+22`, `RELEASE_CHANNEL=internal`, dan `GIT_COMMIT=<commit>`.
Nilai ini dapat diekstrak dari biner sehingga tidak dipakai untuk menyimpan rahasia.

---

## 2. Quality gate

Seluruh gate dijalankan pada kandidat yang sama sebelum AAB dibangun:

| Gate | Perintah | Hasil |
|---|---|---|
| Dependensi | `flutter pub get` | Lulus, dependensi terselesaikan |
| Format | `dart format --output=none --set-exit-if-changed .` | Lulus, `31` file, `0` berubah |
| Analisis statis | `flutter analyze --fatal-infos` | **No issues found** |
| Unit & widget test | `flutter test --coverage` | **51/51 test lulus** |
| Build release | `flutter build appbundle --release` | AAB bertanda tangan berhasil dibuat |
| Validasi bundle | `bundletool validate --bundle=...` | Bundle tervalidasi (exit 0) |
| Metadata bundle | `bundletool dump manifest` | `versionCode=22`, `versionName=1.3.0`, package benar |
| Signing | `jarsigner -verify` | `jar verified` (exit 0) |

> `jarsigner` memberi peringatan self-signed certificate dan metadata internal AAB.
> Hal ini normal untuk upload key yang belum terdaftar di Play App Signing; yang
> penting adalah exit code `0` dan pesan `jar verified`. Certificate chain baru
> menjadi valid setelah upload key didaftarkan di Play Console.

Ringkasan coverage dari `coverage/lcov.info`: **453/554 baris (81,8%)**.

| Berkas | Cakupan |
|---|---:|
| `lib/telemetry/analytics_event.dart` | 100,0% (8/8) |
| `lib/telemetry/pii_redactor.dart` | 93,8% (30/32) |
| `lib/pages/telemetry_debug_page.dart` | 100,0% (58/58) |
| `lib/widgets/beta_feedback_dialog.dart` | 96,3% (26/27) |
| `lib/widgets/task_input_form.dart` | 95,2% (40/42) |
| `lib/widgets/task_tile.dart` | 95,7% (44/46) |
| `lib/pages/task_page.dart` | 85,4% (129/151) |
| `lib/services/task_service.dart` | 92,9% (26/28) |
| `lib/validators/task_validator.dart` | 100,0% (13/13) |
| `lib/telemetry/telemetry_entry.dart` | 100,0% (18/18) |
| `lib/telemetry/memory_telemetry_sink.dart` | 92,3% (12/13) |
| `lib/telemetry/telemetry_service.dart` | 69,6% (16/23) |
| `lib/repositories/fake_task_repository.dart` | 96,0% (24/25) |
| `lib/config/build_config.dart` | 100,0% (1/1) |
| `lib/models/task_item.dart` | 21,6% (8/37) |
| `lib/repositories/in_memory_task_repository.dart` | 0,0% (0/16) |
| `lib/telemetry/firebase_telemetry_sink.dart` | 0,0% (0/16) |

`firebase_telemetry_sink.dart` dan `in_memory_task_repository.dart` belum tercakup
karena membutuhkan Firebase asli/perangkat; keduanya diverifikasi secara manual
lewat jalur fallback lokal.

---

## 3. Distribusi dan pengujian beta

### 3.1 Yang benar-benar dilakukan

- AAB release bertanda tangan berhasil dibangun dan diverifikasi dengan `jarsigner`.
- Aplikasi dijalankan pada lingkungan Flutter Web/Chrome dan dirender menjadi
  tangkapan layar UI melalui widget test (`tool/screenshots/app_screenshots_test.dart`).
- Alur utama diverifikasi otomatis oleh 51 unit/widget test: tambah tugas, validasi,
  toggle selesai, hapus, pencarian, error state, dialog umpan balik, dan redaksi PII.
- Integration test end-to-end tersedia di `integration_test/app_test.dart`, tetapi
  **belum dieksekusi** karena tidak ada perangkat/emulator Android pada mesin ini.

> Bukti visual pada laporan ini terdiri dari dua jenis: (a) screenshot UI hasil render
> widget test dari kode kandidat, dan (b) kartu bertema terminal yang merupakan
> **rekonstruksi tampilan** dari output perintah aktual. Output mentah tersimpan pada
> `docs/release-evidence/rc-run.txt` dan JSON bukti. Keduanya bukan tangkapan layar
> perangkat atau dashboard layanan.

### 3.2 Yang tidak dapat dilakukan

| Aktivitas | Status | Alasan |
|---|---|---|
| Upload AAB ke Play Console → Internal testing | Tidak dilakukan | Tidak ada akses akun Google Play Console |
| Distribusi via Firebase App Distribution | Tidak dilakukan | Tidak ada project Firebase/akun pada lingkungan ini |
| Instalasi pada perangkat Android fisik | Tidak dilakukan | `adb devices` kosong; tidak ada perangkat terhubung |
| Crashlytics/Analytics dashboard | Tidak diverifikasi | `google-services.json` belum tersedia; sink Firebase nonaktif saat runtime |
| Integration test pada perangkat | Tidak dijalankan | Perangkat/emulator tidak tersedia; integrasi web belum didukung Flutter |

Tidak ada tangkapan layar dashboard, tautan opt-in, atau status rilis Play Console
yang dibuat-buat. Semua screenshot UI berasal dari render aplikasi yang sama dengan
kandidat rilis.

---

## 4. Telemetry: Crashlytics dan Analytics

### 4.1 Konfigurasi kode

- `main.dart` memasang `FlutterError.onError` dan
  `PlatformDispatcher.instance.onError` untuk meneruskan error fatal ke
  `TelemetryService` → `FirebaseCrashlytics`.
- `FirebaseTelemetrySink.initialize()` memanggil `Firebase.initializeApp()`,
  mengaktifkan koleksi Crashlytics, lalu mendaftarkan sink Firebase. Jika konfigurasi
  Firebase tidak tersedia, kegagalan ditangkap dan aplikasi tetap berjalan dengan
  buffer lokal.
- Event Analytics yang diizinkan dibatasi oleh katalog `AnalyticsEvent`. Hanya
  parameter yang terdaftar dan bertipe `String`/`int`/`double` yang diteruskan.
- Event non-sensitif yang dipakai untuk verifikasi beta:
  `beta_feedback_sent` dengan parameter `screen_name` dan `rating`.
- `PiiRedactor` menyamarkan email, token Bearer, JWT, password/secret, URL privat,
  IP, nomor telepon, UUID, dan hash panjang sebelum log masuk buffer/dikirim.

### 4.2 Bukti verifikasi lokal

1. Unit test `AnalyticsEvent.sanitize` membuktikan `user_email` dan `task_title`
   dibuang, hanya `screen_name` dan `rating` yang lolos.
2. Widget test `beta_feedback_test.dart` menekan dialog umpan balik dan memastikan
   event yang tercatat hanya `{'screen_name': 'home', 'rating': 5}`.
3. Widget test `telemetry_debug_page_test.dart` memicu event uji, error non-fatal,
   dan demo redaksi; hasilnya tidak memuat email/token/URL asli.
4. Halaman **Telemetry Debug** pada aplikasi menampilkan status
   “Firebase tidak aktif — hanya buffer lokal” beserta entri yang sudah disamarkan.

Status Firebase pada build ini: **kode siap, runtime nonaktif** karena
`android/app/google-services.json` tidak tersedia. Untuk mengaktifkan:

```powershell
flutterfire configure --project=<project-firebase-anda>
flutter build appbundle --release
```

Lalu verifikasi satu event `beta_feedback_sent` dan satu error non-fatal di
dashboard Crashlytics/Analytics (DebugView) sebelum memperluas distribusi.

---

## 5. Temuan, dampak, dan keputusan

| Temuan | Dampak | Tindakan |
|---|---|---|
| 4 berkas belum sesuai format Dart | Gate `dart format` gagal | Diformat ulang, gate lulus |
| `storeFile` keystore diresolusikan relatif ke `android/app/` sehingga build release gagal (`validateSigningRelease`) | AAB tidak dapat dibangun sama sekali | Diganti ke `rootProject.file(...)` agar relatif ke `android/`; build ulang lulus |
| Judul AppBar terpotong pada layar 390 px | Pola UI kurang rapi di beta | Judul disederhanakan menjadi “Task Beta” |
| Kartu terakhir tertutup FAB “Umpan Balik” | Item terakhir sulit diakses | Ditambahkan padding bawah 96 px pada daftar |
| Firebase belum dikonfigurasi | Crashlytics/Analytics belum menerima data | Dicatat sebagai blocker, bukan diklaim berhasil |
| Tidak ada perangkat/akun distribusi | Beta belum dapat diuji pengguna nyata | Distribusi ditahan; integration test disiapkan |

**Keputusan:** **HOLD** perluasan distribusi. Kandidat `1.3.0+22` layak secara
quality gate dan artefak, tetapi belum memenuhi syarat bukti beta (instalasi pada
perangkat, event Analytics terverifikasi, dan crash report terverifikasi). Tidak ada
bug kritis yang ditemukan pada alur utama; penahanan bersifat proses, bukan karena
kegagalan kode.

**Kriteria lanjut ke tester:**
1. AAB diunggah ke track Internal testing/Firebase App Distribution dengan versi yang sama.
2. Minimal satu tester memasang dan menjalankan alur utama pada perangkat.
3. Event `beta_feedback_sent` terlihat di Analytics DebugView.
4. Satu error non-fatal/uji Crashlytics terlihat dengan versi `1.3.0 (22)`.
5. Tidak ada data pribadi pada log/dashboard.

---

## 6. Keterbatasan dan demonstrasi alternatif

- **Distribusi:** tidak ada akses Play Console/Firebase. Demonstrasi alternatif
  adalah build AAB bertanda tangan + verifikasi `jarsigner` + render UI dari kode
  yang sama. Ini bukan pengganti instalasi pada perangkat dan dicatat sebagai
  keterbatasan.
- **Perangkat:** `flutter devices` hanya menampilkan Windows, Chrome, dan Edge.
  Tidak ada Android. `adb devices` kosong. Karena itu integration test tidak
  diklaim lulus.
- **Firebase:** tanpa `google-services.json`, plugin Google Services tidak
  diterapkan (lihat `android/app/build.gradle.kts`). Aplikasi memakai buffer lokal
  dan menampilkan status tersebut secara jujur di halaman debug.
- **AI:** tidak ada log mentah dari layanan produksi yang dikirim ke AI. Analisis
  dilakukan pada kode dan output test lokal yang sudah tidak memuat kredensial.

---

## 7. Catatan penggunaan AI

| Item | Keterangan |
|---|---|
| Alat | Asisten coding AI (OpenCode) |
| Tujuan | Meninjau arsitektur telemetry, sanitasi PII, gate rilis, dan menyusun laporan |
| Konteks yang diberikan | Kode sumber proyek, output `flutter analyze`/`flutter test`, struktur workflow, dan pesan error build. Tidak ada email, token, password, URL privat, atau data pengguna |
| Data yang disamarkan | Keystore/password tidak pernah dibaca isinya; `key.properties` di-*redact*; log PII diuji memakai data fiktif `beta.tester@example.com` dan token dummy |
| Cara verifikasi saran | Setiap perubahan dijalankan ulang melalui `dart format`, `flutter analyze --fatal-infos`, `flutter test --coverage`, build AAB, dan `jarsigner -verify` |
| Saran yang ditolak | Klaim dashboard Firebase/Play Console tidak dibuat karena tidak ada bukti; screenshot dashboard tidak difabrikasi |

---

## 8. Langkah berikutnya

1. Buat project Firebase Android dan jalankan `flutterfire configure`.
2. Simpan `google-services.json` sebagai secret CI (`GOOGLE_SERVICES_JSON`), jangan
   commit nilai lokal.
3. Sediakan perangkat/emulator Android; jalankan `flutter test integration_test -d <device>`.
4. Unggah AAB `1.3.0+22` ke Internal testing, undang tester, catat perangkat/OS.
5. Pantau crash-free users/sessions, issue baru, dan event `beta_feedback_sent`.
6. Jika tidak ada masalah pada alur utama selama periode beta, naikkan build number
   (mis. `1.3.1+23`) dan lanjut ke closed testing.
