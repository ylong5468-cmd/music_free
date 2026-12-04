import 'package:dio/dio.dart';
import 'package:sound_harbor/models/source_info.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/music_source.dart';

/// Optional Jamendo API source. Runs 100% client-side once the user supplies
/// their free developer client_id in Settings.
class JamendoSource implements MusicSource {
  JamendoSource({Dio? dio, String clientId = ''})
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
            ),
        _clientId = clientId;

  static const String sourceId = 'jamendo';
  static const String sourceName = 'Jamendo';

  final Dio _dio;
  String _clientId;

  String get clientId => _clientId;

  set clientId(String value) {
    _clientId = value.trim();
  }

  bool get isConfigured => _clientId.isNotEmpty;

  @override
  SourceInfo get info => const SourceInfo(
        id: sourceId,
        name: sourceName,
        subtitle: 'Jamendo 高清免费曲库 (需填 Client ID)',
        description: '全球最大 CC 协议独立音乐平台之一，在设置中填入免费申请的 Client ID 即可启用。',
        accentColorValue: 0xFFEC4899,
        requiresConfig: true,
        enabled: false,
      );

  @override
  Future<List<Track>> search(
    String query, {
    int page = 1,
    int limit = 20,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || _clientId.isEmpty) {
      return const [];
    }

    final response = await _dio.get<Map<String, dynamic>>(
      'https://api.jamendo.com/v3.0/tracks/',
      queryParameters: {
        'client_id': _clientId,
        'format': 'json',
        'limit': limit,
        'offset': (page - 1) * limit,
        'search': trimmed,
        'audioformat': 'mp32',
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
      final title = raw['name']?.toString().trim();
      final streamUrl = raw['audio']?.toString().trim();
      if (id == null ||
          id.isEmpty ||
          title == null ||
          title.isEmpty ||
          streamUrl == null ||
          streamUrl.isEmpty) {
        continue;
      }

      final artist = raw['artist_name']?.toString().trim();
      final durationSec = (raw['duration'] as num?)?.toInt();
      final downloadAllowed = raw['audiodownload_allowed'] == true;
      final downloadUrl = raw['audiodownload']?.toString().trim();

      tracks.add(
        Track(
          id: 'jamendo:$id',
          sourceId: sourceId,
          sourceName: sourceName,
          title: title,
          artist: (artist != null && artist.isNotEmpty) ? artist : 'Jamendo',
          album: raw['album_name']?.toString(),
          durationMs: durationSec != null ? durationSec * 1000 : null,
          artworkUrl: raw['album_image']?.toString() ?? raw['image']?.toString(),
          streamUrl: streamUrl,
          downloadUrl:
              (downloadAllowed && downloadUrl != null && downloadUrl.isNotEmpty)
                  ? downloadUrl
                  : null,
          isDownloadable:
              downloadAllowed && downloadUrl != null && downloadUrl.isNotEmpty,
          requiresResolve: false,
          license: 'CC Jamendo',
          format: 'mp3',
        ),
      );
    }
    return tracks;
  }
}
