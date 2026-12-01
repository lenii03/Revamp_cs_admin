// Pure Dart. PowerShell scripts used by the Windows updater.
//
// Keep every script ASCII only: PowerShell 5.1 reads BOM-less .ps1 files as
// ANSI. Variables are case-insensitive in PowerShell, so $pointX / $pointY are
// deliberately named differently from the parameters $X / $Y.
import 'dart:convert';

class WindowsScripts {
  const WindowsScripts._();

  static const appSlug = 'cs_admin';

  static const applyScriptName = '${appSlug}_apply_update.ps1';
  static const applyConfigName = '${appSlug}_apply_update.json';
  static const verifyScriptName = '${appSlug}_verify_signature.ps1';

  /// Verifies a SHA-256 ECDSA P-256 signature with .NET (CNG).
  /// Arguments: -Path file -X base64 -Y base64 -Signature base64(r||s).
  /// Prints VALID or INVALID.
  static const verifySignature = r'''
param([string]$Path, [string]$X, [string]$Y, [string]$Signature)
$ErrorActionPreference = 'Stop'
[byte[]]$pointX = [Convert]::FromBase64String($X)
[byte[]]$pointY = [Convert]::FromBase64String($Y)
[byte[]]$blob = New-Object byte[] 72
[Array]::Copy([BitConverter]::GetBytes([uint32]0x31534345), 0, $blob, 0, 4)
[Array]::Copy([BitConverter]::GetBytes([uint32]32), 0, $blob, 4, 4)
[Array]::Copy($pointX, 0, $blob, 8, 32)
[Array]::Copy($pointY, 0, $blob, 40, 32)
$key = [System.Security.Cryptography.CngKey]::Import($blob, [System.Security.Cryptography.CngKeyBlobFormat]::EccPublicBlob)
$ecdsa = New-Object System.Security.Cryptography.ECDsaCng($key)
$sha = [System.Security.Cryptography.SHA256]::Create()
$stream = [System.IO.File]::OpenRead($Path)
try { $hash = $sha.ComputeHash($stream) } finally { $stream.Dispose() }
if ($ecdsa.VerifyHash($hash, [Convert]::FromBase64String($Signature))) { 'VALID' } else { 'INVALID' }
''';

  /// Waits for the app to close, replaces the app folder from the zip (or
  /// runs an installer), then relaunches the app. Reads its parameters from
  /// [applyConfigName] next to the script. Logs to %TEMP%\<app_slug>_update.log.
  ///
  /// Files named in `keepFiles` (csLog.csv) are copied from the old folder
  /// into the new one before the swap, so the CS log is not lost.
  ///
  /// Folders are swapped with [System.IO.Directory]::Move only: an atomic
  /// rename that either fully works or throws. Move-Item must not be used
  /// here: in PowerShell 5.1, when a file is still locked (the closing app,
  /// an antivirus scan) it silently falls back to a partial copy + delete,
  /// leaving the old exe without flutter_windows.dll and the new version
  /// nested inside the old folder.
  static const applyUpdate = r'''
$ProgressPreference = 'SilentlyContinue'
$ErrorActionPreference = 'Stop'
$log = Join-Path $env:TEMP 'cs_admin_update.log'
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'cs_admin_apply_update.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$Installer = [string]$config.installer
$Arguments = [string]$config.arguments
$App = [string]$config.app
$AppPid = [int]$config.appPid
$KeepFiles = @($config.keepFiles | Where-Object { $_ })
function Write-Log([string]$message) {
    Add-Content -Path $log -Value ("{0} {1}" -f (Get-Date -Format s), $message)
}
function Get-AppProcesses {
    Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path -eq $App }
}
function Move-Folder([string]$From, [string]$To) {
    # Atomic rename, retried while files are briefly locked.
    $deadline = (Get-Date).AddSeconds(90)
    while ($true) {
        try { [System.IO.Directory]::Move($From, $To); return }
        catch {
            if ((Get-Date) -gt $deadline) { throw }
            Write-Log ("folder busy, retrying: {0}" -f $_.Exception.Message)
            Start-Sleep -Seconds 2
        }
    }
}
function Test-AppFolder([string]$Dir, [string]$ExeName) {
    foreach ($name in @($ExeName, 'flutter_windows.dll', 'data\app.so')) {
        if (-not (Test-Path -LiteralPath (Join-Path $Dir $name))) { return $false }
    }
    return $true
}
function Install-Package {
    $appDir = Split-Path $App
    $exeName = Split-Path $App -Leaf
    $staging = "$appDir.update"
    $backup = "$appDir.previous"
    if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($Installer, $staging)
    $root = $staging
    if (-not (Test-Path -LiteralPath (Join-Path $root $exeName))) {
        $inner = Get-ChildItem -LiteralPath $staging -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName $exeName) } | Select-Object -First 1
        if (-not $inner) { throw 'update package does not contain the app' }
        $root = $inner.FullName
    }
    if (-not (Test-AppFolder $root $exeName)) { throw 'update package is incomplete' }
    foreach ($keep in $KeepFiles) {
        $oldFile = Join-Path $appDir $keep
        if (Test-Path -LiteralPath $oldFile) {
            Copy-Item -LiteralPath $oldFile -Destination (Join-Path $root $keep) -Force
            Write-Log ("kept {0}" -f $keep)
        }
    }
    if (Test-Path -LiteralPath $backup) { Remove-Item -LiteralPath $backup -Recurse -Force }
    Move-Folder $appDir $backup
    try { Move-Folder $root $appDir }
    catch { Move-Folder $backup $appDir; throw }
    if (-not (Test-AppFolder $appDir $exeName)) {
        if (Test-Path -LiteralPath "$appDir.failed") { Remove-Item -LiteralPath "$appDir.failed" -Recurse -Force }
        Move-Folder $appDir "$appDir.failed"
        Move-Folder $backup $appDir
        throw 'installed folder is incomplete, previous version restored'
    }
    Remove-Item -LiteralPath $backup -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue }
}
try {
    Write-Log 'waiting for the app to close'
    try { Wait-Process -Id $AppPid -Timeout 60 -ErrorAction Stop } catch {}
    $deadline = (Get-Date).AddSeconds(30)
    while ((Get-Date) -lt $deadline -and (Get-AppProcesses)) { Start-Sleep -Milliseconds 500 }
    Get-AppProcesses | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500
    if ($Installer -like '*.zip') {
        Write-Log 'unpacking update package'
        Install-Package
        Write-Log 'update package installed'
    } else {
        Write-Log 'running installer'
        if ($Arguments) { $process = Start-Process -FilePath $Installer -ArgumentList $Arguments -PassThru -Wait }
        else { $process = Start-Process -FilePath $Installer -PassThru -Wait }
        Write-Log ("installer exited with {0}" -f $process.ExitCode)
    }
} catch {
    Write-Log ("update failed: {0}" -f $_.Exception.Message)
}
if (Test-Path $App) {
    Start-Process -FilePath $App -WorkingDirectory (Split-Path $App)
    Write-Log 'app relaunched'
}
''';

  /// PowerShell command that starts [scriptPath] hidden through
  /// Start-Process and prints the new process id.
  ///
  /// Do not use ProcessStartMode.detached for powershell.exe: the child dies
  /// immediately and the helper never runs.
  static String relayCommand(String scriptPath) {
    final path = scriptPath.replaceAll("'", "''");
    return "\$ErrorActionPreference = 'Stop'; "
        "\$ProgressPreference = 'SilentlyContinue'; "
        "\$p = Start-Process -FilePath 'powershell.exe' "
        "-ArgumentList '-NoProfile -NonInteractive -ExecutionPolicy Bypass "
        "-WindowStyle Hidden -File \"$path\"' "
        "-WorkingDirectory (Split-Path -LiteralPath '$path') "
        '-WindowStyle Hidden -PassThru; '
        r'[Console]::Out.Write($p.Id)';
  }

  /// UTF-16LE base64, for `powershell.exe -EncodedCommand`.
  static String encodeCommand(String command) {
    final bytes = <int>[];
    for (final unit in command.codeUnits) {
      bytes
        ..add(unit & 0xff)
        ..add(unit >> 8);
    }
    return base64Encode(bytes);
  }
}
