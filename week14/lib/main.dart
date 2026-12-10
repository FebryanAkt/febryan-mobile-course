import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'config/build_config.dart';
import 'pages/task_page.dart';
import 'telemetry/analytics_event.dart';
import 'telemetry/firebase_telemetry_sink.dart';
import 'telemetry/memory_telemetry_sink.dart';
import 'telemetry/telemetry_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final memorySink = MemoryTelemetrySink();
  final telemetry = TelemetryService(sinks: [memorySink]);

  final firebaseSink = await FirebaseTelemetrySink.initialize();
  if (firebaseSink != null) {
    telemetry.addSink(firebaseSink);
  }

  FlutterError.onError = (details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
    unawaited(telemetry.recordFlutterFatalError(details));
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(
      telemetry.recordError(
        error,
        stack,
        fatal: true,
        reason: 'PlatformDispatcher',
      ),
    );
    return true;
  };

  unawaited(
    telemetry.logEvent(
      AnalyticsEvent.appOpen,
      parameters: {'app_env': BuildConfig.appEnv},
    ),
  );

  runApp(Week14MonitoringApp(telemetry: telemetry, memorySink: memorySink));
}

class Week14MonitoringApp extends StatelessWidget {
  const Week14MonitoringApp({
    super.key,
    required this.telemetry,
    required this.memorySink,
  });

  final TelemetryService telemetry;
  final MemoryTelemetrySink memorySink;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Week 14 - Deployment & Monitoring',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
      ),
      home: TaskPage(telemetry: telemetry, memorySink: memorySink),
    );
  }
}
