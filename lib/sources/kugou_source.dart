import 'package:dio/dio.dart';
import 'package:sound_harbor/models/source_info.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/music_source.dart';

class KugouSource extends MusicSource {
  KugouSource({required String apiUrl, Dio? dio})
    : _apiUri = parseApiUrl(apiUrl),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 12),
              headers: const {'Accept': 'application/json'},
            ),
          );

  static const sourceId = 'kugou';
  static const sourceName = '酷狗音乐';
  static final _trackId = RegExp(r'^kugou:([0-9a-f]{32})(?::([0-9]+))?$');
  static final _hash = RegExp(r'^[0-9a-f]{32}$');
  static final _numericId = RegExp(r'^[0-9]+$');

  final Dio _dio;
  Uri? _apiUri;

  String get apiUrl => _apiUri?.toString() ?? '';
  bool get isConfigured => _apiUri != null;

  set apiUrl(String value) => _apiUri = parseApiUrl(value);

  @override
  SourceInfo get info => const SourceInfo(
    id: sourceId,
    name: sourceName,
    subtitle: '可配置的酷狗 API',
    description: '通过你配置的兼容 API 搜索和在线播放歌曲。',
    accentColorValue: 0xFF0A84FF,
    requiresConfig: true,
  );

  static Uri? parseApiUrl(String value) {
    final uri = _httpUri(value.trim());
    if (uri == null || uri.hasQuery || uri.hasFragment) return null;
    return uri;
  }

  @override
  Future<List<Track>> search(
    String query, {
    int page = 1,
    int limit = 20,
  }) async {
    final keyword = query.trim();
    if (keyword.isEmpty || limit <= 0) return const [];

    final json = await _get('search', {
      'type': 'song',
      'keywords': keyword,
      'page': page.toString(),
      'pagesize': limit.toString(),
    });
    final data = json['data'];
    final items = data is Map ? data['lists'] : null;
    if (items is! List) {
      throw const KugouApiException('酷狗 API 返回的搜索结果格式有误');
    }

    final tracks = <String, Track>{};
    for (final item in items) {
      if (item is! Map) continue;
      final hash = _text(item['FileHash'])?.toLowerCase();
      final title = _text(item['SongName']) ?? _text(item['FileName']);
      if (hash == null || !_hash.hasMatch(hash) || title == null) continue;

      final albumAudioId =
          _text(item['AlbumAudioID']) ?? _text(item['album_audio_id']);
      final trackId = albumAudioId != null && _numericId.hasMatch(albumAudioId)
          ? '$sourceId:$hash:$albumAudioId'
          : '$sourceId:$hash';
      final seconds = int.tryParse(_text(item['Duration']) ?? '');
      final image = _text(item['Image']) ?? _text(item['AlbumCover']);
      tracks[trackId] = Track(
        id: trackId,
        sourceId: sourceId,
        sourceName: sourceName,
        title: title,
        artist: _text(item['SingerName']) ?? '未知歌手',
        album: _text(item['AlbumName']),
        durationMs: seconds != null && seconds > 0 ? seconds * 1000 : null,
        artworkUrl: _httpUri(image?.replaceAll('{size}', '400'))?.toString(),
        isDownloadable: false,
        requiresResolve: true,
      );
    }
    return tracks.values.take(limit).toList(growable: false);
  }

  @override
  Future<Track> resolvePlayableTrack(Track item) async {
    final match = _trackId.firstMatch(item.id);
    if (match == null) {
      throw const KugouApiException('酷狗曲目缺少有效的歌曲标识');
    }
    final albumAudioId = match.group(2);
    final json = await _get('song/url', {
      'hash': match.group(1)!,
      if (albumAudioId != null) 'album_audio_id': albumAudioId,
      'quality': '128',
    });
    final data = json['data'];
    final url = _streamUri(json) ?? (data is Map ? _streamUri(data) : null);
    if (url == null) {
      throw const KugouApiException('酷狗 API 未返回可用的音频地址');
    }
    return item.copyWith(streamUrl: url.toString());
  }

  Future<Map<String, dynamic>> _get(
    String route,
    Map<String, String> query,
  ) async {
    final base = _apiUri;
    if (base == null) {
      throw const KugouApiException('请先在「音源」中配置酷狗 API 地址');
    }
    final path = base.path.endsWith('/') ? base.path : '${base.path}/';
    final endpoint = base.replace(path: '$path$route');
    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.getUri<Map<String, dynamic>>(
        endpoint.replace(queryParameters: query),
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        throw const KugouApiException('酷狗 API 需要有效授权');
      }
      if (status == 404) {
        throw const KugouApiException('酷狗 API 接口不存在，请检查服务地址');
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw const KugouApiException('酷狗 API 请求超时');
      }
      throw const KugouApiException('无法读取酷狗 API，请检查服务地址和连接');
    }
    final json = response.data;
    if (json == null) {
      throw const KugouApiException('酷狗 API 返回了空响应');
    }
    final errorCode = _text(json['error_code']);
    if (errorCode == '152') {
      throw const KugouApiException('酷狗 API 服务未获得搜索授权');
    }
    if ((errorCode != null && errorCode != '0') ||
        _text(json['status']) == '0' ||
        json['status'] == false) {
      throw const KugouApiException('酷狗 API 拒绝了请求，请检查服务授权');
    }
    return json;
  }

  static String? _text(Object? value) {
    if (value is! String && value is! num) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static Uri? _httpUri(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  static Uri? _streamUri(Map json) {
    final urls = json['url'] ?? json['play_url'];
    if (urls is List) {
      for (final url in urls) {
        final uri = _httpUri(url);
        if (uri != null) return uri;
      }
      return null;
    }
    return _httpUri(urls);
  }
}

class KugouApiException implements Exception {
  const KugouApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
