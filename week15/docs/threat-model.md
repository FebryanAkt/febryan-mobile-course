# Threat Model - Week 15 Secure Mobile Development

## Ruang lingkup

Aplikasi `week15_security` adalah aplikasi manajemen tugas Flutter yang dipakai
sebagai bahan review keamanan. Fokus review: penyimpanan token, konfigurasi
Android, penanganan log/error, build release, dan dependensi. Backend nyata tidak
tersedia pada praktikum ini, sehingga kontrol komunikasi hanya diverifikasi pada
konfigurasi platform.

## Aset yang dilindungi

| ID | Aset | Lokasi | Dampak jika bocor |
|---|---|---|---|
| A1 | Access/refresh token sesi | Perangkat (secure storage) | Pencurian sesi dan akses tidak sah |
| A2 | Data tugas pengguna | Memori/perangkat | Kebocoran data pribadi/akademik |
| A3 | Log, error, dan telemetry | Log lokal/Crashlytics | Kebocoran token, email, URL privat |
| A4 | Artefak build dan signing key | Mesin build/CI | APK/AAB palsu, pembaruan berbahaya |
| A5 | Konfigurasi API dan environment | Build config | Kesalahan koneksi ke server tidak tepercaya |

## Ancaman dan kontrol

| Aset | Ancaman | Jalur serangan | Kontrol yang sudah ada | Risiko awal |
|---|---|---|---|---|
| A1 | Token dibaca dari penyimpanan biasa | `SharedPreferences`, backup, perangkat di-root | TokenStore + `flutter_secure_storage` (Keystore/Keychain) | Tinggi |
| A1 | Token tersisa setelah logout | Kegagalan refresh, logout tidak membersihkan | `clear()` menghapus access dan refresh token; diuji unit test | Sedang |
| A2 | Data tugas terbaca lewat backup | `adb backup`, cloud backup | `android:allowBackup="false"`, `fullBackupContent="false"` | Sedang |
| A3 | Token/email/URL muncul di log | `debugPrint`, pesan error mentah | `SecureLogger` hanya aktif di debug + `PiiRedactor` | Tinggi |
| A3 | Pesan error internal tampil ke pengguna | Exception mentah pada SnackBar/UI | Pesan generik ke pengguna, detail diredaksi ke log debug | Sedang |
| A4 | Kode release mudah dibongkar | APK tanpa obfuscation | Build `--obfuscate --split-debug-info`, simbol disimpan | Sedang |
| A5 | Trafik HTTP/CA tidak tepercaya | MITM pada jaringan publik | `usesCleartextTraffic="false"` + network security config | Sedang |
| A5 | Sertifikat palsu diterima | MITM dengan CA pengguna | CA sistem saja; certificate pinning belum diterapkan | Sedang |

## Permukaan serangan

1. **Penyimpanan lokal** - token dan preferensi.
2. **Jaringan** - API HTTPS (belum ada backend nyata pada praktikum).
3. **Log dan error** - console debug, Crashlytics, laporan bug.
4. **Artefak rilis** - APK/AAB, simbol debug, keystore.
5. **Rantai pasok** - paket pub.dev dan plugin Android.

## Prioritas

Risiko A1 dan A3 berprioritas tertinggi karena berdampak langsung pada
pengambilalihan sesi. A4/A5 ditangani melalui hardening build dan konfigurasi
jaringan. Risiko yang belum dapat ditutup (pinning, perangkat di-root) dicatat
pada `risk-register.md`.
