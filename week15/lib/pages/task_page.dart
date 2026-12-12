import 'dart:async';

import 'package:flutter/material.dart';

import '../config/build_config.dart';
import '../models/task_item.dart';
import '../repositories/in_memory_task_repository.dart';
import '../security/secure_logger.dart';
import '../security/security_status_page.dart';
import '../services/task_service.dart';
import '../telemetry/analytics_event.dart';
import '../telemetry/memory_telemetry_sink.dart';
import '../telemetry/telemetry_service.dart';
import '../widgets/beta_feedback_dialog.dart';
import '../widgets/task_input_form.dart';
import '../widgets/task_tile.dart';
import 'telemetry_debug_page.dart';

/// Halaman Utama Pengujian Kualitas dan Manajemen Tugas
class TaskPage extends StatefulWidget {
  final TaskService? taskService;
  final TelemetryService? telemetry;
  final MemoryTelemetrySink? memorySink;

  const TaskPage({
    super.key,
    this.taskService,
    this.telemetry,
    this.memorySink,
  });

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  late final TaskService _service;
  late final TelemetryService _telemetry;
  final TextEditingController _searchController = TextEditingController();

  List<TaskItem> _tasks = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  bool? _filterCompleted;

  @override
  void initState() {
    super.initState();
    _service = widget.taskService ?? TaskService(InMemoryTaskRepository());
    _telemetry = widget.telemetry ?? TelemetryService();
    _loadInitialData();
    _searchController.addListener(_onSearchChanged);
    unawaited(
      _telemetry.logEvent(
        AnalyticsEvent.homeViewed,
        parameters: {'app_env': BuildConfig.appEnv},
      ),
    );
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() => _searchQuery = _searchController.text);
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await _service.loadTasks();
      if (mounted) {
        setState(() {
          _tasks = List<TaskItem>.from(items);
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      SecureLogger.error(e, stackTrace, name: 'task_page.load');
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal memuat tugas. Periksa koneksi lalu coba lagi.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleAddTask(
    String title,
    String description,
    String priority,
  ) async {
    try {
      final created = await _service.createTask(
        title: title,
        description: description,
        priority: priority,
      );
      if (mounted) {
        setState(() {
          _tasks = [created, ..._tasks];
        });
        unawaited(
          _telemetry.logEvent(
            AnalyticsEvent.taskCreated,
            parameters: {'priority': created.priority},
          ),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tugas "${created.title}" berhasil ditambahkan!'),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e, stackTrace) {
      SecureLogger.error(e, stackTrace, name: 'task_page.create');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Gagal menambahkan tugas. Silakan coba lagi.'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  Future<void> _handleToggleTask(String id) async {
    try {
      final updated = await _service.toggleCompletion(id);
      if (mounted) {
        setState(() {
          _tasks = _tasks.map((t) => t.id == id ? updated : t).toList();
        });
        unawaited(
          _telemetry.logEvent(
            updated.isCompleted
                ? AnalyticsEvent.taskCompleted
                : AnalyticsEvent.taskReopened,
            parameters: {'priority': updated.priority},
          ),
        );
      }
    } catch (e, stackTrace) {
      SecureLogger.error(e, stackTrace, name: 'task_page.toggle');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memperbarui status tugas. Silakan coba lagi.'),
          ),
        );
      }
    }
  }

  Future<void> _handleDeleteTask(String id) async {
    try {
      TaskItem? removed;
      for (final task in _tasks) {
        if (task.id == id) {
          removed = task;
          break;
        }
      }
      await _service.removeTask(id);
      if (mounted) {
        setState(() {
          _tasks = _tasks.where((t) => t.id != id).toList();
        });
        final removedPriority = removed?.priority;
        if (removedPriority != null) {
          unawaited(
            _telemetry.logEvent(
              AnalyticsEvent.taskDeleted,
              parameters: {'priority': removedPriority},
            ),
          );
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Tugas berhasil dihapus')));
      }
    } catch (e, stackTrace) {
      SecureLogger.error(e, stackTrace, name: 'task_page.delete');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menghapus tugas. Silakan coba lagi.'),
          ),
        );
      }
    }
  }

  Future<void> _openTelemetryDebug() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TelemetryDebugPage(
          telemetry: _telemetry,
          memorySink: widget.memorySink,
        ),
      ),
    );
  }

  Future<void> _openSecurityStatus() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SecurityStatusPage()));
  }

  Future<void> _openBetaFeedback() async {
    final rating = await showBetaFeedbackDialog(context);
    if (rating == null) return;
    await _telemetry.logEvent(
      AnalyticsEvent.betaFeedbackSent,
      parameters: {'screen_name': 'home', 'rating': rating},
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Terima kasih, umpan balik beta terkirim')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _service.filterTasks(
      _tasks,
      query: _searchQuery,
      completedOnly: _filterCompleted,
    );

    return Scaffold(
      appBar: AppBar(
        key: const Key('app-bar-title'),
        title: const Text('Task Beta', overflow: TextOverflow.ellipsis),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(
                key: const Key('version-chip'),
                label: Text(
                  'v${BuildConfig.appVersion}',
                  style: const TextStyle(fontSize: 11),
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          IconButton(
            key: const Key('open-security-status-button'),
            icon: const Icon(Icons.shield_outlined),
            tooltip: 'Security Status',
            onPressed: _openSecurityStatus,
          ),
          IconButton(
            key: const Key('open-telemetry-debug-button'),
            icon: const Icon(Icons.monitor_heart_outlined),
            tooltip: 'Telemetry Debug',
            onPressed: _openTelemetryDebug,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang',
            onPressed: _loadInitialData,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('beta-feedback-button'),
        onPressed: _openBetaFeedback,
        icon: const Icon(Icons.rate_review_outlined),
        label: const Text('Umpan Balik'),
      ),
      body: Column(
        children: [
          // Section Input Form
          Padding(
            padding: const EdgeInsets.all(16),
            child: TaskInputForm(onSave: _handleAddTask),
          ),

          // Section Search & Filter Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('search-task-field'),
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari tugas...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Selesai'),
                  selected: _filterCompleted == true,
                  onSelected: (val) {
                    setState(() => _filterCompleted = val ? true : null);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Section List Content
          Expanded(child: _buildListContent(filtered)),
        ],
      ),
    );
  }

  Widget _buildListContent(List<TaskItem> filteredList) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('loading-indicator')),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40, color: Colors.red),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                key: const Key('error-task-state'),
                style: const TextStyle(color: Colors.red, fontSize: 13),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                key: const Key('retry-button'),
                onPressed: _loadInitialData,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredList.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            key: const Key('empty-task-state'),
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.task_alt, size: 48, color: Colors.grey),
              SizedBox(height: 8),
              Text(
                'Belum ada tugas dalam daftar',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      // Ruang ekstra agar kartu terakhir tidak tertutup tombol Umpan Balik.
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: filteredList.length,
      itemBuilder: (context, index) {
        final task = filteredList[index];
        return TaskTile(
          key: ValueKey(task.id),
          task: task,
          onToggle: (_) => _handleToggleTask(task.id),
          onDelete: () => _handleDeleteTask(task.id),
        );
      },
    );
  }
}
