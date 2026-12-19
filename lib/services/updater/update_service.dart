import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/platform_helper.dart';
import '../../models/update_manifest.dart';
import 'windows_updater.dart';

enum UpdateStatus {
  idle,
  checking,
  updateAvailable,
  downloading,
  readyToInstall,
  upToDate,
  error,
}

class UpdateProgress {
  final double progress; // 0.0 to 1.0
  final int receivedBytes;
  final int totalBytes;
  final double speedKbps;

  const UpdateProgress({
    this.progress = 0.0,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.speedKbps = 0.0,
  });
}

typedef OnUpdateStatusChanged = void Function(
  UpdateStatus status,
  String? message,
);
typedef OnUpdateProgressChanged = void Function(UpdateProgress progress);

/// GitHub Releases update checks and platform package installation.
class UpdateService {
  UpdateStatus _status = UpdateStatus.idle;
  UpdateManifest? _manifest;
  String? _downloadedFilePath;
  UpdateProgress _progress = const UpdateProgress();

  OnUpdateStatusChanged? onStatusChanged;
  OnUpdateProgressChanged? onProgressChanged;

  UpdateStatus get status => _status;
  UpdateManifest? get manifest => _manifest;
  UpdateProgress get progress => _progress;
  String? get downloadedFilePath => _downloadedFilePath;

  /// Check for updates quietly in the background or on demand.
  Future<UpdateManifest?> checkForUpdates() async {
    if (_status == UpdateStatus.downloading ||
        _status == UpdateStatus.checking ||
        _status == UpdateStatus.readyToInstall)
      return null;
    _setStatus(UpdateStatus.checking);
    _manifest = null;
    try {
      const repo = 'mazx0/stripx3';
      final response = await http
          .get(
            Uri.https('api.github.com', '/repos/$repo/releases/latest'),
            headers: {'User-Agent': 'StripX'},
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200)
        throw HttpException('GitHub HTTP ${response.statusCode}');
      final release =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final tag = release['tag_name'] as String;
      if (!RegExp(r'^v?[0-9]+[.][0-9]+[.][0-9]+$').hasMatch(tag)) {
        throw const FormatException('Invalid release tag');
      }
      UpdatePlatformInfo? asset(String name) {
        final url = 'https://github.com/$repo/releases/download/$tag/$name';
        for (final item in release['assets'] as List) {
          if (item['browser_download_url'] != url) continue;
          final digest = item['digest'] as String? ?? '';
          if (!RegExp(r'^sha256:[a-f0-9]{64}$').hasMatch(digest)) return null;
          return UpdatePlatformInfo(
            url: url,
            sizeBytes: item['size'] as int,
            sha256: digest.substring(7),
            type: p.extension(name).substring(1),
          );
        }
        return null;
      }

      _manifest = UpdateManifest(
        version: tag.replaceFirst('v', ''),
        versionCode: 0,
        releaseDate: release['published_at'] as String,
        mandatory: false,
        releaseNotes: release['body'] as String? ?? '',
        windows: asset('stripx3v-windows.zip'),
        android: asset('app-release.apk'),
      );

      // Determine current version
      String currentVersion = AppConstants.appVersion;
      try {
        final info = await PackageInfo.fromPlatform();
        if (info.version.isNotEmpty) {
          currentVersion = info.version;
        }
      } catch (_) {}

      if (_manifest!.isNewerThan(currentVersion)) {
        if (!(PlatformHelper.isWindows
            ? _manifest!.windows != null
            : PlatformHelper.isAndroid && _manifest!.android != null)) {
          _manifest = null;
          throw const FormatException('No verified package for this platform');
        }
        _setStatus(UpdateStatus.updateAvailable);
        return _manifest;
      } else {
        _setStatus(
          UpdateStatus.upToDate,
          'StripX is up to date ($currentVersion)',
        );
        return null;
      }
    } catch (e) {
      _setStatus(UpdateStatus.error, 'Failed to check for updates: $e');
      return null;
    }
  }

  /// Download the update package for the current platform.
  Future<bool> downloadUpdate() async {
    if (_status == UpdateStatus.downloading ||
        _manifest == null ||
        (!PlatformHelper.isWindows && !PlatformHelper.isAndroid) ||
        ![UpdateStatus.updateAvailable, UpdateStatus.error].contains(_status))
      return false;

    final downloadUrl = PlatformHelper.isWindows
        ? _manifest!.windows?.url
        : _manifest!.android?.url;

    if (downloadUrl == null || downloadUrl.isEmpty) {
      _setStatus(
        UpdateStatus.error,
        'No download URL available for current platform',
      );
      return false;
    }

    _setStatus(UpdateStatus.downloading);
    http.Client? client;
    File? outputFile;
    IOSink? outputSink;

    try {
      final tempDir = await getTemporaryDirectory();
      final uri = Uri.parse(downloadUrl);
      final ext = PlatformHelper.isWindows
          ? p.extension(uri.path).toLowerCase()
          : '.apk';
      if (ext.isEmpty) {
        throw const FormatException('Update URL must include a file extension');
      }
      final safeVersion = _manifest!.version.replaceAll(
        RegExp(r'[^A-Za-z0-9._-]'),
        '_',
      );
      final fileName = 'stripx3v_$safeVersion$ext';
      final file = File(p.join(tempDir.path, fileName));
      outputFile = file;

      final downloadClient = http.Client();
      client = downloadClient;
      final request = http.Request('GET', uri);
      final response = await downloadClient
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        downloadClient.close();
        client = null;
        throw HttpException(
          'Update download returned HTTP ${response.statusCode}',
          uri: uri,
        );
      }

      final totalBytes = response.contentLength ?? 0;
      int receivedBytes = 0;
      final startTime = DateTime.now();

      final sink = file.openWrite();
      outputSink = sink;

      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 60),
      )) {
        sink.add(chunk);
        receivedBytes += chunk.length;

        final elapsedSec =
            DateTime.now().difference(startTime).inMilliseconds / 1000.0;
        final speedKbps = elapsedSec > 0
            ? (receivedBytes / 1024) / elapsedSec
            : 0.0;
        final pct = totalBytes > 0
            ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
            : 0.0;

        _progress = UpdateProgress(
          progress: pct,
          receivedBytes: receivedBytes,
          totalBytes: totalBytes,
          speedKbps: speedKbps,
        );
        onProgressChanged?.call(_progress);
      }

      await sink.flush();
      await sink.close();
      outputSink = null;
      downloadClient.close();
      client = null;

      final info = (PlatformHelper.isWindows
          ? _manifest!.windows
          : _manifest!.android)!;
      if (receivedBytes != info.sizeBytes ||
          (await sha256.bind(file.openRead()).first).toString() !=
              info.sha256) {
        throw const FormatException('Release integrity check failed');
      }
      _downloadedFilePath = file.path;
      _setStatus(UpdateStatus.readyToInstall);
      return true;
    } catch (e) {
      client?.close();
      try {
        await outputSink?.close();
        if (outputFile != null && await outputFile.exists())
          await outputFile.delete();
      } catch (_) {}
      _setStatus(UpdateStatus.error, 'Download failed: $e');
      return false;
    }
  }

  /// Apply update and restart application.
  Future<bool> applyUpdate() async {
    if (_downloadedFilePath == null || _status != UpdateStatus.readyToInstall)
      return false;
    try {
      final file = File(_downloadedFilePath!);
      final info = PlatformHelper.isWindows
          ? _manifest?.windows
          : _manifest?.android;
      if (info == null ||
          await file.length() != info.sizeBytes ||
          (await sha256.bind(file.openRead()).first).toString() !=
              info.sha256) {
        throw const FormatException(
          'Package no longer matches the release. Download again.',
        );
      }
      if (PlatformHelper.isWindows) {
        if (!await WindowsUpdater.applyUpdateAndRestart(file.path))
          throw StateError('Unable to launch Windows updater');
        return true;
      }
      if (PlatformHelper.isAndroid) {
        final result = await OpenFilex.open(
          file.path,
          type: 'application/vnd.android.package-archive',
        );
        if (result.type != ResultType.done) throw StateError(result.message);
        return true;
      }
    } catch (e) {
      _setStatus(UpdateStatus.error, 'Installation failed: $e');
    }
    return false;
  }

  void _setStatus(UpdateStatus status, [String? message]) {
    _status = status;
    onStatusChanged?.call(_status, message);
  }

  void reset() {
    _status = UpdateStatus.idle;
    _progress = const UpdateProgress();
    _downloadedFilePath = null;
    onStatusChanged?.call(_status, null);
  }
}
