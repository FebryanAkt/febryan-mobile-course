# Laporan Praktikum Minggu 13: CI/CD dan Otomatisasi Pipeline Flutter

**Mata Kuliah:** Pemrograman Mobile  
**Program Studi:** D4 Teknik Informatika — Jurusan Teknologi Informasi, Politeknik Negeri Malang  
**Topik:** *Continuous Integration & Continuous Delivery (CI/CD)* dengan GitHub Actions, Build APK/AAB, Semantic Versioning, dan Manajemen Secrets  
**Referensi Codelab:** [Minggu 13: CI/CD dan Otomatisasi](https://jti-polinema.github.io/flutter-codelab/13-minggu-13-ci-cd-automation/index.html#0)

---


## 1. Ringkasan Modul & Tujuan Pembelajaran

Pada praktikum Minggu 13, disiapkan pipeline **CI/CD otomatis** untuk aplikasi Flutter menggunakan **GitHub Actions** agar seluruh pemeriksaan kualitas kode, pengujian otomatis, hingga pembuatan artefak rilis Android (`APK` dan `AAB`) berjalan konsisten dan dapat direproduksi.

Capaian yang telah dikerjakan:
- Menyiapkan proyek Flutter `week13_ci_cd` (berbasis arsitektur *Task Manager* dari Minggu 12 dengan tambahan `BuildConfig` untuk konfigurasi `--dart-define` non-rahasia).
- Membuat workflow GitHub Actions [`flutter-ci.yml`](../.github/workflows/flutter-ci.yml) di root repository (dengan `working-directory: week13`) serta salinannya di [`week13/.github/workflows/flutter-ci.yml`](.github/workflows/flutter-ci.yml).
- Memverifikasi seluruh gate CI secara lokal (`flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test --coverage`).
- Membangun artefak release Android (`app-release.apk` dan `app-release.aab`) secara lokal dan mengonfigurasi `actions/upload-artifact@v4`.
- Menerapkan *Semantic Versioning* (`1.1.0+2` pada `pubspec.yaml`), audit keamanan *secrets*, serta mendokumentasikan kesiapan pipeline sebelum di-push ke GitHub.

---

## 1. Dokumentasi Langkah Percobaan & Screenshot

### Step 0: Persiapan Project Flutter & SDK

1. Memeriksa versi Flutter & Dart lokal: `Flutter 3.47.6` (`channel stable`), `Dart 3.13.5`, `DevTools 2.60.0`.
2. Membuat proyek Flutter di folder `week13` dengan platform Android dan Web:
   ```powershell
   cd week13
   flutter create --org com.polinema.week13 --project-name week13_ci_cd --platforms=android,web .
   ```
3. Mengonfigurasi `pubspec.yaml` (`version: 1.1.0+2`), menyalin modul aplikasi + test suite, menambahkan `lib/config/build_config.dart` beserta unit test-nya, lalu menjalankan `flutter pub get`.
4. Memastikan **tidak ada** password, token privat, atau keystore yang dimasukkan ke dalam source code.

![Step 0 - Persiapan Project Flutter & SDK](screenshots/step0-project-setup.png)

---

### Step 1: Memahami CI/CD, Event Trigger & Minimum Permissions

Merancang alur kerja otomatis dari *commit/PR* hingga pengunggahan artefak aplikasi pada `.github/workflows/flutter-ci.yml`:
- **Event Trigger:**
  - `push` pada branch `main` untuk memvalidasi perubahan yang masuk ke branch utama.
  - `pull_request` pada branch `main` untuk memverifikasi kode sebelum proses *merge*.
  - `workflow_dispatch` agar pipeline dapat dijalankan manual melalui tab Actions.
- **Keamanan Permission & Concurrency:**
  - `permissions: contents: read` menerapkan prinsip *least privilege* (hanya izin baca kode).
  - *Pull request* dari repository fork secara bawaan tidak memiliki akses ke GitHub Secrets.
  - `concurrency` dengan `cancel-in-progress: true` membatalkan eksekusi lama pada branch yang sama agar resource runner efisien.

![Step 1 - Desain Pipeline CI/CD & Permissions](screenshots/step1-workflow-design.png)

---

### Step 2: Membuat Workflow CI & Verifikasi Lokal

Langkah-langkah quality gate yang dikonfigurasi pada job `test-and-build` (runner `ubuntu-latest` dengan `actions/checkout@v4` dan `subosito/flutter-action@v2` channel `stable`) dan diverifikasi langsung secara lokal sebelum push:

| Langkah | Perintah | Hasil Eksekusi Lokal |
|---|---|---|
| Resolusi Dependensi | `flutter pub get` | `Changed 9 dependencies!` (Exit code `0`) |
| Pemeriksaan Format | `dart format --output=none --set-exit-if-changed .` | `Formatted 16 files (0 changed) in 0.13 seconds.` |
| Analisis Statis Ketat | `flutter analyze --fatal-infos` | `No issues found! (ran in 63.2s)` |
| Pengujian & Coverage | `flutter test --coverage` | `00:15 +34: All tests passed!` (`coverage/lcov.info` dihasilkan) |

![Step 2 - Verifikasi Lokal Format, Analyze, dan Test](screenshots/step2-local-ci-checks.png)

---

### Step 3: Membangun & Menyimpan Artefak APK/AAB

Setelah seluruh test lulus, workflow menjalankan build release Android dan menyimpan hasilnya menggunakan `actions/upload-artifact@v4`:
- **Build APK (`flutter build apk --release`):**
  - Pada eksekusi lokal (`--target-platform android-arm64`), berhasil dibangun `build/app/outputs/flutter-apk/app-release.apk` berukuran **16.4 MB** (`17,192,950` bytes) dalam **175.8s**.
  - Tree-shaking aset font `MaterialIcons-Regular.otf` mereduksi ukuran font dari `1,645,184` menjadi `2,592` bytes (`99.8%`).
- **Build AAB (`flutter build appbundle --release`):**
  - Berhasil dibangun `build/app/outputs/bundle/release/app-release.aab` berukuran **16.4 MB** (`17,190,192` bytes) dalam **68.8s**.
- **Upload Artifact di GitHub Actions:**
  - Disimpan dengan nama artefak `android-builds`, `if-no-files-found: error`, dan masa retensi `retention-days: 7`.
  - Catatan: pada `week13/android/gradle.properties`, alokasi memori Gradle disesuaikan menjadi `-Xmx1536m` dengan `org.gradle.workers.max=1` dan `org.gradle.daemon=false` agar kompilasi AOT `gen_snapshot` berjalan stabil pada lingkungan dengan RAM terbatas.

![Step 3 - Build Release APK & AppBundle](screenshots/step3-android-build-artifacts.png)

---

### Step 4: Semantic Versioning, `--dart-define` & Keamanan Secrets

1. **Semantic Versioning (`pubspec.yaml` & `android/app/build.gradle.kts`):**
   - Versi proyek diatur ke **`1.1.0+2`** (`versionName = 1.1.0`, `versionCode = 2`), meningkat dari versi awal template `1.0.0+1`.
   - Format `MAJOR.MINOR.PATCH+BUILD_NUMBER`: *major* untuk perubahan incompatible, *minor* untuk fitur kompatibel, *patch* untuk perbaikan bug, dan *build number* dinaikkan di setiap rilis/unggahan baru.
   - Konvensi Git tag rilis: `v1.1.0` pada commit yang telah lulus pemeriksaan CI.
2. **Konfigurasi Non-Secret & Secrets:**
   - `lib/config/build_config.dart` membaca `APP_ENV`, `APP_VERSION`, dan `API_BASE_URL` melalui `String.fromEnvironment` (`--dart-define`). Nilai ini bersifat konfigurasi publik karena dapat diekstrak dari biner aplikasi klien.
   - Tidak ada *API key privat*, *password*, maupun file `.jks`/`.keystore` yang disimpan di repository. Material signing produksi nantinya harus disimpan pada **GitHub Actions Secrets** dan hanya diinjeksikan pada workflow rilis yang dibatasi (bukan pull request).

![Step 4 - Versioning & Keamanan Secrets](screenshots/step4-versioning-secrets.png)

---

### Step 5: Evaluasi Pipeline & Kesiapan Push ke GitHub

Seluruh tahapan pipeline telah diverifikasi secara lokal dari instalasi dependensi, format, analisis statis, pengujian otomatis, hingga build artefak APK & AAB. Sesuai instruksi praktikum agar **tidak di-push ke GitHub terlebih dahulu**, status `git status -s` menunjukkan perubahan tersimpan rapi di lokal (`?? .github/` dan `?? week13/`) tanpa file build/cache yang bocor ke Git berkat `week13/.gitignore`.

![Step 5 - Status Lokal & Kesiapan Pipeline](screenshots/step5-pipeline-ready-status.png)

---

## 4. Ringkasan Hasil Pengujian & Code Coverage

Dari eksekusi `flutter test --coverage` (`34/34` unit & widget tests lulus), ringkasan cakupan baris kode pada `week13/coverage/lcov.info` adalah **258 / 326 baris (79.1%)**:

| Berkas Sumber (`lib/`) | Baris Tercakup | Total Baris | Persentase |
|---|:---:|:---:|:---:|
| `lib/config/build_config.dart` | 1 | 1 | **100.0%** |
| `lib/validators/task_validator.dart` | 13 | 13 | **100.0%** |
| `lib/repositories/fake_task_repository.dart` | 24 | 25 | **96.0%** |
| `lib/widgets/task_tile.dart` | 44 | 46 | **95.7%** |
| `lib/widgets/task_input_form.dart` | 40 | 42 | **95.2%** |
| `lib/services/task_service.dart` | 26 | 28 | **92.9%** |
| `lib/pages/task_page.dart` | 102 | 118 | **86.4%** |
| `lib/models/task_item.dart` | 8 | 37 | **21.6%** |
| `lib/repositories/in_memory_task_repository.dart` | 0 | 16 | **0.0%** |
| **Total** | **258** | **326** | **79.1%** |

---

## 5. Tugas Codelab: Versi Berikutnya, Pemeriksaan & Risiko Keamanan

- **Versi Berikutnya:** Setelah rilis `1.1.0+2` (tag `v1.1.0`), target versi berikutnya adalah **`1.2.0+3`** (jika menambah fitur kompatibel seperti *signed release workflow* atau integrasi notifikasi) atau **`1.1.1+3`** (jika hanya perbaikan bug). Build number wajib naik menjadi `+3`.
- **Pemeriksaan yang Dijalankan di Pipeline:**
  1. `flutter pub get` — konsistensi resolusi dependensi.
  2. `dart format --output=none --set-exit-if-changed .` — kepatuhan format kode Dart.
  3. `flutter analyze --fatal-infos` — zero error, warning, maupun info lint.
  4. `flutter test --coverage` — verifikasi 34 unit & widget test serta generasi `lcov.info`.
  5. `flutter build apk --release` & `flutter build appbundle --release` — validasi kompilasi rilis Android dan pengunggahan artefak `android-builds`.
- **Risiko Keamanan yang Masih Perlu Ditangani Sebelum Rilis Produksi:**
  1. **Signing Konfigurasi Debug:** Saat ini `android/app/build.gradle.kts` masih memakai `signingConfig = signingConfigs.getByName("debug")` untuk `release`. Sebelum distribusi ke Play Store, wajib menyiapkan release keystore produksi yang di-decode dari **GitHub Secrets** hanya pada workflow/environment rilis terproteksi (bukan pada event `pull_request`).
  2. **Proteksi Branch `main`:** Aktifkan *Branch Protection Rules* di GitHub agar PR tidak bisa di-merge sebelum status check `test-and-build` berwarna hijau dan ditinjau reviewer.
  3. **Audit Dependensi & Izin Android:** Lakukan peninjauan berkala terhadap izin pada `AndroidManifest.xml`, pembaruan dependensi (`flutter pub outdated`), dan pastikan tidak ada secret yang pernah tercetak di log CI.

---

## 2. Refleksi Modul Minggu 13

### 1. Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?
Melalui pipeline CI (`dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, dan `flutter test --coverage`), masalah yang langsung tertangkap otomatis sebelum *merge* antara lain: inkonsistensi gaya penulisan/indentasi kode Dart, pelanggaran aturan lint/unused import/dead code (termasuk level *info* karena `--fatal-infos`), regresi logika bisnis dan validasi form, kerusakan *widget tree* UI, serta kegagalan kompilasi Android (`APK`/`AAB`) atau hilangnya artefak build.

### 2. Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?
Untuk menginvestigasi build yang gagal dengan cepat, informasi utama yang dibutuhkan meliputi:
- **Nama step yang gagal & exit code** pada halaman run GitHub Actions (misalnya gagal di `flutter analyze`, `flutter test`, atau `assembleRelease`).
- **Log detail error/stack trace** dari runner (seperti baris kode yang tidak terformat, assertion test yang gagal, atau error Gradle/memory seperti `Out of memory` pada `gen_snapshot`).
- **Commit SHA, branch/PR pemicu, serta diff perubahan** yang memicu run tersebut.
- **Versi environment runner** (OS `ubuntu-latest`, versi Flutter/Dart dari `subosito/flutter-action`, versi Gradle/Java/AGP).

### 3. Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?
Walaupun pipeline CI hijau, proses berikut tetap memerlukan persetujuan/pemeriksaan manual sebelum rilis ke pengguna:
- **Code Review & Approval PR** oleh rekan tim/maintainer untuk memastikan kesesuaian arsitektur dan logika bisnis.
- **Verifikasi Release Signing & Keystore** (memastikan APK/AAB ditandatangani dengan keystore produksi yang valid, bukan debug key).
- **Pengujian pada Perangkat Fisik/Emulator Nyata** untuk memvalidasi performa UI, alur navigasi end-to-end, perizinan Android, serta kompatibilitas layar.
- **Persetujuan Rilis & Metadata Store** (catatan rilis, kesesuaian versi `versionName`/`versionCode`, dan persetujuan pengiriman manual ke Google Play Console).

---


