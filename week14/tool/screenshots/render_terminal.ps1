# Render sebuah halaman HTML menjadi PNG memakai Chrome headless.
#
# Contoh:
#   powershell -File tool/screenshots/render_terminal.ps1 `
#     -Html ..\..\screenshots\step2.html -Out ..\..\screenshots\step2.png
#
# Dipakai untuk membuat tangkapan layar bukti terminal pada laporan.
param(
    [Parameter(Mandatory = $true)][string]$Html,
    [Parameter(Mandatory = $true)][string]$Out,
    [int]$Width = 1280,
    [int]$Height = 820
)

$ErrorActionPreference = 'Stop'

$chromeCandidates = @(
    'C:\Program Files\Google\Chrome\Application\chrome.exe',
    'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe'
)
$chrome = $chromeCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $chrome) {
    throw 'Chrome tidak ditemukan. Pasang Google Chrome untuk merender screenshot.'
}

$htmlPath = (Resolve-Path $Html).Path
$outPath = [System.IO.Path]::GetFullPath($Out)
$outDir = Split-Path -Parent $outPath
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }

$url = ([System.Uri]('file:///' + ($htmlPath -replace '\\', '/'))).AbsoluteUri

# Chrome menulis info screenshot ke stderr. Pada Windows PowerShell, stderr dari
# native command bisa menjadi terminating error bila ErrorActionPreference=Stop,
# jadi turunkan sementara dan buang output-nya.
$previousEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
& $chrome --headless=new --disable-gpu --hide-scrollbars `
    --force-device-scale-factor=1 --window-size="$Width,$Height" `
    --screenshot="$outPath" $url 2>&1 | Out-Null
$ErrorActionPreference = $previousEap

if (-not (Test-Path $outPath)) {
    throw "Screenshot gagal dibuat: $outPath"
}

Write-Output "Screenshot: $outPath"
