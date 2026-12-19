import 'dart:io';

import 'package:path/path.dart' as p;

/// Applies portable Windows updates after the running process exits.
class WindowsUpdater {
  WindowsUpdater._();

  static Future<bool> applyUpdateAndRestart(String downloadedFilePath) async {
    if (!Platform.isWindows) return false;

    try {
      final executable = Platform.resolvedExecutable;
      final extension = p.extension(downloadedFilePath).toLowerCase();
      final scriptPath = p.join(
        Directory.systemTemp.path,
        'stripx_update_${DateTime.now().millisecondsSinceEpoch}.${extension == '.zip' ? 'ps1' : 'bat'}',
      );

      if (extension == '.zip') {
        // CI's portable archive contains the Release folder contents at its root.
        // Expand over the current app directory only after Windows releases its file locks.
        await File(scriptPath).writeAsString(r'''
param([string]$ArchivePath, [string]$ExecutablePath, [int]$ProcessId)
$ErrorActionPreference = 'Stop'
try {
  while (Get-Process -Id $ProcessId -ErrorAction SilentlyContinue) {
    Start-Sleep -Milliseconds 400
  }
  $destination = Split-Path -Parent $ExecutablePath
  Expand-Archive -LiteralPath $ArchivePath -DestinationPath $destination -Force
  Start-Process -FilePath $ExecutablePath
  Remove-Item -LiteralPath $ArchivePath -Force -ErrorAction SilentlyContinue
} finally {
  Remove-Item -LiteralPath $MyInvocation.MyCommand.Path -Force -ErrorAction SilentlyContinue
}
''');
        await Process.start(
          'powershell.exe',
          [
            '-NoProfile',
            '-NonInteractive',
            '-ExecutionPolicy',
            'Bypass',
            '-File',
            scriptPath,
            downloadedFilePath,
            executable,
            pid.toString(),
          ],
          mode: ProcessStartMode.detached,
        );
      } else {
        final isPortableExe = extension == '.exe' && !p.basename(downloadedFilePath).toLowerCase().contains('setup');
        final script = isPortableExe
            ? '''@echo off
setlocal
:WAIT_LOOP
tasklist /fi "imagename eq ${p.basename(executable)}" | find /i "${p.basename(executable)}" > nul
if %ERRORLEVEL% == 0 ( timeout /t 1 /nobreak > nul & goto WAIT_LOOP )
copy /Y "$downloadedFilePath" "$executable" > nul
if %ERRORLEVEL% NEQ 0 exit /b 1
start "" "$executable"
del "$downloadedFilePath" > nul 2>&1
(goto) 2>nul & del "%~f0"
'''
            : '''@echo off
start "" "$downloadedFilePath"
(goto) 2>nul & del "%~f0"
''';
        await File(scriptPath).writeAsString(script);
        await Process.start('cmd.exe', ['/c', scriptPath], mode: ProcessStartMode.detached);
      }

      exit(0);
    } catch (_) {
      return false;
    }
  }
}
