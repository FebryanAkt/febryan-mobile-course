// Script kandidat rilis: menjalankan seluruh quality gate, membangun AAB
// bertanda tangan, lalu menulis bukti (commit, versi, hash, hasil gate) ke
// docs/release-evidence/.
//
// Pemakaian:
//   dart run tool/release_candidate.dart --channel internal
//
// Script ini tidak mengunggah apa pun ke Play Console/Firebase. Unggahan tetap
// dilakukan manual agar tidak ada bukti distribusi yang dibuat-buat.

import 'dart:convert';
import 'dart:io';

const _evidenceDir = 'docs/release-evidence';

Future<void> main(List<String> args) async {
  final channel = _option(args, '--channel') ?? 'internal';
  final skipBuild = args.contains('--skip-build');

  final version = _readVersion();
  final commit = await _git(['rev-parse', '--short', 'HEAD']);
  final fullCommit = await _git(['rev-parse', 'HEAD']);
  // Batasi pemeriksaan pada direktori proyek week14 agar perubahan/pekerjaan
  // lain di repository (misalnya folder minggu berikutnya) tidak dianggap
  // bagian dari kandidat rilis ini.
  final dirty = (await _git(['status', '--porcelain', '--', '.'])).isNotEmpty;

  stdout.writeln('Kandidat rilis $version (commit $commit, kanal $channel)');
  stdout.writeln('Working tree bersih: ${!dirty}');

  final gates = <Map<String, Object?>>[];

  await _runGate(gates, 'flutter pub get', ['flutter', 'pub', 'get']);
  await _runGate(gates, 'dart format --set-exit-if-changed', [
    'dart',
    'format',
    '--output=none',
    '--set-exit-if-changed',
    '.',
  ]);
  await _runGate(gates, 'flutter analyze --fatal-infos', [
    'flutter',
    'analyze',
    '--fatal-infos',
  ]);
  await _runGate(gates, 'flutter test --coverage', [
    'flutter',
    'test',
    '--coverage',
  ]);

  String? artifactPath;
  String? artifactSha256;
  int? artifactBytes;

  if (!skipBuild) {
    await _runGate(gates, 'flutter build appbundle --release', [
      'flutter',
      'build',
      'appbundle',
      '--release',
      '--dart-define=APP_ENV=beta',
      '--dart-define=APP_VERSION=$version',
      '--dart-define=RELEASE_CHANNEL=$channel',
      '--dart-define=GIT_COMMIT=$commit',
    ]);

    final aab = File('build/app/outputs/bundle/release/app-release.aab');
    if (!aab.existsSync()) {
      stderr.writeln('AAB tidak ditemukan di ${aab.path}');
      exitCode = 1;
      return;
    }
    artifactPath = aab.path;
    artifactBytes = aab.lengthSync();
    artifactSha256 = await _sha256(aab.path);
  }

  final failed = gates.where((gate) => gate['exitCode'] != 0).toList();
  final evidence = {
    'version': version,
    'channel': channel,
    'commit': fullCommit,
    'shortCommit': commit,
    'workingTreeDirty': dirty,
    'generatedAt': DateTime.now().toUtc().toIso8601String(),
    'gates': gates,
    'artifact': {
      'path': artifactPath,
      'bytes': artifactBytes,
      'sha256': artifactSha256,
    },
    'passed': failed.isEmpty,
  };

  final dir = Directory(_evidenceDir)..createSync(recursive: true);
  final file = File('${dir.path}/rc-$version-$commit.json');
  file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(evidence));

  stdout.writeln('');
  stdout.writeln('Bukti ditulis ke ${file.path}');
  for (final gate in gates) {
    final status = gate['exitCode'] == 0 ? 'LULUS' : 'GAGAL';
    stdout.writeln('  [$status] ${gate['name']}');
  }
  if (artifactSha256 != null) {
    stdout.writeln('  AAB ${artifactBytes!} bytes');
    stdout.writeln('  SHA-256 $artifactSha256');
  }

  if (failed.isNotEmpty) {
    stderr.writeln('Kandidat rilis TIDAK layak: ${failed.length} gate gagal.');
    exitCode = 1;
  }
}

String _readVersion() {
  final pubspec = File('pubspec.yaml').readAsLinesSync();
  for (final line in pubspec) {
    if (line.startsWith('version:')) {
      return line.substring('version:'.length).trim();
    }
  }
  throw StateError('version tidak ditemukan di pubspec.yaml');
}

String? _option(List<String> args, String name) {
  final index = args.indexOf(name);
  if (index == -1 || index + 1 >= args.length) return null;
  return args[index + 1];
}

Future<String> _git(List<String> args) async {
  final result = await Process.run('git', args, runInShell: false);
  if (result.exitCode != 0) {
    throw StateError('git ${args.join(' ')} gagal: ${result.stderr}');
  }
  return (result.stdout as String).trim();
}

Future<String> _sha256(String path) async {
  final result = await Process.run('powershell', [
    '-NoProfile',
    '-Command',
    '(Get-FileHash -Algorithm SHA256 "$path").Hash',
  ], runInShell: false);
  if (result.exitCode == 0) {
    return (result.stdout as String).trim().toLowerCase();
  }

  final shasum = await Process.run('sha256sum', [path], runInShell: false);
  if (shasum.exitCode == 0) {
    return (shasum.stdout as String).split(' ').first.trim();
  }

  throw StateError('Tidak dapat menghitung SHA-256 untuk $path');
}

Future<void> _runGate(
  List<Map<String, Object?>> gates,
  String name,
  List<String> command,
) async {
  stdout.writeln('-> $name');
  final stopwatch = Stopwatch()..start();
  // runInShell diperlukan di Windows agar `flutter`/`dart` (.bat) dapat
  // dijalankan; shell juga tersedia di runner Linux.
  final result = await Process.run(
    command.first,
    command.sublist(1),
    runInShell: true,
  );
  stopwatch.stop();

  final output = '${result.stdout}${result.stderr}';
  gates.add({
    'name': name,
    'command': command.join(' '),
    'exitCode': result.exitCode,
    'durationMs': stopwatch.elapsedMilliseconds,
    'outputTail': _tail(output, 12),
  });

  if (result.exitCode != 0) {
    stderr.writeln(_tail(output, 40));
  }
}

String _tail(String output, int lines) {
  final trimmed = output.trimRight().split('\n');
  if (trimmed.length <= lines) return trimmed.join('\n');
  return trimmed.sublist(trimmed.length - lines).join('\n');
}
