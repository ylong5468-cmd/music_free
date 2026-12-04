import 'package:sound_harbor/models/track.dart';

enum DownloadStatus {
  queued,
  downloading,
  completed,
  failed,
  canceled,
}

class DownloadTask {
  const DownloadTask({
    required this.track,
    required this.status,
    this.progress = 0,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.errorMessage,
    this.savePath,
  });

  final Track track;
  final DownloadStatus status;

  /// Normalized progress in [0.0, 1.0]. Negative means indeterminate.
  final double progress;
  final int receivedBytes;
  final int totalBytes;
  final String? errorMessage;
  final String? savePath;

  bool get isActive =>
      status == DownloadStatus.queued || status == DownloadStatus.downloading;

  DownloadTask copyWith({
    Track? track,
    DownloadStatus? status,
    double? progress,
    int? receivedBytes,
    int? totalBytes,
    String? errorMessage,
    String? savePath,
  }) {
    return DownloadTask(
      track: track ?? this.track,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      errorMessage: errorMessage,
      savePath: savePath ?? this.savePath,
    );
  }
}
