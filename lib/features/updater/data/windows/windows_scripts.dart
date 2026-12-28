// Pure Dart. Builds the .cmd helper used by the Windows updater (following
// Neo Online Trading's per-file move + robocopy architecture, extended with
// per-file `.update-old` backups, post-apply verification, and automatic
// rollback for PCs with aggressive antivirus).
import 'package:path/path.dart' as p;

class WindowsScripts {
  const WindowsScripts._();

  static const appSlug = 'cs_admin';

  static const applyScriptName = '${appSlug}_apply_update.cmd';
  static const logName = '${appSlug}_update.log';
  static const preSwapBackupExtension = '.update-old';

  /// Back-to-back lock probes (a few milliseconds each) before falling back to
  /// one-second polling.
  static const int fastExitProbeCount = 3000;
  static const int _slowExitProbeCount = 30;

  /// Back-to-back retries for a staged or backup file whose target is locked.
  static const int _fastMoveRetryCount = 300;
  static const int _slowMoveRetryCount = 15;

  /// Whether a staged file can be swapped into place before the app exits.
  static bool isPreSwapCandidate(String relativePath) {
    final ext = p.windows.extension(relativePath).toLowerCase();
    return ext == '.exe' || ext == '.dll';
  }

  /// Backup path where an installed file is renamed aside before its staged
  /// replacement is moved in. Kept until post-apply verification passes;
  /// restored automatically on rollback, or deleted on success.
  static String preSwapBackupPath(String targetPath, String runId) =>
      '$targetPath.${sanitizeRunId(runId)}$preSwapBackupExtension';

  static String sanitizeRunId(String runId) =>
      runId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  /// Builds the lightweight `.cmd` script that:
  /// 1. Waits for the parent process to release [lockFilePath] (or exit
  ///    [appPid] via `tasklist` when no lock file is supplied).
  /// 2. Pre-checks that all staged (or pre-swapped) files are still present
  ///    before modifying [appDir] (catches antivirus quarantine right after
  ///    extraction or pre-swap).
  /// 3. Backs up each existing target file in place to `.<runId>.update-old`
  ///    (same-folder atomic rename) before moving staged files via `move /Y`
  ///    (with retry and `robocopy` fallback). The app folder itself is never
  ///    renamed, so user files like `csLog.csv` stay intact and open
  ///    Explorer/AV directory handles do not block the update.
  /// 4. Verifies that [appPath], [requiredFiles], and all updated files exist
  ///    after applying. On any failure or missing file, automatically rolls
  ///    back all `.<runId>.update-old` backups and deletes newly added files.
  /// 5. Renames [stagingRoot] aside, relaunches [appPath] FIRST, then cleans
  ///    up backups (only when not failed), staging folder, lock file, and
  ///    itself in the background.
  static String applyFiles({
    required int appPid,
    required String stageDir,
    required String stagingRoot,
    required String appDir,
    required String appPath,
    required String logPath,
    String runId = '0',
    String? lockFilePath,
    bool useSameVolumeMove = false,
    List<String>? stagedRelativePaths,
    Set<String>? existingTargetPaths,
    List<String> requiredFiles = const [],
  }) {
    final cleanStageDir = stripTrailingSeparators(stageDir);
    final cleanStagingRoot = stripTrailingSeparators(stagingRoot);
    final cleanAppDir = stripTrailingSeparators(appDir);
    final safeRunId = sanitizeRunId(runId);
    final cleanupName =
        '${p.windows.basename(cleanStagingRoot)}_cleanup_$safeRunId';
    final cleanupDir = p.windows.join(
      p.windows.dirname(cleanStagingRoot),
      cleanupName,
    );

    final escStage = _escapeBatchLiteral(cleanStageDir);
    final escStagingRoot = _escapeBatchLiteral(cleanStagingRoot);
    final escCleanupName = _escapeBatchLiteral(cleanupName);
    final escCleanupDir = _escapeBatchLiteral(cleanupDir);
    final escAppDir = _escapeBatchLiteral(cleanAppDir);
    final escExePath = _escapeBatchLiteral(appPath);
    final escLogPath = _escapeBatchLiteral(logPath);
    final escLockFile = lockFilePath == null || lockFilePath.isEmpty
        ? ''
        : _escapeBatchLiteral(lockFilePath);

    final normalizedRels = stagedRelativePaths
        ?.map((rel) => rel.replaceAll('/', r'\'))
        .toList();
    final normalizedExisting = existingTargetPaths
        ?.map((rel) => rel.replaceAll('/', r'\').toLowerCase())
        .toSet();
    final normalizedRequired = requiredFiles
        .map((rel) => rel.replaceAll('/', r'\'))
        .toList();

    final lines = <String>[
      '@echo off',
      'setlocal EnableExtensions DisableDelayedExpansion',
      r'set "SYS=%SystemRoot%\System32"',
      r'"%SYS%\chcp.com" 65001 >nul 2>&1',
      'set "PARENT_PID=$appPid"',
      'set "STAGE_DIR=$escStage"',
      'set "STAGING_ROOT=$escStagingRoot"',
      'set "CLEANUP_NAME=$escCleanupName"',
      'set "CLEANUP_DIR=$escCleanupDir"',
      'set "APP_DIR=$escAppDir"',
      'set "EXE_PATH=$escExePath"',
      'set "LOG_PATH=$escLogPath"',
      'set "RB_FAILED=0"',
      if (escLockFile.isNotEmpty) 'set "LOCK_FILE=$escLockFile"',
      '',
      'set "LOG_MSG==== Update started (parent PID=%PARENT_PID%) ==="',
      'call :log',
      'set "LOG_MSG=Stage: %STAGE_DIR%"',
      'call :log',
      'set "LOG_MSG=Target: %APP_DIR%"',
      'call :log',
      '',
    ];

    // 1. Wait for parent exit.
    if (escLockFile.isNotEmpty) {
      lines.addAll([
        'set /a WAIT_TRIES=0',
        ':wait_lock',
        'if not exist "%LOCK_FILE%" goto :parent_exited',
        '2>nul (>>"%LOCK_FILE%" call ) && goto :parent_exited',
        'set /a WAIT_TRIES+=1',
        'if %WAIT_TRIES% LEQ $fastExitProbeCount goto :wait_lock',
        'if %WAIT_TRIES% GEQ ${fastExitProbeCount + _slowExitProbeCount} goto :parent_exited',
        r'"%SYS%\ping.exe" -n 2 127.0.0.1 >nul 2>&1',
        'goto :wait_lock',
        ':parent_exited',
        'set "LOG_MSG=Parent exit detected after %WAIT_TRIES% lock probes."',
        'call :log',
        '',
      ]);
    } else {
      lines.addAll(const [
        'set /a WAIT_TRIES=0',
        ':wait_pid',
        r'"%SYS%\tasklist.exe" /FI "PID eq %PARENT_PID%" /FO CSV /NH 2>nul | "%SYS%\findstr.exe" /C:"\"%PARENT_PID%\"" >nul 2>&1',
        'if errorlevel 1 goto :parent_exited',
        'set /a WAIT_TRIES+=1',
        'if %WAIT_TRIES% GEQ 30 goto :parent_exited',
        r'"%SYS%\ping.exe" -n 2 127.0.0.1 >nul 2>&1',
        'goto :wait_pid',
        ':parent_exited',
        'set "LOG_MSG=Parent exit detected after %WAIT_TRIES% pid checks."',
        'call :log',
        '',
      ]);
    }

    lines.addAll(const [
      'if exist "%STAGE_DIR%" goto :stage_exists',
      'set "LOG_MSG=ERROR: Staging directory not found: %STAGE_DIR%"',
      'call :log',
      'goto :rollback',
      ':stage_exists',
      '',
    ]);

    // 2. Pre-check staging completeness (catches AV quarantine before apply).
    if (normalizedRels != null && normalizedRels.isNotEmpty) {
      for (final rel in normalizedRels) {
        final escRel = _escapeBatchLiteral(rel);
        final escBakRel = _escapeBatchLiteral(preSwapBackupPath(rel, runId));
        final canPreSwap = useSameVolumeMove && isPreSwapCandidate(rel);
        if (!canPreSwap) {
          lines.add('set "CHK_FILE=%STAGE_DIR%\\$escRel"');
          lines.add('call :check_stage_file');
          lines.add('if errorlevel 1 goto :rollback');
        } else {
          final existed =
              normalizedExisting == null ||
              normalizedExisting.contains(rel.toLowerCase());
          lines.add('set "CHK_SRC=%STAGE_DIR%\\$escRel"');
          lines.add('set "CHK_DST=%APP_DIR%\\$escRel"');
          if (existed) {
            lines.add('set "CHK_BAK=%APP_DIR%\\$escBakRel"');
            lines.add('call :check_preswap_existing');
          } else {
            lines.add('call :check_preswap_new');
          }
          lines.add('if errorlevel 1 goto :rollback');
        }
      }
      lines.add('');
    }

    // 3. Apply staged files (backing up each existing file to .update-old).
    final canUseMove = useSameVolumeMove && normalizedRels != null;
    if (canUseMove && normalizedRels.isEmpty) {
      lines.addAll(const [
        'set "LOG_MSG=No changed files to apply."',
        'call :log',
        'goto :verify',
        '',
      ]);
    } else if (canUseMove) {
      final targetDirs = <String>{};
      for (final rel in normalizedRels) {
        final dir = p.windows.dirname(rel);
        if (dir.isNotEmpty && dir != '.') {
          targetDirs.add(dir);
        }
      }
      final sortedDirs = targetDirs.toList()..sort();
      for (final dir in sortedDirs) {
        final escDir = _escapeBatchLiteral(dir);
        lines.add(
          'if not exist "%APP_DIR%\\$escDir" mkdir "%APP_DIR%\\$escDir" >nul 2>&1',
        );
      }
      lines.add('set "MOVE_FAILED=0"');
      lines.add('set /a MOVE_RETRIES=0');
      lines.add('set /a MOVE_PRESWAPPED=0');
      for (final rel in normalizedRels) {
        final escRel = _escapeBatchLiteral(rel);
        final escBakRel = _escapeBatchLiteral(preSwapBackupPath(rel, runId));
        lines.add('set "MF_SRC=%STAGE_DIR%\\$escRel"');
        lines.add('set "MF_DST=%APP_DIR%\\$escRel"');
        lines.add('set "MF_BAK=%APP_DIR%\\$escBakRel"');
        lines.add('call :move_file');
        lines.add('if errorlevel 1 set "MOVE_FAILED=1"');
      }
      lines.addAll([
        'set "LOG_MSG=Applied ${normalizedRels.length} staged files: %MOVE_PRESWAPPED% swapped before exit, %MOVE_RETRIES% retries."',
        'call :log',
        'if "%MOVE_FAILED%"=="0" goto :verify',
        'set "LOG_MSG=Atomic move had remaining files; falling back to robocopy."',
        'call :log',
        'goto :run_robocopy',
        '',
      ]);
    }

    // Cross-volume path (or safety fallback from same-volume move).
    // Back up any remaining existing target files before robocopy overwrites them.
    lines.add(':run_robocopy');
    if (normalizedRels != null && normalizedRels.isNotEmpty) {
      lines.add('set "BK_FAILED=0"');
      for (final rel in normalizedRels) {
        final escRel = _escapeBatchLiteral(rel);
        final escBakRel = _escapeBatchLiteral(preSwapBackupPath(rel, runId));
        lines.add('set "MF_SRC=%STAGE_DIR%\\$escRel"');
        lines.add('set "MF_DST=%APP_DIR%\\$escRel"');
        lines.add('set "MF_BAK=%APP_DIR%\\$escBakRel"');
        lines.add('call :backup_before_copy');
        lines.add('if errorlevel 1 set "BK_FAILED=1"');
      }
      lines.add('if not "%BK_FAILED%"=="0" goto :rollback');
    }
    lines.addAll(const [
      r'"%SYS%\robocopy.exe" "%STAGE_DIR%" "%APP_DIR%" /E /IS /IT /R:15 /W:1 /NFL /NDL /NP >nul 2>&1',
      'set "ROBO_CODE=%ERRORLEVEL%"',
      'set "LOG_MSG=robocopy exit code: %ROBO_CODE%"',
      'call :log',
      'if %ROBO_CODE% GEQ 8 goto :robo_failed',
      'goto :verify',
      ':robo_failed',
      'set "LOG_MSG=ERROR: robocopy failed with exit code %ROBO_CODE%"',
      'call :log',
      'goto :rollback',
      '',
    ]);

    // 4. Post-apply integrity verification (catches AV quarantine on write).
    final verifyPaths = <String>{};
    lines.add(':verify');
    lines.add('set "CHK_FILE=%EXE_PATH%"');
    lines.add('call :check_installed_file');
    lines.add('if errorlevel 1 goto :rollback');
    verifyPaths.add(p.windows.basename(appPath).toLowerCase());

    for (final req in normalizedRequired) {
      if (!verifyPaths.add(req.toLowerCase())) continue;
      final escReq = _escapeBatchLiteral(req);
      lines.add('set "CHK_FILE=%APP_DIR%\\$escReq"');
      lines.add('call :check_installed_file');
      lines.add('if errorlevel 1 goto :rollback');
    }
    if (normalizedRels != null) {
      for (final rel in normalizedRels) {
        if (!verifyPaths.add(rel.toLowerCase())) continue;
        final escRel = _escapeBatchLiteral(rel);
        lines.add('set "CHK_FILE=%APP_DIR%\\$escRel"');
        lines.add('call :check_installed_file');
        lines.add('if errorlevel 1 goto :rollback');
      }
    }
    lines.addAll(const [
      'set "LOG_MSG=Update files applied and verified successfully."',
      'call :log',
      'goto :finish',
      '',
    ]);

    // 5. Automatic rollback: restore every .update-old backup and remove
    //    newly added files that did not exist before the update.
    lines.addAll(const [
      ':rollback',
      'set "LOG_MSG=Rolling back update to previous version..."',
      'call :log',
      'set "RB_FAILED=0"',
    ]);
    if (normalizedRels != null) {
      for (final rel in normalizedRels) {
        final escRel = _escapeBatchLiteral(rel);
        final escBakRel = _escapeBatchLiteral(preSwapBackupPath(rel, runId));
        final isNewFile =
            normalizedExisting != null &&
            !normalizedExisting.contains(rel.toLowerCase());
        lines.add('set "RB_DST=%APP_DIR%\\$escRel"');
        lines.add('set "RB_BAK=%APP_DIR%\\$escBakRel"');
        if (isNewFile) {
          lines.add(
            'if not exist "%RB_BAK%" if exist "%RB_DST%" del /f /q "%RB_DST%" >nul 2>&1',
          );
        }
        lines.add('call :restore_file');
        lines.add('if errorlevel 1 set "RB_FAILED=1"');
      }
    }
    lines.addAll(const [
      'if "%RB_FAILED%"=="0" set "LOG_MSG=Previous version restored."',
      'if not "%RB_FAILED%"=="0" set "LOG_MSG=ERROR: Rollback finished with errors."',
      'call :log',
      '',
    ]);

    // 6. Isolate staging folder, relaunch app FIRST, then clean up in background.
    final backupRelsToClean = normalizedRels
        ?.map((rel) => preSwapBackupPath(rel, runId))
        .toList();
    lines.addAll([
      ':finish',
      'if exist "%STAGING_ROOT%" ren "%STAGING_ROOT%" "%CLEANUP_NAME%" >nul 2>&1',
      'if not exist "%EXE_PATH%" goto :missing_exe',
      'set "LOG_MSG=Relaunching: %EXE_PATH%"',
      'call :log',
      'start "" /D "%APP_DIR%" "%EXE_PATH%"',
      'goto :cleanup',
      ':missing_exe',
      'set "LOG_MSG=ERROR: Executable not found for relaunch: %EXE_PATH%"',
      'call :log',
      ':cleanup',
      if (backupRelsToClean != null && backupRelsToClean.isNotEmpty) ...[
        'if not "%RB_FAILED%"=="0" goto :cleanup_staging',
        for (final backupRel in backupRelsToClean)
          'if exist "%APP_DIR%\\${_escapeBatchLiteral(backupRel)}" '
              'del /f /q "%APP_DIR%\\${_escapeBatchLiteral(backupRel)}" >nul 2>&1',
      ],
      ':cleanup_staging',
      'if exist "%CLEANUP_DIR%" rd /s /q "%CLEANUP_DIR%" >nul 2>&1',
      'if exist "%STAGING_ROOT%" rd /s /q "%STAGING_ROOT%" >nul 2>&1',
      'if defined LOCK_FILE if exist "%LOCK_FILE%" del /f /q "%LOCK_FILE%" >nul 2>&1',
      'set "LOG_MSG==== Update finished ==="',
      'call :log',
      'endlocal & (goto) 2>nul & del /f /q "%~f0" >nul 2>&1',
      '',
    ]);

    // Subroutines -------------------------------------------------------------
    lines.addAll(const [
      ':check_stage_file',
      'if exist "%CHK_FILE%" exit /b 0',
      'set "LOG_MSG=ERROR: Staged file missing (possibly quarantined): %CHK_FILE%"',
      'call :log',
      'exit /b 1',
      '',
      ':check_preswap_existing',
      'if exist "%CHK_SRC%" exit /b 0',
      'if exist "%CHK_BAK%" if exist "%CHK_DST%" exit /b 0',
      'set "LOG_MSG=ERROR: Staged or pre-swapped file missing: %CHK_DST%"',
      'call :log',
      'exit /b 1',
      '',
      ':check_preswap_new',
      'if exist "%CHK_SRC%" exit /b 0',
      'if exist "%CHK_DST%" exit /b 0',
      'set "LOG_MSG=ERROR: Staged or pre-swapped file missing: %CHK_DST%"',
      'call :log',
      'exit /b 1',
      '',
      ':check_installed_file',
      'if exist "%CHK_FILE%" exit /b 0',
      'set "LOG_MSG=ERROR: Post-update verification failed; missing %CHK_FILE%"',
      'call :log',
      'exit /b 1',
      '',
    ]);

    lines.addAll([
      ':backup_before_copy',
      'if not exist "%MF_SRC%" exit /b 0',
      'if not exist "%MF_DST%" exit /b 0',
      'if exist "%MF_BAK%" exit /b 0',
      'goto :backup_existing',
      '',
      ':move_file',
      'if exist "%MF_SRC%" goto :move_file_now',
      'set /a MOVE_PRESWAPPED+=1',
      'exit /b 0',
      ':move_file_now',
      'if not exist "%MF_DST%" goto :move_file_place',
      'if exist "%MF_BAK%" goto :move_file_place',
      'call :backup_existing',
      'if errorlevel 1 exit /b 1',
      ':move_file_place',
      'move /Y "%MF_SRC%" "%MF_DST%" >nul 2>&1',
      'if not errorlevel 1 exit /b 0',
      r'"%SYS%\attrib.exe" -r "%MF_DST%" >nul 2>&1',
      'set /a MF_TRY=0',
      ':move_file_retry',
      'set /a MF_TRY+=1',
      'set /a MOVE_RETRIES+=1',
      'if %MF_TRY% LEQ $_fastMoveRetryCount goto :move_file_attempt',
      r'"%SYS%\ping.exe" -n 2 127.0.0.1 >nul 2>&1',
      ':move_file_attempt',
      'move /Y "%MF_SRC%" "%MF_DST%" >nul 2>&1',
      'if not errorlevel 1 exit /b 0',
      'if %MF_TRY% LSS ${_fastMoveRetryCount + _slowMoveRetryCount} goto :move_file_retry',
      'exit /b 1',
      '',
      ':backup_existing',
      'move /Y "%MF_DST%" "%MF_BAK%" >nul 2>&1',
      'if not errorlevel 1 exit /b 0',
      r'"%SYS%\attrib.exe" -r "%MF_DST%" >nul 2>&1',
      'set /a BK_TRY=0',
      ':backup_existing_retry',
      'set /a BK_TRY+=1',
      'set /a MOVE_RETRIES+=1',
      'if %BK_TRY% LEQ $_fastMoveRetryCount goto :backup_existing_attempt',
      r'"%SYS%\ping.exe" -n 2 127.0.0.1 >nul 2>&1',
      ':backup_existing_attempt',
      'move /Y "%MF_DST%" "%MF_BAK%" >nul 2>&1',
      'if not errorlevel 1 exit /b 0',
      'if %BK_TRY% LSS ${_fastMoveRetryCount + _slowMoveRetryCount} goto :backup_existing_retry',
      'set "LOG_MSG=ERROR: Could not back up %MF_DST% before update."',
      'call :log',
      'exit /b 1',
      '',
      ':restore_file',
      'if not exist "%RB_BAK%" exit /b 0',
      r'if exist "%RB_DST%" "%SYS%\attrib.exe" -r "%RB_DST%" >nul 2>&1',
      'if exist "%RB_DST%" del /f /q "%RB_DST%" >nul 2>&1',
      'move /Y "%RB_BAK%" "%RB_DST%" >nul 2>&1',
      'if not errorlevel 1 exit /b 0',
      'set /a RB_TRY=0',
      ':restore_file_retry',
      'set /a RB_TRY+=1',
      'if %RB_TRY% LEQ $_fastMoveRetryCount goto :restore_file_attempt',
      r'"%SYS%\ping.exe" -n 2 127.0.0.1 >nul 2>&1',
      ':restore_file_attempt',
      'if exist "%RB_DST%" del /f /q "%RB_DST%" >nul 2>&1',
      'move /Y "%RB_BAK%" "%RB_DST%" >nul 2>&1',
      'if not errorlevel 1 exit /b 0',
      'if %RB_TRY% LSS ${_fastMoveRetryCount + _slowMoveRetryCount} goto :restore_file_retry',
      'set "LOG_MSG=ERROR: Could not restore %RB_DST% from backup."',
      'call :log',
      'exit /b 1',
      '',
    ]);

    lines.addAll(const [
      ':log',
      'setlocal EnableDelayedExpansion',
      '>>"!LOG_PATH!" echo [!DATE! !TIME!] !LOG_MSG!',
      'endlocal',
      'goto :eof',
    ]);

    return '${lines.join('\r\n')}\r\n';
  }

  /// Waits for the app to close, runs an installer, then relaunches the app.
  /// Throws [FormatException] when [arguments] has characters that cmd.exe
  /// would interpret: they come from the appcast, which is not signed.
  static String runInstaller({
    required String installerPath,
    required String arguments,
    required String appPath,
    required int appPid,
    required String logPath,
  }) {
    if (!RegExp(r'^[A-Za-z0-9 _.,:;=/\\"+\-]*$').hasMatch(arguments)) {
      throw const FormatException('unsupported installer arguments');
    }
    final appDir = stripTrailingSeparators(p.windows.dirname(appPath));
    return _script([
      '@echo off',
      'setlocal EnableExtensions DisableDelayedExpansion',
      r'set "SYS=%SystemRoot%\System32"',
      r'"%SYS%\chcp.com" 65001 >nul 2>&1',
      'set "APP=${_escapeBatchLiteral(appPath)}"',
      'set "APP_DIR=${_escapeBatchLiteral(appDir)}"',
      'set "LOG_PATH=${_escapeBatchLiteral(logPath)}"',
      'set "LOG_MSG=waiting for the app to close"',
      'call :log',
      'set /a TRIES=0',
      ':wait_app',
      '"%SYS%\\tasklist.exe" /FI "PID eq $appPid" /FO CSV /NH 2>nul | '
          '"%SYS%\\findstr.exe" /C:"\\"$appPid\\"" >nul 2>&1',
      'if errorlevel 1 goto :app_closed',
      'set /a TRIES+=1',
      'if %TRIES% GEQ 60 goto :app_closed',
      r'"%SYS%\ping.exe" -n 2 127.0.0.1 >nul 2>&1',
      'goto :wait_app',
      ':app_closed',
      'set "LOG_MSG=running installer"',
      'call :log',
      'start "" /wait "${_escapeBatchLiteral(installerPath)}" $arguments',
      'set "LOG_MSG=installer exited with %ERRORLEVEL%."',
      'call :log',
      'if not exist "%APP%" goto :no_app',
      'start "" /D "%APP_DIR%" "%APP%"',
      'set "LOG_MSG=app relaunched"',
      'call :log',
      'endlocal & (goto) 2>nul & del /f /q "%~f0" >nul 2>&1',
      ':no_app',
      'set "LOG_MSG=app not found, not relaunched"',
      'call :log',
      'endlocal & (goto) 2>nul & del /f /q "%~f0" >nul 2>&1',
      '',
      ':log',
      'setlocal EnableDelayedExpansion',
      '>>"!LOG_PATH!" echo [!DATE! !TIME!] !LOG_MSG!',
      'endlocal',
      'goto :eof',
    ]);
  }

  static String stripTrailingSeparators(String path) {
    var result = path;
    while (result.length > 3 &&
        (result.endsWith(r'\') || result.endsWith('/'))) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  static String _script(List<String> lines) => '${lines.join('\r\n')}\r\n';

  static String _escapeBatchLiteral(String value) => value
      .replaceAll('\r', '')
      .replaceAll('\n', '')
      .replaceAll('"', '')
      .replaceAll('%', '%%');
}
