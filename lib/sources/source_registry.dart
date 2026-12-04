import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_harbor/models/source_info.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/audius_source.dart';
import 'package:sound_harbor/sources/internet_archive_source.dart';
import 'package:sound_harbor/sources/jamendo_source.dart';
import 'package:sound_harbor/sources/kugou_source.dart';
import 'package:sound_harbor/sources/music_source.dart';
import 'package:sound_harbor/sources/openverse_source.dart';

class SearchAggregateResult {
  const SearchAggregateResult({
    required this.tracks,
    required this.countsBySource,
    required this.errorsBySource,
  });

  final List<Track> tracks;
  final Map<String, int> countsBySource;
  final Map<String, String> errorsBySource;
}

/// Manages all client-side music source plugins, user enablement preferences,
/// and concurrent multi-source search aggregation.
class SourceRegistry extends ChangeNotifier {
  SourceRegistry(this._prefs) {
    _internetArchive = InternetArchiveSource();
    _audius = AudiusSource();
    _openverse = OpenverseSource();
    _jamendo = JamendoSource(
      clientId: _prefs.getString(_jamendoClientIdKey) ?? '',
    );
    _kugou = KugouSource(apiUrl: _prefs.getString(_kugouApiUrlKey) ?? '');

    _sources = [
      _internetArchive,
      _audius,
      _openverse,
      _jamendo,
      _kugou,
    ];

    for (final source in _sources) {
      final defaultEnabled = !source.info.requiresConfig;
      _enabledMap[source.info.id] =
          _prefs.getBool('$_enabledPrefix${source.info.id}') ?? defaultEnabled;
    }
  }

  static const String _enabledPrefix = 'source_enabled_';
  static const String _jamendoClientIdKey = 'jamendo_client_id';
  static const String _kugouApiUrlKey = 'kugou_api_url';

  final SharedPreferences _prefs;
  late final InternetArchiveSource _internetArchive;
  late final AudiusSource _audius;
  late final OpenverseSource _openverse;
  late final JamendoSource _jamendo;
  late final KugouSource _kugou;
  late final List<MusicSource> _sources;
  final Map<String, bool> _enabledMap = {};

  List<MusicSource> get allSources => List.unmodifiable(_sources);

  List<SourceInfo> get sourceInfos => _sources
      .map((s) => s.info.copyWith(enabled: isSourceEnabled(s.info.id)))
      .toList(growable: false);

  String get jamendoClientId => _jamendo.clientId;
  String get kugouApiUrl => _kugou.apiUrl;

  bool isSourceEnabled(String sourceId) {
    if (sourceId == JamendoSource.sourceId && !_jamendo.isConfigured) {
      return false;
    }
    if (sourceId == KugouSource.sourceId && !_kugou.isConfigured) {
      return false;
    }
    return _enabledMap[sourceId] ?? true;
  }

  Future<void> setSourceEnabled(String sourceId, bool enabled) async {
    _enabledMap[sourceId] = enabled;
    await _prefs.setBool('$_enabledPrefix$sourceId', enabled);
    notifyListeners();
  }

  Future<void> setJamendoClientId(String clientId) async {
    final trimmed = clientId.trim();
    _jamendo.clientId = trimmed;
    await _prefs.setString(_jamendoClientIdKey, trimmed);
    if (trimmed.isNotEmpty) {
      _enabledMap[JamendoSource.sourceId] = true;
      await _prefs.setBool('$_enabledPrefix${JamendoSource.sourceId}', true);
    }
    notifyListeners();
  }

  Future<void> setKugouApiUrl(String apiUrl) async {
    final trimmed = apiUrl.trim();
    if (trimmed.isNotEmpty && KugouSource.parseApiUrl(trimmed) == null) {
      throw const FormatException('请输入有效的 HTTP 或 HTTPS 服务地址');
    }
    if (trimmed.isEmpty) {
      await _prefs.remove(_kugouApiUrlKey);
    } else {
      await _prefs.setString(_kugouApiUrlKey, trimmed);
    }
    _kugou.apiUrl = trimmed;
    await setSourceEnabled(KugouSource.sourceId, trimmed.isNotEmpty);
  }

  MusicSource? getById(String sourceId) {
    for (final source in _sources) {
      if (source.info.id == sourceId) {
        return source;
      }
    }
    return null;
  }

  Future<List<Track>> resolveTracks(Track item) async {
    final source = getById(item.sourceId);
    if (source == null) return [item];
    return source.resolveTracks(item);
  }

  Future<Track> resolvePlayableTrack(Track item) async {
    final source = getById(item.sourceId);
    if (source == null) return item;
    return source.resolvePlayableTrack(item);
  }

  /// Concurrently searches all enabled sources (or a single selected source)
  /// directly from the phone with per-source error isolation.
  Future<SearchAggregateResult> searchAll(
    String query, {
    String? onlySourceId,
    int limitPerSource = 15,
  }) async {
    final activeSources = _sources.where((s) {
      if (onlySourceId != null) {
        return s.info.id == onlySourceId;
      }
      return isSourceEnabled(s.info.id);
    }).toList(growable: false);

    if (activeSources.isEmpty || query.trim().isEmpty) {
      return const SearchAggregateResult(
        tracks: [],
        countsBySource: {},
        errorsBySource: {},
      );
    }

    final perSourceBuckets = <String, List<Track>>{};
    final counts = <String, int>{};
    final errors = <String, String>{};

    await Future.wait(
      activeSources.map((source) async {
        try {
          final results = await source
              .search(query, limit: limitPerSource)
              .timeout(const Duration(seconds: 15));
          perSourceBuckets[source.info.id] = results;
          counts[source.info.id] = results.length;
        } catch (err) {
          perSourceBuckets[source.info.id] = const [];
          counts[source.info.id] = 0;
          errors[source.info.id] = _friendlyError(err);
        }
      }),
    );

    // Interleave results across active sources in round-robin order so every
    // enabled source stays visible near the top of the search results.
    final merged = <Track>[];
    final orderedLists = activeSources
        .map((s) => perSourceBuckets[s.info.id] ?? const <Track>[])
        .toList(growable: false);

    var index = 0;
    while (true) {
      var addedInRound = false;
      for (final list in orderedLists) {
        if (index < list.length) {
          merged.add(list[index]);
          addedInRound = true;
        }
      }
      if (!addedInRound) break;
      index++;
    }

    return SearchAggregateResult(
      tracks: merged,
      countsBySource: counts,
      errorsBySource: errors,
    );
  }

  static String _friendlyError(Object err) {
    if (err is KugouApiException) return err.message;
    final msg = err.toString();
    if (msg.contains('TimeoutException') || msg.contains('receiveTimeout')) {
      return '请求超时';
    }
    if (msg.contains('SocketException') || msg.contains('connectionError')) {
      return '网络连接失败';
    }
    return '暂不可用';
  }
}
