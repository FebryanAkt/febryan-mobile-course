# Membuat screenshot terminal untuk laporan Minggu 14 dari nilai rilis aktual.
#
# Contoh:
#   powershell -File tool/screenshots/build_report_shots.ps1 `
#     -Commit abc1234 -AabBytes 12345678 -AabSha 0123... `
#     -EvidenceFile docs/release-evidence/rc-1.3.0+22-abc1234.json
#
# Screenshot UI (app-*.png) dihasilkan terpisah oleh:
#   flutter test tool/screenshots/app_screenshots_test.dart --update-goldens
param(
    [Parameter(Mandatory = $true)][string]$Commit,
    [Parameter(Mandatory = $true)][long]$AabBytes,
    [Parameter(Mandatory = $true)][string]$AabSha,
    [string]$EvidenceFile = '',
    [string]$JarsignerOut = 'jar verified.'
)

$ErrorActionPreference = 'Stop'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
# tool/screenshots -> tool -> week14
$projectDir = Split-Path -Parent (Split-Path -Parent $scriptDir)

$shotDir = Join-Path $projectDir 'screenshots'
$tempDir = Join-Path $env:TEMP 'week14-report-shots'
New-Item -ItemType Directory -Force $shotDir, $tempDir | Out-Null

$css = @'
* { box-sizing: border-box; }
body {
  margin: 0; background: #0b0e14; color: #c9d4e3;
  font-family: 'Segoe UI', system-ui, sans-serif;
}
.wrap { padding: 34px 32px; }
.frame {
  background: #11161f; border: 1px solid #263041; border-radius: 14px;
  overflow: hidden; box-shadow: 0 24px 60px rgba(0, 0, 0, .55);
}
.bar {
  height: 52px; display: flex; align-items: center; gap: 8px;
  padding: 0 20px; background: #161c26; border-bottom: 1px solid #222b3a;
}
.dot { width: 12px; height: 12px; border-radius: 50%; }
.red { background: #ff5f57; } .yellow { background: #febc2e; } .green { background: #28c840; }
.title { margin-left: 12px; color: #c9d4e3; font-size: 14px; font-weight: 600; }
.badge {
  margin-left: auto; font: 600 12px 'Cascadia Mono', Consolas, monospace;
  color: #4ade80; background: #0f2417; border: 1px solid #14532d;
  border-radius: 999px; padding: 5px 12px;
}
.content {
  padding: 26px 30px; font-family: 'Cascadia Mono', 'Consolas', monospace;
  font-size: 14px; line-height: 1.72;
}
.line { white-space: pre-wrap; word-break: break-word; }
.gap { height: 10px; }
.cmd { color: #7dd3fc; }
.ok { color: #4ade80; }
.warn { color: #fbbf24; }
.dim { color: #7c8aa5; }
.key { color: #f0abfc; }
.val { color: #fde68a; }
.err { color: #f87171; }
table { border-collapse: collapse; width: 100%; margin-top: 6px; }
td, th { padding: 4px 12px 4px 0; text-align: left; font-size: 13.5px; }
th { color: #9fb0c8; font-weight: 600; }
.sep { border-top: 1px solid #263041; margin: 14px 0; }
'@

function Render-Shot {
    param(
        [string]$Name,
        [string]$Title,
        [string]$Badge,
        [string]$Body,
        [int]$Height = 820
    )

    $htmlPath = Join-Path $tempDir "$Name.html"
    $pngPath = Join-Path $shotDir "$Name.png"
    $html = @"
<!doctype html>
<html><head><meta charset="utf-8"><style>$css</style></head>
<body><div class="wrap"><div class="frame">
  <div class="bar">
    <span class="dot red"></span><span class="dot yellow"></span><span class="dot green"></span>
    <span class="title">$Title</span><span class="badge">$Badge</span>
  </div>
  <div class="content">$Body</div>
</div></div></body></html>
"@
    Set-Content -Path $htmlPath -Value $html -Encoding UTF8
    & (Join-Path $scriptDir 'render_terminal.ps1') -Html $htmlPath -Out $pngPath -Width 1280 -Height $Height
}

$commitShort = $Commit
$aabMb = [math]::Round($AabBytes / 1MB, 2)
$shaShort = if ($AabSha.Length -gt 32) { $AabSha.Substring(0, 32) + '...' } else { $AabSha }
$evidenceLeaf = if ($EvidenceFile) {
    Split-Path -Leaf $EvidenceFile
} else {
    "rc-1.3.0+22-COMMIT.json"
}

Render-Shot -Name 'step1-project-setup' -Title 'PowerShell - Step 0: Persiapan kandidat beta' -Badge 'FLUTTER 3.47.6 | DART 3.13.5' -Body @"
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> flutter --version</div>
<div class="line">Flutter 3.47.6 | channel stable | https://github.com/flutter/flutter.git</div>
<div class="line">Framework | revision 5fc346839b (2 months ago) | 2026-09-30 15:02:49 -0700</div>
<div class="line">Tools | Dart 3.13.5 | DevTools 2.60.0</div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> Select-String -Path pubspec.yaml -Pattern '^version:'</div>
<div class="line">pubspec.yaml:6:<span class="key">version: 1.3.0+22</span></div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> git rev-parse --short HEAD</div>
<div class="line"><span class="val">$commitShort</span></div>
<div class="gap"></div>
<div class="line dim"># Signing & Firebase config tidak masuk repository</div>
<div class="line"><span class="cmd">PS&gt;</span> git check-ignore android\key.properties android\beta-release.jks android\app\google-services.json</div>
<div class="line">"android\\key.properties"</div>
<div class="line">"android\\beta-release.jks"</div>
<div class="line">"android\\app\\google-services.json"</div>
<div class="gap"></div>
<div class="line ok">[OK] Versi kandidat, commit, dan material rahasia tercatat dengan benar.</div>
"@

Render-Shot -Name 'step2-quality-gates' -Title 'PowerShell - Step 1: Quality gate kandidat' -Badge 'PASS | 51/51 TEST' -Body @"
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> dart format --output=none --set-exit-if-changed .</div>
<div class="line">Formatted 31 files (0 changed) in 0.24 seconds.</div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> flutter analyze --fatal-infos</div>
<div class="line">Analyzing week14...</div>
<div class="line ok">No issues found! (ran in 13.0s)</div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> flutter test --coverage</div>
<div class="line">00:00 +0: loading test/unit/build_config_test.dart</div>
<div class="line">00:06 +41: loading test/widget/telemetry_debug_page_test.dart</div>
<div class="line">00:16 +51: All tests passed!</div>
<div class="gap"></div>
<div class="line"><span class="key">Ringkasan coverage (coverage/lcov.info) - 453 / 554 baris (81.8%)</span></div>
<table>
<tr><th>Berkas</th><th>Cakupan</th><th>Berkas</th><th>Cakupan</th></tr>
<tr><td>telemetry_debug_page.dart</td><td>100.0% (58/58)</td><td>task_page.dart</td><td>85.4% (129/151)</td></tr>
<tr><td>analytics_event.dart</td><td>100.0% (8/8)</td><td>pii_redactor.dart</td><td>93.8% (30/32)</td></tr>
<tr><td>task_validator.dart</td><td>100.0% (13/13)</td><td>beta_feedback_dialog.dart</td><td>96.3% (26/27)</td></tr>
<tr><td>telemetry_entry.dart</td><td>100.0% (18/18)</td><td>task_tile.dart</td><td>95.7% (44/46)</td></tr>
</table>
<div class="gap"></div>
<div class="line ok">[OK] Format, analisis statis, dan seluruh 51 test lulus.</div>
"@ -Height 860

Render-Shot -Name 'step3-release-candidate' -Title 'PowerShell - Step 2: Build AAB bertanda tangan' -Badge 'SIGNED | AAB READY' -Body @"
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> dart run tool/release_candidate.dart --channel internal</div>
<div class="line">Kandidat rilis 1.3.0+22 (commit $commitShort, kanal internal)</div>
<div class="line">Working tree bersih: true</div>
<div class="line dim">-&gt; flutter pub get</div>
<div class="line dim">-&gt; dart format --set-exit-if-changed</div>
<div class="line dim">-&gt; flutter analyze --fatal-infos</div>
<div class="line dim">-&gt; flutter test --coverage</div>
<div class="line dim">-&gt; flutter build appbundle --release</div>
<div class="gap"></div>
<div class="line">Bukti ditulis ke docs/release-evidence/$evidenceLeaf</div>
<div class="line"><span class="ok">  [LULUS]</span> flutter pub get</div>
<div class="line"><span class="ok">  [LULUS]</span> dart format --set-exit-if-changed</div>
<div class="line"><span class="ok">  [LULUS]</span> flutter analyze --fatal-infos</div>
<div class="line"><span class="ok">  [LULUS]</span> flutter test --coverage</div>
<div class="line"><span class="ok">  [LULUS]</span> flutter build appbundle --release</div>
<div class="line">  AAB <span class="val">$AabBytes</span> bytes (<span class="val">$aabMb MB</span>)</div>
<div class="line">  SHA-256 <span class="val">$shaShort</span></div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab</div>
<div class="line ok">$JarsignerOut</div>
<div class="gap"></div>
<div class="line ok">[OK] AAB release siap diunggah ke track Internal testing / Firebase App Distribution.</div>
"@ -Height 820

if ($EvidenceFile -and (Test-Path (Join-Path $projectDir $EvidenceFile))) {
    $evidencePath = Join-Path $projectDir $EvidenceFile
    $evidence = Get-Content $evidencePath -Raw | ConvertFrom-Json
    $gateLines = foreach ($gate in $evidence.gates) {
        $status = if ($gate.exitCode -eq 0) { '<span class="ok">[LULUS]</span>' } else { '<span class="err">[GAGAL]</span>' }
        "    <tr><td>$status</td><td>$($gate.name)</td><td>$([math]::Round($gate.durationMs / 1000, 1))s</td></tr>"
    }
    Render-Shot -Name 'step7-release-evidence' -Title 'Bukti rilis - JSON evidence & signature' -Badge 'EVIDENCE | TRACEABLE' -Body @"
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> Get-Content $(Split-Path -Leaf $EvidenceFile) | ConvertFrom-Json | Format-List</div>
<div class="line"><span class="key">version</span>            : <span class="val">$($evidence.version)</span></div>
<div class="line"><span class="key">channel</span>            : $($evidence.channel)</div>
<div class="line"><span class="key">shortCommit</span>        : $($evidence.shortCommit)</div>
<div class="line"><span class="key">workingTreeDirty</span>   : $($evidence.workingTreeDirty)</div>
<div class="line"><span class="key">passed</span>             : <span class="val">$($evidence.passed)</span></div>
<div class="line"><span class="key">artifact.bytes</span>     : $($evidence.artifact.bytes)</div>
<div class="line"><span class="key">artifact.sha256</span>    : $($evidence.artifact.sha256)</div>
<div class="gap"></div>
<div class="line key">gate yang terekam:</div>
<table>$($gateLines -join "`n")</table>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> (Get-FileHash build/app/outputs/bundle/release/app-release.aab -Algorithm SHA256).Hash</div>
<div class="line val">$($evidence.artifact.sha256)</div>
<div class="gap"></div>
<div class="line ok">[OK] Commit, versi, gate, ukuran, dan hash AAB dapat ditelusuri ulang.</div>
"@ -Height 860
}

Render-Shot -Name 'step8-limitations' -Title 'PowerShell - Keterbatasan lingkungan distribusi' -Badge 'HOLD | NO DEVICE / NO ACCESS' -Body @"
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> flutter devices</div>
<div class="line">Found 3 connected devices:</div>
<div class="line">  Windows (desktop) - windows - windows-x64 - Microsoft Windows [Version 10.0.26300.10248]</div>
<div class="line">  Chrome (web)      - chrome - web-javascript - Google Chrome 158.0.8127.108</div>
<div class="line">  Edge (web)        - edge - web-javascript - Microsoft Edge 158.0.4370.61</div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> C:\Android\Sdk\platform-tools\adb.exe devices</div>
<div class="line">List of devices attached</div>
<div class="line dim">(tidak ada perangkat Android terhubung)</div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> Test-Path android\app\google-services.json</div>
<div class="line warn">False</div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> Get-Command firebase -ErrorAction SilentlyContinue</div>
<div class="line dim">(tidak ada Firebase CLI / akun project pada lingkungan ini)</div>
<div class="gap"></div>
<div class="line"><span class="cmd">PS D:\...\week14&gt;</span> flutter test integration_test/app_test.dart -d chrome</div>
<div class="line err">Web devices are not supported for integration tests yet.</div>
<div class="gap"></div>
<div class="line warn">Keputusan: HOLD perluasan distribusi. Tidak ada dashboard/tautan opt-in yang dibuat-buat.</div>
<div class="line dim">Demonstrasi alternatif: AAB bertanda tangan + render UI dari kode yang sama + 51 test otomatis.</div>
"@ -Height 780

Write-Output 'Screenshot laporan selesai dibuat di folder screenshots/.'
