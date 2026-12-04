import 'package:dio/dio.dart';
import 'package:sound_harbor/models/source_info.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/music_source.dart';

class OpenverseSource implements MusicSource {
  OpenverseSource({Dio? dio})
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

  static const String sourceId = 'openverse';
  static const String sourceName = 'Openverse';

  final Dio _dio;

  @override
  SourceInfo get info => const SourceInfo(
        id: sourceId,
        name: sourceName,
        subtitle: 'CC 协议开源音频库',
        description: '聚合 Freesound、Wikimedia Commons 等知识共享音频与纯音乐片段，全量支持免费下载。',
        accentColorValue: 0xFFF59E0B,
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
      'https://api.openverse.org/v1/audio/',
      queryParameters: {
        'q': trimmed,
        'page_size': limit,
        'page': page,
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
    final results = json['results'];
    if (results is! List) return const [];

    final tracks = <Track>[];
    for (final raw in results) {
      if (raw is! Map<String, dynamic>) continue;
      final id = raw['id']?.toString();
      final url = raw['url']?.toString().trim();
      final title = raw['title']?.toString().trim();
      if (id == null ||
          id.isEmpty ||
          url == null ||
          url.isEmpty ||
          title == null ||
          title.isEmpty) {
        continue;
      }

      final creator = raw['creator']?.toString().trim();
      final artist =
          (creator != null && creator.isNotEmpty) ? creator : 'Openverse';
      final durationMs = (raw['duration'] as num?)?.toInt();
      final licenseRaw = raw['license']?.toString().trim();
      final license = (licenseRaw != null && licenseRaw.isNotEmpty)
          ? 'CC ${licenseRaw.toUpperCase()}'
          : 'CC Open';
      final filetype = raw['filetype']?.toString().trim();
      final format = (filetype != null && filetype.isNotEmpty)
          ? filetype.toLowerCase()
          : 'mp3';

      tracks.add(
        Track(
          id: 'openverse:$id',
          sourceId: sourceId,
          sourceName: sourceName,
          title: title,
          artist: artist,
          album: raw['source']?.toString(),
          durationMs: durationMs,
          artworkUrl: raw['thumbnail']?.toString(),
          streamUrl: url,
          downloadUrl: url,
          isDownloadable: true,
          requiresResolve: false,
          license: license,
          format: format,
        ),
      );
    }
    return tracks;
  }
}
