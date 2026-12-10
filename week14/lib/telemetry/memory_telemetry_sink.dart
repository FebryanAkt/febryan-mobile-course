import 'telemetry_entry.dart';
import 'telemetry_sink.dart';

/// Buffer lokal untuk verifikasi beta dan halaman debug.
///
/// Sink ini tidak mengirim data ke mana pun; entri dibatasi [maxEntries] agar
/// penggunaan memori tetap terkendali selama sesi pengujian.
class MemoryTelemetrySink implements TelemetrySink {
  MemoryTelemetrySink({this.maxEntries = 200});

  final int maxEntries;
  final List<TelemetryEntry> _entries = [];

  List<TelemetryEntry> get entries =>
      List<TelemetryEntry>.unmodifiable(_entries);

  void clear() => _entries.clear();

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async {
    _append(TelemetryEntry.event(name: name, parameters: parameters));
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    required bool fatal,
    String? reason,
  }) async {
    _append(
      TelemetryEntry.error(
        error: error,
        stack: stack,
        fatal: fatal,
        reason: reason,
      ),
    );
  }

  void _append(TelemetryEntry entry) {
    if (_entries.length >= maxEntries) {
      _entries.removeAt(0);
    }
    _entries.add(entry);
  }
}
