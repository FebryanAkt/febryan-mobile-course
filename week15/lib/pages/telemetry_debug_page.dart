import 'package:flutter/material.dart';

import '../telemetry/analytics_event.dart';
import '../telemetry/memory_telemetry_sink.dart';
import '../telemetry/telemetry_entry.dart';
import '../telemetry/telemetry_service.dart';

/// Halaman verifikasi telemetry untuk pengujian beta.
///
/// Halaman ini hanya menampilkan buffer lokal perangkat. Tidak ada event yang
/// dibuat-buat untuk dashboard Firebase; jika Firebase belum dikonfigurasi,
/// status akan menunjukkan bahwa hanya buffer lokal yang aktif.
class TelemetryDebugPage extends StatefulWidget {
  const TelemetryDebugPage({
    super.key,
    required this.telemetry,
    this.memorySink,
  });

  final TelemetryService telemetry;
  final MemoryTelemetrySink? memorySink;

  @override
  State<TelemetryDebugPage> createState() => _TelemetryDebugPageState();
}

class _TelemetryDebugPageState extends State<TelemetryDebugPage> {
  Future<void> _sendTestEvent() async {
    await widget.telemetry.logEvent(
      AnalyticsEvent.telemetryTest,
      parameters: {'source': 'debug_screen'},
    );
    _refresh();
  }

  Future<void> _sendNonFatalError() async {
    await widget.telemetry.recordError(
      StateError('Uji error non-fatal telemetry beta'),
      StackTrace.current,
      reason: 'beta_verification',
    );
    _refresh();
  }

  Future<void> _sendRedactionDemo() async {
    await widget.telemetry.recordError(
      Exception(
        'email=beta.tester@example.com token=abc123 '
        'url=https://private.example.com/reset?key=rahasia',
      ),
      StackTrace.current,
      reason: 'redaction_demo',
    );
    _refresh();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.memorySink?.entries ?? const <TelemetryEntry>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Telemetry Debug')),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.telemetry.hasFirebaseSink
                        ? 'Firebase aktif'
                        : 'Firebase tidak aktif — hanya buffer lokal',
                    key: const Key('telemetry-firebase-status'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${entries.length} entri lokal. Data sensitif disamarkan '
                    'sebelum disimpan/dikirim.',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('send-test-event-button'),
                        onPressed: _sendTestEvent,
                        icon: const Icon(Icons.analytics_outlined),
                        label: const Text('Kirim event uji'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('send-non-fatal-button'),
                        onPressed: _sendNonFatalError,
                        icon: const Icon(Icons.bug_report_outlined),
                        label: const Text('Uji error non-fatal'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('send-redaction-button'),
                        onPressed: _sendRedactionDemo,
                        icon: const Icon(Icons.visibility_off_outlined),
                        label: const Text('Uji redaksi'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: entries.isEmpty
                ? const Center(child: Text('Belum ada entri telemetry'))
                : ListView.separated(
                    key: const Key('telemetry-entry-list'),
                    padding: const EdgeInsets.all(16),
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final entry = entries[entries.length - 1 - index];
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          entry.type == TelemetryEntryType.event
                              ? Icons.analytics_outlined
                              : Icons.error_outline,
                          color: entry.type == TelemetryEntryType.event
                              ? Colors.deepPurple
                              : (entry.fatal ? Colors.red : Colors.orange),
                        ),
                        title: Text(entry.summary),
                        subtitle: Text(
                          '${entry.timestamp.toIso8601String()}'
                          '${entry.stackTrace == null ? '' : '\n${entry.stackTrace}'}',
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
