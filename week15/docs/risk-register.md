# Risk Register - Week 15

Dokumen ini mencatat risiko sisa setelah hardening, keputusan yang diambil, dan
alasan menerima risiko tersebut. Skala: Rendah / Sedang / Tinggi.

| ID | Risiko | Kemungkinan | Dampak | Risiko sisa | Keputusan | Justifikasi |
|---|---|---|---|---|---|---|
| R-01 | Perangkat di-root dapat membaca memori proses saat token sedang dipakai | Sedang | Tinggi | Sedang | Diterima dengan mitigasi | Secure storage melindungi data saat tersimpan; proteksi memori proses di luar kendali aplikasi Flutter. Token berumur pendek dan pencabutan di server direncanakan. |
| R-02 | Certificate pinning belum aktif | Sedang | Sedang | Sedang | Diterima sementara | Belum ada backend dan CA stabil untuk dipin. TLS wajib dan CA sistem tetap dipakai. Pinning ditambahkan saat endpoint nyata tersedia. |
| R-03 | Build release praktikum ditandatangani debug key | Tinggi | Tinggi | Tinggi | Diterima hanya untuk praktikum | Keystore produksi tidak boleh masuk repository. Artefak ini tidak boleh didistribusikan. Untuk rilis nyata gunakan keystore di CI secret. |
| R-04 | Firebase/Crashlytics tidak aktif tanpa `google-services.json` | Tinggi | Rendah | Rendah | Diterima | Telemetry tetap masuk buffer lokal; tidak ada data sensitif yang dikirim. Konfigurasi produksi disediakan lewat secret CI. |
| R-05 | Tidak ada perangkat/emulator Android untuk uji runtime Keystore/Keychain | Tinggi | Sedang | Sedang | Diterima dengan bukti alternatif | Build Android diverifikasi statis (`aapt2`), logika token diuji unit test, dan self-test secure storage dijalankan pada target web release. Keterbatasan dicatat di README. |
| R-06 | Dependensi transitive tertahan versi lama | Rendah | Rendah | Rendah | Diterima | Tidak ada CVE yang dilaporkan pada versi terkunci saat review. `flutter pub outdated` dijalankan; pembaruan dilakukan terkontrol agar tidak merusak build. |
| R-07 | Pengguna dapat mengambil screenshot layar berisi data tugas | Sedang | Rendah | Rendah | Diterima | Data tugas bersifat internal, bukan token/kredensial. `FLAG_SECURE` tidak diterapkan karena akan mengganggu penggunaan normal dan belum ada layar sangat sensitif. |

## Tindak lanjut

1. Saat backend tersedia: aktifkan certificate pinning + backup pin + prosedur rotasi.
2. Siapkan keystore rilis di CI dan ganti signing debug pada build distribusi.
3. Jalankan integration test pada emulator/perangkat Android fisik:
   - tulis token -> periksa `shared_prefs` tidak memuat token,
   - restart aplikasi -> token terbaca dari Keystore,
   - logout -> token terhapus,
   - tolak sertifikat yang tidak dikenal (setelah pinning aktif).
4. Tinjau ulang dependensi setiap sprint dan jalankan secret scanning di CI.
