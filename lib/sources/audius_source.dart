import 'package:dio/dio.dart';
import 'package:sound_harbor/models/source_info.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/music_source.dart';

class AudiusSource implements MusicSource {
  AudiusSource({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 12),
                headers: const {
                  'Accept': 'application/json',
                  'User-Agent': 'SoundHarbor-Android/1.0',
                },
              ),
            );

  static const String sourceId = 'audius';
  static const String sourceName = 'Audius';
  static const String _appName = 'SoundHarbor';

  final Dio _dio;

  @override
  SourceInfo get info => const SourceInfo(
        id: sourceId,
        name: sourceName,
        subtitle: '独立音乐人开放平台',
        description: '海量电子、Lo-Fi、Hip-Hop、独立流行单曲在线直听；创作者开放下载权限的作品可一键缓存。',
        accentColorValue: 0xFFA78BFA,
      );

  @override
  Future<List<Track>> search(
    String query, {
    int page = 1,
    int limit = 20,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const [];
    }

    final response = await _dio.get<Map<String, dynamic>>(
      'https://api.audius.co/v1/tracks/search',
      queryParameters: {
        'query': trimmed,
        'app_name': _appName,
        'limit': limit,
        'offset': (page - 1) * limit,
      },
    );

    final data = response.data;
    if (data == null) return const [];
    return parseSearchResponse(data);
  }

  @override
  Future<List<Track>> resolveTracks(Track item) async => [item];

  @override
  Future<Track> resolvePlayableTrack(Track item) async => item;

  static List<Track> parseSearchResponse(Map<String, dynamic> json) {
    final items = json['data'];
    if (items is! List) return const [];

    final tracks = <Track>[];
    for (final raw in items) {
      if (raw is! Map<String, dynamic>) continue;
      final id = raw['id']?.toString();
      final title = raw['title']?.toString().trim();
      if (id == null || id.isEmpty || title == null || title.isEmpty) {
        continue;
      }

      final user = raw['user'] as Map<String, dynamic>?;
      final artist = user?['name']?.toString().trim().isNotEmpty == true
          ? user!['name'].toString().trim()
          : 'Audius Artist';

      final artworkMap = raw['artwork'] as Map<String, dynamic>?;
      final artworkUrl = artworkMap?['480x480']?.toString() ??
          artworkMap?['150x150']?.toString() ??
          artworkMap?['1000x1000']?.toString();

      final durationSec = (raw['duration'] as num?)?.toInt();
      final isDownloadable = raw['is_downloadable'] == true;
      final streamUrl =
          'https://api.audius.co/v1/tracks/$id/stream?app_name=$_appName';
      final downloadUrl = isDownloadable
          ? 'https://api.audius.co/v1/tracks/$id/download?app_name=$_appName'
          : null;

      tracks.add(
        Track(
          id: 'audius:$id',
          sourceId: sourceId,
          sourceName: sourceName,
          title: title,
          artist: artist,
          album: raw['genre']?.toString(),
          durationMs: durationSec != null ? durationSec * 1000 : null,
          artworkUrl: artworkUrl,
          streamUrl: streamUrl,
          downloadUrl: downloadUrl,
          isDownloadable: isDownloadable,
          requiresResolve: false,
          license: isDownloadable ? 'Creator Downloadable' : 'Stream Only',
          format: 'mp3',
        ),
      );
    }
    return tracks;
  }
}
