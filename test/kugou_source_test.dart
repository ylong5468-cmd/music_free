import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/kugou_source.dart';
import 'package:sound_harbor/sources/source_registry.dart';

void main() {
  const hash = 'aabbccdd00112233445566778899aabb';

  test(
    'searches a configured API and resolves a fresh URL at playback',
    () async {
      final queries = <Uri>[];
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            queries.add(options.uri);
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                data: options.uri.path.endsWith('/search')
                    ? {
                        'status': 1,
                        'error_code': 0,
                        'data': {
                          'lists': [
                            {
                              'FileHash': hash.toUpperCase(),
                              'SongName': '从前到现在 (烟嗓版)',
                              'SingerName': '大飞',
                              'AlbumAudioID': 42,
                              'Duration': '231',
                            },
                            {'SongName': '缺少歌曲标识'},
                          ],
                        },
                      }
                    : {
                        'status': 1,
                        'url': [
                          'file:///not-a-stream',
                          'https://example.test/song${queries.length}.mp3',
                        ],
                      },
              ),
            );
          },
        ),
      );
      final source = KugouSource(
        apiUrl: 'http://192.168.1.10:3000/gateway/',
        dio: dio,
      );

      final results = await source.search(' 大飞 ', page: 2, limit: 5);
      final track = Track.fromDbMap(results.single.toDbMap());
      expect(queries.single.path, '/gateway/search');
      expect(queries.single.queryParameters, {
        'type': 'song',
        'keywords': '大飞',
        'page': '2',
        'pagesize': '5',
      });
      expect(track.id, 'kugou:$hash:42');
      expect(track.title, '从前到现在 (烟嗓版)');
      expect(track.artist, '大飞');
      expect(track.durationMs, 231000);
      expect(track.requiresResolve, isTrue);
      expect(track.isCollection, isFalse);
      expect(track.isDownloadable, isFalse);
      expect(track.streamUrl, isNull);

      final first = await source.resolvePlayableTrack(track);
      final second = await source.resolvePlayableTrack(first);
      expect(queries[1].path, '/gateway/song/url');
      expect(queries[1].queryParameters, {
        'hash': hash,
        'album_audio_id': '42',
        'quality': '128',
      });
      expect(first.streamUrl, 'https://example.test/song2.mp3');
      expect(second.streamUrl, 'https://example.test/song3.mp3');
    },
  );

  test(
    'reports when the gateway lacks upstream search authorization',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                data: {'status': 0, 'error_code': 152},
              ),
            );
          },
        ),
      );
      final source = KugouSource(apiUrl: 'https://example.test', dio: dio);

      await expectLater(
        source.search('大飞'),
        throwsA(
          isA<KugouApiException>().having(
            (error) => error.message,
            'message',
            contains('授权'),
          ),
        ),
      );
    },
  );

  test(
    'keeps the source optional and restores its configured address',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final registry = SourceRegistry(prefs);
      addTearDown(registry.dispose);
      expect(registry.isSourceEnabled(KugouSource.sourceId), isFalse);

      await registry.setKugouApiUrl(' https://example.test/kugou ');
      final restored = SourceRegistry(prefs);
      addTearDown(restored.dispose);
      expect(restored.isSourceEnabled(KugouSource.sourceId), isTrue);
      expect(restored.kugouApiUrl, 'https://example.test/kugou');

      await expectLater(
        registry.setKugouApiUrl('https://example.test/?token=value'),
        throwsFormatException,
      );
      await registry.setKugouApiUrl('');
      expect(registry.isSourceEnabled(KugouSource.sourceId), isFalse);
    },
  );
}
