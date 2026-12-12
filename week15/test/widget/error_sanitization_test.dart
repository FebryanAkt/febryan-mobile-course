import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week15_security/models/task_item.dart';
import 'package:week15_security/pages/task_page.dart';
import 'package:week15_security/repositories/fake_task_repository.dart';
import 'package:week15_security/services/task_service.dart';

void main() {
  testWidgets(
    'error internal tidak ditampilkan mentah dan token/password tidak bocor',
    (tester) async {
      final repository = FakeTaskRepository(
        initialTasks: const <TaskItem>[],
        shouldThrowError: Exception(
          'password=hunter2 token=abc123 https://internal.example.com',
        ),
      );
      final service = TaskService(repository);

      await tester.pumpWidget(
        MaterialApp(home: TaskPage(taskService: service)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Gagal memuat tugas. Periksa koneksi lalu coba lagi.'),
        findsOneWidget,
      );
      expect(find.textContaining('hunter2'), findsNothing);
      expect(find.textContaining('abc123'), findsNothing);
      expect(find.textContaining('internal.example.com'), findsNothing);
    },
  );
}
