<#
.SYNOPSIS
  YouTube Music APK'sını Meta Quest (Google Play Services olmayan cihaz) için patch'ler ve isteğe bağlı olarak yükler.

.DESCRIPTION
  - Gereken araçları tools/ altına indirir (Temurin JDK 21, Android platform-tools, revanced-cli, ReVanced patches, ReVanced GmsCore).
  - Kendi edindiğiniz YouTube Music APK'sına YALNIZCA uyumluluk patch'lerini uygular ("GmsCore support").
  - -Install ile Quest'e adb üzerinden GmsCore + patch'li uygulamayı kurar.

  Bu repo hiçbir Google APK'sı içermez ve dağıtmaz.

.EXAMPLE
  .\build.ps1 -Apk C:\Downloads\youtube-music.apk -Install
#>
param(
    [Parameter(Mandatory = $true)][string]$Apk,
    [switch]$Install,
    [switch]$SpoofStreams,   # "Spoof video streams" patch'ini de dene (yalnız desteklenen sürümlerde çalışır)
    [switch]$Force = $true   # Sürüm uyumluluk kontrolünü atla
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root  = $PSScriptRoot
$tools = Join-Path $root 'tools'
$out   = Join-Path $root 'out'
New-Item -ItemType Directory -Force $tools, $out | Out-Null

function Get-Tool([string]$Name, [string]$Url) {
    $dest = Join-Path $tools $Name
    if (-not (Test-Path $dest)) {
        Write-Host "[indir] $Name"
        Invoke-WebRequest -Uri $Url -OutFile $dest -Headers @{ 'User-Agent' = 'ytmusic-quest-build' }
    }
    return $dest
}

function Get-GitHubAsset([string]$Repo, [string]$Pattern) {
    $rel = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ 'User-Agent' = 'ytmusic-quest-build' }
    $asset = $rel.assets | Where-Object { $_.name -match $Pattern } | Select-Object -First 1
    if (-not $asset) { throw "$Repo içinde '$Pattern' bulunamadı" }
    return $asset.browser_download_url
}

# --- JDK 21 ---
$javaExe = Get-ChildItem -Path (Join-Path $tools 'jdk') -Filter java.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $javaExe) {
    $zip = Get-Tool 'jdk.zip' 'https://api.adoptium.net/v3/binary/latest/21/ga/windows/x64/jdk/hotspot/normal/eclipse'
    Expand-Archive $zip -DestinationPath (Join-Path $tools 'jdk') -Force
    $javaExe = Get-ChildItem -Path (Join-Path $tools 'jdk') -Filter java.exe -Recurse | Select-Object -First 1
}
$java = $javaExe.FullName

# --- platform-tools (adb) ---
$adb = Join-Path $tools 'platform-tools\adb.exe'
if (-not (Test-Path $adb)) {
    $zip = Get-Tool 'platform-tools.zip' 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip'
    Expand-Archive $zip -DestinationPath $tools -Force
}

# --- ReVanced ---
$cli     = Get-Tool 'revanced-cli.jar' (Get-GitHubAsset 'ReVanced/revanced-cli' '-all\.jar$')
# revanced-patches GitHub'da erişime kapalı; resmi ReVanced API'sinden alınır.
$patches = Get-Tool 'patches.rvp' 'https://api.revanced.app/v5/patches.rvp'
$gms     = Get-Tool 'gmscore.apk' (Get-GitHubAsset 'ReVanced/GmsCore' '^app\.revanced\.android\.gms-\d+-signed\.apk$')

# --- Patch ---
$apkPath = (Resolve-Path $Apk).Path
$outApk  = Join-Path $out ('ytmusic-quest-' + [IO.Path]::GetFileNameWithoutExtension($apkPath) + '.apk')
$cliArgs = @('-jar', $cli, 'patch', '-p', $patches, '-b', '--exclusive', '-e', 'GmsCore support')
if ($SpoofStreams) { $cliArgs += @('-e', 'Spoof video streams') }
if ($Force)        { $cliArgs += '-f' }
$cliArgs += @('--keystore', (Join-Path $out 'quest.keystore'), '-t', (Join-Path $out 'tmp'), '--purge', '-o', $outApk, $apkPath)

Write-Host "[patch] $apkPath"
& $java @cliArgs
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $outApk)) { throw 'Patch başarısız.' }
Write-Host "[ok] $outApk"

# --- Install ---
if ($Install) {
    & $adb start-server | Out-Null
    $dev = & $adb devices | Select-String "`tdevice$"
    if (-not $dev) { throw 'Quest bulunamadı. Geliştirici modunu açın, USB ile bağlayın ve gözlükte USB hata ayıklamaya izin verin.' }
    Write-Host '[adb] GmsCore yükleniyor'
    & $adb install -r $gms
    Write-Host '[adb] YouTube Music (patch''li) yükleniyor'
    & $adb install -r $outApk
    & $adb shell monkey -p app.revanced.android.apps.youtube.music -c android.intent.category.LAUNCHER 1 | Out-Null
    Write-Host '[ok] Quest''te Kitaplık > Bilinmeyen Kaynaklar altında "YouTube Music" açıldı.'
}
