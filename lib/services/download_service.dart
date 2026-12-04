import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sound_harbor/models/download_task.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/services/database_service.dart';
import 'package:sound_harbor/sources/source_registry.dart';

/// On-device download manager that writes audio files directly to app-owned
/// Android storage and records metadata in SQLite.
class DownloadService extends ChangeNotifier {
  DownloadService({
    required DatabaseService database,
    required SourceRegistry registry,
    Dio? dio,
  })  : _database = database,
        _registry = registry,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(minutes: 10),
                followRedirects: true,
                maxRedirects: 5,
                headers: const {
                  'User-Agent': 'SoundHarbor-Android/1.0',
                },
              ),
            );

  final DatabaseService _database;
  final SourceRegistry _registry;
  final Dio _dio;

  final Map<String, DownloadTask> _tasks = {};
  final Map<String, CancelToken> _cancelTokens = {};
  final Map<String, Track> _downloadedById = {};
  List<Track> _downloadedList = [];
  bool _initialized = false;

  List<DownloadTask> get tasks => _tasks.values.toList(growable: false);
  List<DownloadTask> get activeTasks =>
      _tasks.values.where((t) => t.isActive).toList(growable: false);
  List<Track> get downloadedTracks => List.unmodifiable(_downloadedList);

  int get totalStorageBytes {
    var sum = 0;
    for (final track in _downloadedList) {
      sum += track.fileSizeBytes ?? 0;
    }
    return sum;
  }

  Future<void> init() async {
    if (_initialized) return;
    await refreshDownloadedTracks();
    _initialized = true;
  }

  Future<void> refreshDownloadedTracks() async {
    final list = await _database.getDownloadedTracks();
    _downloadedList = list;
    _downloadedById
      ..clear()
      ..addEntries(list.map((t) => MapEntry(t.id, t)));
    notifyListeners();
  }

  bool isDownloaded(String trackId) => _downloadedById.containsKey(trackId);

  Track? getDownloadedTrack(String trackId) => _downloadedById[trackId];

  DownloadTask? getTask(String trackId) => _tasks[trackId];

  Future<Directory> _resolveDownloadDirectory() async {
    Directory? baseDir;
    try {
      final externalMusic = await getExternalStorageDirectories(
        type: StorageDirectory.music,
      );
      if (externalMusic != null && externalMusic.isNotEmpty) {
        baseDir = externalMusic.first;
      }
    } catch (_) {
      // Fallback for non-Android or restricted devices
    }

    baseDir ??= await getApplicationDocumentsDirectory();
    final target = Directory(p.join(baseDir.path, 'SoundHarbor'));
    if (!target.existsSync()) {
      await target.create(recursive: true);
    }
    return target;
  }

  /// Enqueues and starts downloading [inputTrack] onto the phone's storage.
  Future<void> enqueueDownload(Track inputTrack) async {
    if (isDownloaded(inputTrack.id)) {
      return;
    }
    if (!inputTrack.isDownloadable) {
      _tasks[inputTrack.id] = DownloadTask(
        track: inputTrack,
        status: DownloadStatus.failed,
        errorMessage: '该音源的创作者未开放下载权限，仅支持在线播放',
      );
      notifyListeners();
      return;
    }
    final existing = _tasks[inputTrack.id];
    if (existing != null && existing.isActive) {
      return;
    }

    final cancelToken = CancelToken();
    _cancelTokens[inputTrack.id] = cancelToken;
    _tasks[inputTrack.id] = DownloadTask(
      track: inputTrack,
      status: DownloadStatus.queued,
    );
    notifyListeners();

    try {
      final resolved = inputTrack.requiresResolve
          ? await _registry.resolvePlayableTrack(inputTrack)
          : inputTrack;

      if (cancelToken.isCancelled) {
        return;
      }

      if (isDownloaded(resolved.id)) {
        _tasks.remove(inputTrack.id);
        notifyListeners();
        return;
      }

      final url = resolved.downloadUrl ?? resolved.streamUrl;
      if (url == null || url.isEmpty) {
        throw StateError('未获取到有效的音频下载地址');
      }

      // If an Archive collection resolved to a specific sub-track ID, transfer
      // the task under the resolved ID cleanly.
      if (resolved.id != inputTrack.id) {
        _tasks.remove(inputTrack.id);
        _cancelTokens.remove(inputTrack.id);
        _cancelTokens[resolved.id] = cancelToken;
      }

      final dir = await _resolveDownloadDirectory();
      final ext = _inferExtension(resolved.format, url);
      final safeBase = sanitizeFileName(
        '${resolved.title} - ${resolved.artist}',
      );
      final shortHash = resolved.id.hashCode.toUnsigned(32).toRadixString(16);
      final finalPath = p.join(dir.path, '${safeBase}_$shortHash.$ext');
      final partPath = '$finalPath.part';

      _tasks[resolved.id] = DownloadTask(
        track: resolved,
        status: DownloadStatus.downloading,
        progress: 0,
        savePath: finalPath,
      );
      notifyListeners();

      await _dio.download(
        url,
        partPath,
        cancelToken: cancelToken,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          final progress = total > 0 ? (received / total).clamp(0.0, 1.0) : -1.0;
          _tasks[resolved.id] = DownloadTask(
            track: resolved,
            status: DownloadStatus.downloading,
            progress: progress,
            receivedBytes: received,
            totalBytes: total > 0 ? total : 0,
            savePath: finalPath,
          );
          notifyListeners();
        },
      );

      final partFile = File(partPath);
      if (!partFile.existsSync()) {
        throw StateError('下载临时文件丢失');
      }
      final finalFile = await partFile.rename(finalPath);
      final fileSize = await finalFile.length();

      final savedTrack = resolved.copyWith(
        localFilePath: finalFile.path,
        fileSizeBytes: fileSize,
        downloadedAt: DateTime.now(),
        format: ext,
      );

      await _database.upsertDownloadedTrack(savedTrack);
      _tasks[resolved.id] = DownloadTask(
        track: savedTrack,
        status: DownloadStatus.completed,
        progress: 1.0,
        receivedBytes: fileSize,
        totalBytes: fileSize,
        savePath: finalFile.path,
      );
      await refreshDownloadedTracks();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        _tasks[inputTrack.id] = DownloadTask(
          track: inputTrack,
          status: DownloadStatus.canceled,
        );
      } else {
        _tasks[inputTrack.id] = DownloadTask(
          track: inputTrack,
          status: DownloadStatus.failed,
          errorMessage: '下载失败: ${e.message ?? e.type.name}',
        );
      }
      notifyListeners();
    } catch (e) {
      _tasks[inputTrack.id] = DownloadTask(
        track: inputTrack,
        status: DownloadStatus.failed,
        errorMessage: '下载失败: $e',
      );
      notifyListeners();
    } finally {
      _cancelTokens.remove(inputTrack.id);
    }
  }

  void cancelDownload(String trackId) {
    final token = _cancelTokens[trackId];
    if (token != null && !token.isCancelled) {
      token.cancel('User canceled');
    }
    final existing = _tasks[trackId];
    if (existing != null) {
      _tasks[trackId] = existing.copyWith(status: DownloadStatus.canceled);
      notifyListeners();
    }
  }

  void dismissTask(String trackId) {
    _tasks.remove(trackId);
    notifyListeners();
  }

  Future<void> deleteDownloadedTrack(Track track) async {
    final path = track.localFilePath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        await file.delete();
      }
    }
    await _database.deleteDownloadedTrack(track.id);
    _tasks.remove(track.id);
    await refreshDownloadedTracks();
  }

  static String sanitizeFileName(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'[\\/:*?"<>|\r\n]+'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return 'sound_harbor_track';
    return cleaned.length > 72 ? cleaned.substring(0, 72).trim() : cleaned;
  }

  static String _inferExtension(String? hint, String url) {
    const allowed = {'mp3', 'm4a', 'ogg', 'flac', 'wav', 'aac'};
    final normalizedHint = hint?.toLowerCase().trim();
    if (normalizedHint != null && allowed.contains(normalizedHint)) {
      return normalizedHint;
    }
    final uri = Uri.tryParse(url);
    final lastSegment = uri?.pathSegments.isNotEmpty == true
        ? uri!.pathSegments.last.toLowerCase()
        : '';
    for (final ext in allowed) {
      if (lastSegment.endsWith('.$ext')) {
        return ext;
      }
    }
    return 'mp3';
  }
}
