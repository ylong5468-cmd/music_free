import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/services/database_service.dart';
import 'package:sound_harbor/sources/source_registry.dart';

enum PlaybackRepeatMode {
  off,
  all,
  one,
}

/// Manages local & streaming playback via `just_audio` + `just_audio_background`,
/// queue ordering, shuffle/repeat, and offline-first playback resolution.
class PlayerService extends ChangeNotifier {
  PlayerService({
    required DatabaseService database,
    required SourceRegistry registry,
  })  : _database = database,
        _registry = registry {
    _subscriptions.add(
      _player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed &&
            !_isLoadingTrack) {
          unawaited(_handleTrackCompleted());
        }
        notifyListeners();
      }),
    );
    _subscriptions.add(
      _player.durationStream.listen((_) => notifyListeners()),
    );
    _subscriptions.add(
      _player.speedStream.listen((_) => notifyListeners()),
    );
  }

  final DatabaseService _database;
  final SourceRegistry _registry;
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final Random _random = Random();

  final List<Track> _queue = [];
  int _currentIndex = -1;
  bool _isLoadingTrack = false;
  int _loadRequest = 0;
  bool _shuffle = false;
  PlaybackRepeatMode _repeatMode = PlaybackRepeatMode.all;
  String? _errorMessage;

  AudioPlayer get audioPlayer => _player;
  List<Track> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  Track? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;
  bool get isPlaying => _player.playing;
  bool get isLoadingTrack => _isLoadingTrack;
  bool get isBuffering =>
      _isLoadingTrack ||
      _player.processingState == ProcessingState.loading ||
      _player.processingState == ProcessingState.buffering;
  bool get shuffle => _shuffle;
  PlaybackRepeatMode get repeatMode => _repeatMode;
  double get speed => _player.speed;
  String? get errorMessage => _errorMessage;

  Duration get position => _player.position;
  Duration get duration =>
      _player.duration ??
      (currentTrack?.durationMs != null
          ? Duration(milliseconds: currentTrack!.durationMs!)
          : Duration.zero);

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  Future<void> playTrack(Track track, {List<Track>? contextQueue}) async {
    if (contextQueue != null && contextQueue.isNotEmpty) {
      _queue
        ..clear()
        ..addAll(contextQueue);
      final idx = _queue.indexWhere((t) => t.id == track.id);
      _currentIndex = idx >= 0 ? idx : 0;
    } else {
      final existingIdx = _queue.indexWhere((t) => t.id == track.id);
      if (existingIdx >= 0) {
        _currentIndex = existingIdx;
      } else {
        _queue.add(track);
        _currentIndex = _queue.length - 1;
      }
    }
    await _loadAndPlayIndex(_currentIndex);
  }

  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async {
    if (tracks.isEmpty) return;
    _queue
      ..clear()
      ..addAll(tracks);
    _currentIndex = startIndex.clamp(0, _queue.length - 1);
    await _loadAndPlayIndex(_currentIndex);
  }

  void addToQueue(Track track) {
    if (_queue.any((t) => t.id == track.id)) {
      return;
    }
    _queue.add(track);
    notifyListeners();
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= _queue.length) return;
    final removingCurrent = index == _currentIndex;
    _queue.removeAt(index);

    if (_queue.isEmpty) {
      _currentIndex = -1;
      _loadRequest++;
      _isLoadingTrack = false;
      _errorMessage = null;
      await _player.stop();
      notifyListeners();
      return;
    }

    if (removingCurrent) {
      _currentIndex = index.clamp(0, _queue.length - 1);
      await _loadAndPlayIndex(_currentIndex);
    } else if (index < _currentIndex) {
      _currentIndex--;
      notifyListeners();
    } else {
      notifyListeners();
    }
  }

  Future<void> playAt(int index) async {
    if (index < 0 || index >= _queue.length) return;
    _currentIndex = index;
    await _loadAndPlayIndex(index);
  }

  Future<void> togglePlayPause() async {
    if (currentTrack == null || _isLoadingTrack) return;
    if (_errorMessage != null) {
      await _loadAndPlayIndex(_currentIndex);
      return;
    }
    if (_player.playing) {
      await _player.pause();
    } else {
      final request = _loadRequest;
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      if (request == _loadRequest) {
        unawaited(_playLoadedTrack(request));
      }
    }
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
    notifyListeners();
  }

  Future<void> skipNext() async {
    if (_queue.isEmpty) return;
    if (_shuffle && _queue.length > 1) {
      var nextIdx = _random.nextInt(_queue.length);
      if (nextIdx == _currentIndex) {
        nextIdx = (nextIdx + 1) % _queue.length;
      }
      _currentIndex = nextIdx;
      await _loadAndPlayIndex(_currentIndex);
      return;
    }

    if (_currentIndex + 1 < _queue.length) {
      _currentIndex++;
      await _loadAndPlayIndex(_currentIndex);
    } else if (_repeatMode == PlaybackRepeatMode.all) {
      _currentIndex = 0;
      await _loadAndPlayIndex(_currentIndex);
    }
  }

  Future<void> skipPrevious() async {
    if (_queue.isEmpty) return;
    if (_player.position.inSeconds > 4) {
      await _player.seek(Duration.zero);
      return;
    }
    if (_currentIndex - 1 >= 0) {
      _currentIndex--;
      await _loadAndPlayIndex(_currentIndex);
    } else if (_repeatMode == PlaybackRepeatMode.all) {
      _currentIndex = _queue.length - 1;
      await _loadAndPlayIndex(_currentIndex);
    }
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeatMode() {
    switch (_repeatMode) {
      case PlaybackRepeatMode.off:
        _repeatMode = PlaybackRepeatMode.all;
      case PlaybackRepeatMode.all:
        _repeatMode = PlaybackRepeatMode.one;
      case PlaybackRepeatMode.one:
        _repeatMode = PlaybackRepeatMode.off;
    }
    notifyListeners();
  }

  Future<void> setSpeed(double newSpeed) async {
    await _player.setSpeed(newSpeed);
    notifyListeners();
  }

  Future<void> _handleTrackCompleted() async {
    if (_repeatMode == PlaybackRepeatMode.one) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }
    if (_queue.isEmpty) return;
    if (_shuffle ||
        _currentIndex + 1 < _queue.length ||
        _repeatMode == PlaybackRepeatMode.all) {
      await skipNext();
    }
  }

  Future<void> _loadAndPlayIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    final request = ++_loadRequest;
    final queuedTrack = _queue[index];
    _isLoadingTrack = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_player.playing) await _player.pause();
      if (request != _loadRequest) return;
      var track = queuedTrack;

      // 1. Check offline storage first
      final localRecord = await _database.getDownloadedTrack(track.id);
      if (request != _loadRequest) return;
      if (localRecord != null &&
          localRecord.localFilePath != null &&
          File(localRecord.localFilePath!).existsSync()) {
        track = localRecord;
      } else if (track.requiresResolve ||
          (track.streamUrl == null && !track.isDownloaded)) {
        // Resolve collections or short-lived stream URLs when playback starts.
        track = await _registry.resolvePlayableTrack(track);
        if (request != _loadRequest) return;
        if (track.id != queuedTrack.id) {
          final resolvedLocal = await _database.getDownloadedTrack(track.id);
          if (request != _loadRequest) return;
          if (resolvedLocal != null &&
              resolvedLocal.localFilePath != null &&
              File(resolvedLocal.localFilePath!).existsSync()) {
            track = resolvedLocal;
          }
        }
      }

      final artUri = (track.artworkUrl != null && track.artworkUrl!.isNotEmpty)
          ? Uri.tryParse(track.artworkUrl!)
          : null;

      final mediaItem = MediaItem(
        id: track.id,
        album: track.album ?? track.sourceName,
        title: track.title,
        artist: track.artist,
        duration: track.durationMs != null
            ? Duration(milliseconds: track.durationMs!)
            : null,
        artUri: artUri,
      );

      final Uri audioUri;
      if (track.localFilePath != null &&
          File(track.localFilePath!).existsSync()) {
        audioUri = Uri.file(track.localFilePath!);
      } else if (track.streamUrl != null && track.streamUrl!.isNotEmpty) {
        audioUri = Uri.parse(track.streamUrl!);
      } else {
        throw StateError('未找到可用播放地址');
      }

      await _player.setAudioSource(
        AudioSource.uri(audioUri, tag: mediaItem),
      );
      if (request != _loadRequest) return;
      if (!track.requiresResolve || track.isDownloaded) {
        _queue[_currentIndex] = track;
      }
      unawaited(_playLoadedTrack(request));
    } catch (e) {
      if (request == _loadRequest) _errorMessage = '播放失败: $e';
    } finally {
      if (request == _loadRequest) {
        _isLoadingTrack = false;
        notifyListeners();
      }
    }
  }

  Future<void> _playLoadedTrack(int request) async {
    try {
      await _player.play();
    } catch (error) {
      if (request != _loadRequest) return;
      _errorMessage = '播放失败: $error';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _loadRequest++;
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
