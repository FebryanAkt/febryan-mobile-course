import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:week14_monitoring/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Pengujian Integrasi: Alur Lengkap Penambahan Tugas dan Verifikasi Daftar',
    (tester) async {
      // 1. Jalankan aplikasi dari entry point utama
      app.main();
      await tester.pumpAndSettle();

      // 2. Verifikasi halaman utama termuat
      expect(find.byKey(const Key('app-bar-title')), findsOneWidget);
      expect(find.byKey(const Key('task-title-field')), findsOneWidget);

      // 3. Masukkan teks judul tugas baru
      const newTaskTitle = 'Menyelesaikan Seluruh Modul Deployment Minggu 14';
      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        newTaskTitle,
      );
      await tester.pumpAndSettle();

      // 4. Masukkan deskripsi tugas
      await tester.enterText(
        find.byKey(const Key('task-desc-field')),
        'Format, Analyze, Test, dan Build APK/AAB',
      );
      await tester.pumpAndSettle();

      // 5. Tekan tombol Simpan
      await tester.tap(find.byKey(const Key('save-task-button')));
      await tester.pumpAndSettle();

      // 6. Verifikasi tugas baru muncul di daftar UI
      expect(find.text(newTaskTitle), findsOneWidget);
      expect(find.textContaining('Format, Analyze, Test'), findsOneWidget);

      // 7. Uji fitur pencarian (Search Filter)
      await tester.enterText(
        find.byKey(const Key('search-task-field')),
        'Modul CI/CD',
      );
      await tester.pumpAndSettle();

      // Pastikan item yang cocok tetap tampak
      expect(find.text(newTaskTitle), findsOneWidget);

      // Bersihkan filter pencarian
      await tester.enterText(find.byKey(const Key('search-task-field')), '');
      await tester.pumpAndSettle();
    },
  );
}
