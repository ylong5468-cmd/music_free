import 'package:dio/dio.dart';
import 'package:sound_harbor/models/source_info.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/music_source.dart';

class InternetArchiveSource implements MusicSource {
  InternetArchiveSource({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 15),
                headers: const {
                  'Accept': 'application/json',
                  'User-Agent': 'SoundHarbor-Android/1.0',
                },
              ),
            );

  static const String sourceId = 'internet_archive';
  static const String sourceName = 'Internet Archive';

  final Dio _dio;
  final Map<String, List<Track>> _metadataCache = {};

  @override
  SourceInfo get info => const SourceInfo(
        id: sourceId,
        name: sourceName,
        subtitle: '互联网档案馆公共音频库',
        description: '海量免费公有领域音乐、古典演奏、Live 现场与白噪音，无需 Key 即可直接高速下载。',
        accentColorValue: 0xFF2DD4BF,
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
    final sanitized = trimmed.replaceAll('"', '');
    final luceneQuery =
        'mediatype:audio AND (title:($sanitized) OR creator:($sanitized) OR subject:($sanitized) OR ($sanitized))';

    final response = await _dio.get<Map<String, dynamic>>(
      'https://archive.org/advancedsearch.php',
      queryParameters: {
        'q': luceneQuery,
        'fl[]': ['identifier', 'title', 'creator', 'downloads'],
        'sort[]': ['downloads desc'],
        'rows': limit,
        'page': page,
        'output': 'json',
      },
    );

    final data = response.data;
    if (data == null) {
      return const [];
    }
    return parseSearchDocs(data);
  }

  @override
  Future<List<Track>> resolveTracks(Track item) async {
    final identifier = item.collectionId ?? _extractIdentifier(item.id);
    if (identifier == null || identifier.isEmpty) {
      return [item];
    }

    final cached = _metadataCache[identifier];
    if (cached != null) {
      return cached;
    }

    final response = await _dio.get<Map<String, dynamic>>(
      'https://archive.org/metadata/$identifier',
    );
    final data = response.data;
    if (data == null) {
      throw StateError('无法读取 Internet Archive 专辑元数据: $identifier');
    }

    final tracks = parseMetadataFiles(
      identifier: identifier,
      metadataJson: data,
      fallbackTitle: item.title,
      fallbackArtist: item.artist,
    );
    if (tracks.isEmpty) {
      throw StateError('该条目下未包含可播放的 MP3/M4A/OGG/FLAC 音频文件');
    }

    _metadataCache[identifier] = tracks;
    return tracks;
  }

  @override
  Future<Track> resolvePlayableTrack(Track item) async {
    if (!item.requiresResolve && item.streamUrl != null) {
      return item;
    }
    final tracks = await resolveTracks(item);
    return tracks.first;
  }

  static String? _extractIdentifier(String trackId) {
    if (!trackId.startsWith('ia:')) {
      return null;
    }
    final rest = trackId.substring(3);
    final colonIndex = rest.indexOf(':');
    return colonIndex == -1 ? rest : rest.substring(0, colonIndex);
  }

  static List<Track> parseSearchDocs(Map<String, dynamic> json) {
    final responseObj = json['response'];
    if (responseObj is! Map<String, dynamic>) {
      return const [];
    }
    final docs = responseObj['docs'];
    if (docs is! List) {
      return const [];
    }

    final results = <Track>[];
    for (final raw in docs) {
      if (raw is! Map<String, dynamic>) continue;
      final identifier = extractString(raw['identifier']);
      if (identifier == null || identifier.isEmpty) continue;

      final title = extractString(raw['title']) ?? identifier;
      final creator = extractString(raw['creator']) ?? 'Internet Archive';

      results.add(
        Track(
          id: 'ia:$identifier',
          sourceId: sourceId,
          sourceName: sourceName,
          title: title,
          artist: creator,
          album: 'Archive 合集',
          artworkUrl: 'https://archive.org/services/img/$identifier',
          isDownloadable: true,
          requiresResolve: true,
          license: 'Public / Open',
          collectionId: identifier,
        ),
      );
    }
    return results;
  }

  static List<Track> parseMetadataFiles({
    required String identifier,
    required Map<String, dynamic> metadataJson,
    String? fallbackTitle,
    String? fallbackArtist,
  }) {
    final meta = metadataJson['metadata'] as Map<String, dynamic>? ?? const {};
    final itemTitle =
        extractString(meta['title']) ?? fallbackTitle ?? identifier;
    final itemCreator =
        extractString(meta['creator']) ?? fallbackArtist ?? 'Internet Archive';
    final license = extractString(meta['licenseurl']) ?? 'Public / Open';

    final files = metadataJson['files'];
    if (files is! List) {
      return const [];
    }

    const supportedExtPriority = {
      'mp3': 0,
      'm4a': 1,
      'ogg': 2,
      'flac': 3,
    };

    final candidates = <_ArchiveFileCandidate>[];
    for (final raw in files) {
      if (raw is! Map<String, dynamic>) continue;
      final name = extractString(raw['name']);
      if (name == null || name.isEmpty) continue;
      final lower = name.toLowerCase();
      String? ext;
      for (final key in supportedExtPriority.keys) {
        if (lower.endsWith('.$key')) {
          ext = key;
          break;
        }
      }
      if (ext == null) continue;

      // Skip macOS AppleDouble hidden resource forks or preview clips
      final baseName = name.split('/').last;
      if (baseName.startsWith('._')) continue;

      candidates.add(
        _ArchiveFileCandidate(
          raw: raw,
          name: name,
          ext: ext,
          priority: supportedExtPriority[ext]!,
        ),
      );
    }

    candidates.sort((a, b) {
      final pCmp = a.priority.compareTo(b.priority);
      if (pCmp != 0) return pCmp;
      return a.name.compareTo(b.name);
    });

    final artworkUrl = 'https://archive.org/services/img/$identifier';
    final tracks = <Track>[];

    for (final c in candidates) {
      final fileUrl = buildDownloadUrl(identifier, c.name);
      final baseLabel = c.name.split('/').last.replaceFirst(
            RegExp(r'\.[^.]+$'),
            '',
          );
      final trackTitle = extractString(c.raw['title']) ?? baseLabel;
      final trackArtist = extractString(c.raw['artist']) ?? itemCreator;
      final trackAlbum = extractString(c.raw['album']) ?? itemTitle;
      final durationMs = parseDurationToMs(c.raw['length']);
      final sizeBytes = int.tryParse('${c.raw['size'] ?? ''}');

      tracks.add(
        Track(
          id: 'ia:$identifier:${c.name}',
          sourceId: sourceId,
          sourceName: sourceName,
          title: trackTitle,
          artist: trackArtist,
          album: trackAlbum,
          durationMs: durationMs,
          artworkUrl: artworkUrl,
          streamUrl: fileUrl,
          downloadUrl: fileUrl,
          isDownloadable: true,
          requiresResolve: false,
          license: license,
          format: c.ext,
          fileSizeBytes: sizeBytes,
          collectionId: identifier,
        ),
      );
    }

    return tracks;
  }

  static String buildDownloadUrl(String identifier, String fileName) {
    final encodedSegments =
        fileName.split('/').map(Uri.encodeComponent).join('/');
    return 'https://archive.org/download/${Uri.encodeComponent(identifier)}/$encodedSegments';
  }

  static String? extractString(Object? value) {
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is List) {
      for (final item in value) {
        final str = extractString(item);
        if (str != null) return str;
      }
      return null;
    }
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static int? parseDurationToMs(Object? raw) {
    final str = extractString(raw);
    if (str == null) return null;

    // Numeric seconds (e.g. "214.52")
    final asDouble = double.tryParse(str);
    if (asDouble != null && asDouble > 0) {
      return (asDouble * 1000).round();
    }

    // MM:SS or HH:MM:SS
    final parts = str.split(':').map((e) => double.tryParse(e.trim())).toList();
    if (parts.any((e) => e == null)) return null;
    if (parts.length == 2) {
      final totalSec = parts[0]! * 60 + parts[1]!;
      return (totalSec * 1000).round();
    }
    if (parts.length == 3) {
      final totalSec = parts[0]! * 3600 + parts[1]! * 60 + parts[2]!;
      return (totalSec * 1000).round();
    }
    return null;
  }
}

class _ArchiveFileCandidate {
  const _ArchiveFileCandidate({
    required this.raw,
    required this.name,
    required this.ext,
    required this.priority,
  });

  final Map<String, dynamic> raw;
  final String name;
  final String ext;
  final int priority;
}
