/// Unified track model shared across all music sources and local storage.
class Track {
  const Track({
    required this.id,
    required this.sourceId,
    required this.sourceName,
    required this.title,
    required this.artist,
    this.album,
    this.durationMs,
    this.artworkUrl,
    this.streamUrl,
    this.downloadUrl,
    this.isDownloadable = true,
    this.requiresResolve = false,
    this.license,
    this.format,
    this.fileSizeBytes,
    this.localFilePath,
    this.downloadedAt,
    this.collectionId,
  });

  /// Globally unique ID across sources (e.g. "ia:identifier:filename" or "audius:95wro").
  final String id;

  /// Identifier of the source plugin (e.g. "internet_archive", "audius", "openverse", "jamendo").
  final String sourceId;

  /// Human-readable source label for UI badges.
  final String sourceName;

  final String title;
  final String artist;
  final String? album;
  final int? durationMs;
  final String? artworkUrl;
  final String? streamUrl;
  final String? downloadUrl;

  /// Whether the source permits downloading this track locally.
  final bool isDownloadable;

  /// Whether playback/download needs a fresh URL or collection metadata.
  final bool requiresResolve;

  /// Open license or attribution string (e.g. "CC BY", "Public Domain").
  final String? license;

  /// Audio file format/extension (e.g. "mp3", "flac", "ogg", "m4a").
  final String? format;

  final int? fileSizeBytes;
  final String? localFilePath;
  final DateTime? downloadedAt;

  /// Parent collection ID when applicable (e.g. Internet Archive item identifier).
  final String? collectionId;

  bool get isCollection => requiresResolve && collectionId != null;

  bool get isDownloaded => localFilePath != null && localFilePath!.isNotEmpty;

  String get formattedDuration {
    if (durationMs == null || durationMs! <= 0) {
      return '--:--';
    }
    final totalSeconds = durationMs! ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  String get formattedSize {
    final bytes = fileSizeBytes;
    if (bytes == null || bytes <= 0) {
      return '';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Track copyWith({
    String? id,
    String? sourceId,
    String? sourceName,
    String? title,
    String? artist,
    String? album,
    int? durationMs,
    String? artworkUrl,
    String? streamUrl,
    String? downloadUrl,
    bool? isDownloadable,
    bool? requiresResolve,
    String? license,
    String? format,
    int? fileSizeBytes,
    String? localFilePath,
    DateTime? downloadedAt,
    String? collectionId,
    bool clearLocalFile = false,
  }) {
    return Track(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      sourceName: sourceName ?? this.sourceName,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      durationMs: durationMs ?? this.durationMs,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      streamUrl: streamUrl ?? this.streamUrl,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      isDownloadable: isDownloadable ?? this.isDownloadable,
      requiresResolve: requiresResolve ?? this.requiresResolve,
      license: license ?? this.license,
      format: format ?? this.format,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      localFilePath:
          clearLocalFile ? null : (localFilePath ?? this.localFilePath),
      downloadedAt:
          clearLocalFile ? null : (downloadedAt ?? this.downloadedAt),
      collectionId: collectionId ?? this.collectionId,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'source_id': sourceId,
      'source_name': sourceName,
      'title': title,
      'artist': artist,
      'album': album,
      'duration_ms': durationMs,
      'artwork_url': artworkUrl,
      'stream_url': streamUrl,
      'download_url': downloadUrl,
      'is_downloadable': isDownloadable ? 1 : 0,
      'requires_resolve': requiresResolve ? 1 : 0,
      'license': license,
      'format': format,
      'file_size_bytes': fileSizeBytes,
      'local_file_path': localFilePath,
      'downloaded_at': downloadedAt?.millisecondsSinceEpoch,
      'collection_id': collectionId,
    };
  }

  factory Track.fromDbMap(Map<String, Object?> map) {
    final downloadedMillis = map['downloaded_at'] as int?;
    return Track(
      id: map['id'] as String,
      sourceId: map['source_id'] as String,
      sourceName: map['source_name'] as String,
      title: map['title'] as String,
      artist: map['artist'] as String,
      album: map['album'] as String?,
      durationMs: map['duration_ms'] as int?,
      artworkUrl: map['artwork_url'] as String?,
      streamUrl: map['stream_url'] as String?,
      downloadUrl: map['download_url'] as String?,
      isDownloadable: (map['is_downloadable'] as int? ?? 1) == 1,
      requiresResolve: (map['requires_resolve'] as int? ?? 0) == 1,
      license: map['license'] as String?,
      format: map['format'] as String?,
      fileSizeBytes: map['file_size_bytes'] as int?,
      localFilePath: map['local_file_path'] as String?,
      downloadedAt: downloadedMillis != null
          ? DateTime.fromMillisecondsSinceEpoch(downloadedMillis)
          : null,
      collectionId: map['collection_id'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Track && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
