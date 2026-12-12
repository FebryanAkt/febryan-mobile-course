import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/build_config.dart';
import 'secure_token_store.dart';

/// Ringkasan kontrol keamanan yang diterapkan pada aplikasi.
///
/// Halaman ini hanya menampilkan status konfigurasi dan hasil self-test
/// secure storage. Tidak ada token atau data pribadi yang ditampilkan.
class SecurityStatusPage extends StatefulWidget {
  const SecurityStatusPage({super.key, this.tokenStore});

  final SecureTokenStore? tokenStore;

  @override
  State<SecurityStatusPage> createState() => _SecurityStatusPageState();
}

class _SecurityStatusPageState extends State<SecurityStatusPage> {
  late final SecureTokenStore _tokenStore;
  bool? _storagePassed;
  bool _runningTest = false;

  @override
  void initState() {
    super.initState();
    _tokenStore = widget.tokenStore ?? SecureTokenStore();
  }

  Future<void> _runSelfTest() async {
    setState(() => _runningTest = true);
    final passed = await _tokenStore.selfTest();
    if (!mounted) return;
    setState(() {
      _storagePassed = passed;
      _runningTest = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Status'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(
                _storagePassed == null
                    ? Icons.shield_outlined
                    : _storagePassed!
                    ? Icons.verified_user
                    : Icons.gpp_bad_outlined,
                color: _storagePassed == null
                    ? null
                    : _storagePassed!
                    ? Colors.green.shade700
                    : Colors.red.shade700,
              ),
              title: const Text('Secure storage'),
              subtitle: Text(
                _storagePassed == null
                    ? 'Belum diuji. Jalankan self-test untuk memeriksa '
                          'Keystore/Keychain.'
                    : _storagePassed!
                    ? 'LULUS - tulis, baca, dan hapus nilai uji berhasil.'
                    : 'GAGAL - secure storage tidak dapat diakses.',
                key: const Key('secure-storage-status'),
              ),
              trailing: _runningTest
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      key: const Key('run-storage-self-test'),
                      tooltip: 'Jalankan self-test',
                      icon: const Icon(Icons.play_arrow),
                      onPressed: _runSelfTest,
                    ),
            ),
          ),
          const SizedBox(height: 8),
          const _SectionTitle('Konfigurasi build'),
          _InfoTile(
            label: 'Environment',
            value: BuildConfig.appEnv,
            icon: Icons.tune,
          ),
          _InfoTile(
            label: 'Versi aplikasi',
            value: BuildConfig.appVersion,
            icon: Icons.numbers,
          ),
          _InfoTile(
            label: 'API base URL',
            value: BuildConfig.apiBaseUrl,
            icon: Icons.link,
          ),
          _InfoTile(
            label: 'Mode build',
            value: kReleaseMode ? 'release' : 'debug',
            icon: Icons.memory,
          ),
          const SizedBox(height: 8),
          const _SectionTitle('Kontrol yang aktif'),
          const _ChecklistTile(
            icon: Icons.lock_outline,
            title: 'Token hanya di secure storage',
            subtitle: 'flutter_secure_storage - Keystore/Keychain',
          ),
          const _ChecklistTile(
            icon: Icons.visibility_off_outlined,
            title: 'Log debug diredaksi dan dimatikan pada release',
            subtitle: 'SecureLogger + PiiRedactor',
          ),
          const _ChecklistTile(
            icon: Icons.wifi_off,
            title: 'Cleartext HTTP ditolak',
            subtitle: 'network_security_config.xml',
          ),
          const _ChecklistTile(
            icon: Icons.backup_outlined,
            title: 'Backup data aplikasi dinonaktifkan',
            subtitle: 'android:allowBackup="false"',
          ),
          const _ChecklistTile(
            icon: Icons.code_off,
            title: 'Build release di-obfuscate',
            subtitle: '--obfuscate --split-debug-info',
          ),
          const SizedBox(height: 16),
          Text(
            'Halaman ini tidak menampilkan nilai token atau data pribadi. '
            'Self-test hanya menulis nilai acak non-sensitif lalu menghapusnya.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        dense: true,
        leading: Icon(icon, size: 20),
        title: Text(label),
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 190),
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        dense: true,
        leading: Icon(icon, size: 20, color: Colors.green.shade700),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }
}
