import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week14_monitoring/pages/task_page.dart';
import 'package:week14_monitoring/repositories/fake_task_repository.dart';
import 'package:week14_monitoring/services/task_service.dart';
import 'package:week14_monitoring/telemetry/memory_telemetry_sink.dart';
import 'package:week14_monitoring/telemetry/telemetry_service.dart';

void main() {
  testWidgets('Umpan balik beta hanya mengirim rating dan nama layar', (
    tester,
  ) async {
    final sink = MemoryTelemetrySink();
    final telemetry = TelemetryService(sinks: [sink]);

    await tester.pumpWidget(
      MaterialApp(
        home: TaskPage(
          taskService: TaskService(FakeTaskRepository()),
          telemetry: telemetry,
          memorySink: sink,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('beta-feedback-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('beta-feedback-dialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('beta-rating-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('beta-feedback-submit')));
    await tester.pumpAndSettle();

    final feedback = sink.entries.last;
    expect(feedback.name, equals('beta_feedback_sent'));
    expect(feedback.parameters, equals({'screen_name': 'home', 'rating': 5}));
    expect(
      find.text('Terima kasih, umpan balik beta terkirim'),
      findsOneWidget,
    );
  });
}
