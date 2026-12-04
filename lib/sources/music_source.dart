import 'package:sound_harbor/models/source_info.dart';
import 'package:sound_harbor/models/track.dart';

/// Base contract for any on-device music source plugin.
abstract class MusicSource {
  SourceInfo get info;

  /// Search tracks or collections directly from the source API.
  Future<List<Track>> search(
    String query, {
    int page = 1,
    int limit = 20,
  });

  /// For collection-based sources (such as Internet Archive), fetch all audio
  /// tracks contained inside the item. Single-track sources return `[item]`.
  Future<List<Track>> resolveTracks(Track item) async => [item];

  /// Resolve a playable/downloadable [Track] when `item.requiresResolve` is true.
  Future<Track> resolvePlayableTrack(Track item) async => item;
}
