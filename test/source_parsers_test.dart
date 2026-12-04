import 'package:flutter_test/flutter_test.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/audius_source.dart';
import 'package:sound_harbor/sources/internet_archive_source.dart';
import 'package:sound_harbor/sources/jamendo_source.dart';
import 'package:sound_harbor/sources/openverse_source.dart';

void main() {
  group('InternetArchiveSource parsers', () {
    test('parses search docs with String and List creators', () {
      final tracks = InternetArchiveSource.parseSearchDocs({
        'response': {
          'docs': [
            {
              'identifier': 'moonlight-sonata-01',
              'title': ['Moonlight Sonata'],
              'creator': ['Ludwig van Beethoven', 'Public Performer'],
            },
            {
              'identifier': 'rain-ambient',
              'title': 'Midnight Rain',
              'creator': null,
            },
          ],
        },
      });

      expect(tracks.length, 2);
      expect(tracks[0].id, 'ia:moonlight-sonata-01');
      expect(tracks[0].title, 'Moonlight Sonata');
      expect(tracks[0].artist, 'Ludwig van Beethoven');
      expect(tracks[0].requiresResolve, isTrue);
      expect(tracks[0].isDownloadable, isTrue);
      expect(
        tracks[0].artworkUrl,
        'https://archive.org/services/img/moonlight-sonata-01',
      );

      expect(tracks[1].artist, 'Internet Archive');
    });

    test('parses metadata files, sorts by priority, and URL-encodes paths', () {
      final tracks = InternetArchiveSource.parseMetadataFiles(
        identifier: 'test-album',
        metadataJson: {
          'metadata': {
            'title': 'Piano Collection',
            'creator': 'Jane Doe',
          },
          'files': [
            {'name': 'cover.jpg', 'size': '1024'},
            {'name': 'cd1/._hidden.mp3', 'size': '10'},
            {
              'name': 'cd1/02 nocturne.flac',
              'size': '15000000',
              'length': '04:15',
            },
            {
              'name': 'cd1/01 prelude.mp3',
              'size': '3200000',
              'length': '195.4',
              'title': 'Prelude in C',
            },
          ],
        },
      );

      expect(tracks.length, 2);
      expect(tracks[0].format, 'mp3');
      expect(tracks[0].title, 'Prelude in C');
      expect(tracks[0].durationMs, 195400);
      expect(
        tracks[0].downloadUrl,
        'https://archive.org/download/test-album/cd1/01%20prelude.mp3',
      );

      expect(tracks[1].format, 'flac');
      expect(tracks[1].durationMs, 255000);
    });

    test('parses HH:MM:SS and numeric durations', () {
      expect(InternetArchiveSource.parseDurationToMs('10.5'), 10500);
      expect(InternetArchiveSource.parseDurationToMs('03:20'), 200000);
      expect(InternetArchiveSource.parseDurationToMs('1:02:03'), 3723000);
      expect(InternetArchiveSource.parseDurationToMs('invalid'), isNull);
    });
  });

  group('AudiusSource parser', () {
    test('maps duration seconds to ms and respects is_downloadable', () {
      final tracks = AudiusSource.parseSearchResponse({
        'data': [
          {
            'id': '95wro',
            'title': 'Stars In The Sky',
            'duration': 71,
            'is_downloadable': false,
            'user': {'name': 'Lofi Beats'},
            'artwork': {'480x480': 'https://cdn.example/art.jpg'},
          },
          {
            'id': 'abc12',
            'title': 'Free Beat',
            'duration': 120,
            'is_downloadable': true,
            'user': {'name': 'Beatmaker'},
          },
        ],
      });

      expect(tracks.length, 2);
      expect(tracks[0].durationMs, 71000);
      expect(tracks[0].isDownloadable, isFalse);
      expect(tracks[0].downloadUrl, isNull);
      expect(tracks[0].streamUrl, contains('/tracks/95wro/stream'));

      expect(tracks[1].isDownloadable, isTrue);
      expect(tracks[1].downloadUrl, contains('/tracks/abc12/download'));
    });
  });

  group('OpenverseSource & JamendoSource parsers', () {
    test('Openverse preserves millisecond durations', () {
      final tracks = OpenverseSource.parseSearchResponse({
        'results': [
          {
            'id': 'ov-1',
            'title': 'Piano Melody',
            'creator': 'benpm',
            'url': 'https://cdn.freesound.org/previews/186/186942-hq.mp3',
            'duration': 10193,
            'license': 'by',
            'filetype': 'mp3',
            'source': 'freesound',
          },
        ],
      });

      expect(tracks.length, 1);
      expect(tracks.first.durationMs, 10193);
      expect(tracks.first.license, 'CC BY');
      expect(tracks.first.isDownloadable, isTrue);
    });

    test('Jamendo respects audiodownload_allowed', () {
      final tracks = JamendoSource.parseSearchResponse({
        'results': [
          {
            'id': 'jm-1',
            'name': 'Sunset Drive',
            'artist_name': 'Indie Band',
            'duration': 180,
            'audio': 'https://stream.jamendo.com/1.mp3',
            'audiodownload': 'https://dl.jamendo.com/1.mp3',
            'audiodownload_allowed': true,
          },
        ],
      });

      expect(tracks.length, 1);
      expect(tracks.first.durationMs, 180000);
      expect(tracks.first.isDownloadable, isTrue);
      expect(tracks.first.downloadUrl, 'https://dl.jamendo.com/1.mp3');
    });
  });

  group('Track DB serialization', () {
    test('roundtrips through toDbMap and fromDbMap', () {
      final now = DateTime(2026, 12, 4, 22, 0);
      final track = Track(
        id: 'openverse:ov-1',
        sourceId: 'openverse',
        sourceName: 'Openverse',
        title: 'Piano Melody',
        artist: 'benpm',
        durationMs: 10193,
        streamUrl: 'https://example.com/a.mp3',
        downloadUrl: 'https://example.com/a.mp3',
        localFilePath: '/storage/emulated/0/Music/a.mp3',
        downloadedAt: now,
      );

      final decoded = Track.fromDbMap(track.toDbMap());
      expect(decoded.id, track.id);
      expect(decoded.localFilePath, track.localFilePath);
      expect(decoded.downloadedAt, now);
      expect(decoded.isDownloaded, isTrue);
    });
  });
}
