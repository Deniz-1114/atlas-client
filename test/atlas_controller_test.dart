import 'package:flutter_test/flutter_test.dart';

import '../lib/src/api/api_client.dart';
import '../lib/src/models/atlas_models.dart';
import '../lib/src/state/atlas_controller.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient(this.responses) : super(baseUrl: 'https://atlas.example.test');

  final Map<String, Map<String, dynamic>> responses;
  final List<String> requestedPaths = <String>[];

  @override
  Future<Map<String, dynamic>> getMap(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    requestedPaths.add(path);
    final response = responses[path];
    if (response == null) throw StateError('Unexpected path: $path');
    return response;
  }
}

void main() {
  test('live sources use the server source-choice indexes', () async {
    final api = _FakeApiClient(<String, Map<String, dynamic>>{
      '/api/live/sources/tv%3ATRT1.tr': <String, dynamic>{
        'sources': <Map<String, dynamic>>[
          <String, dynamic>{'label': 'Main', 'url': 'https://old.example/main'},
          <String, dynamic>{
            'label': 'Backup',
            'url': 'https://old.example/backup',
          },
        ],
      },
    });
    final controller = AtlasController(api: api);
    addTearDown(controller.dispose);

    final sources = await controller.getLiveSources('tv:TRT1.tr');

    expect(api.requestedPaths, <String>['/api/live/sources/tv%3ATRT1.tr']);
    expect(sources, hasLength(2));
    expect(sources[0].name, 'Main');
    expect(sources[1].index, 1);
    final first = Uri.parse(sources[0].url);
    final second = Uri.parse(sources[1].url);
    expect(first.path, '/live/stream');
    expect(first.queryParameters['id'], 'tv:TRT1.tr');
    expect(first.queryParameters['src'], '0');
    expect(second.queryParameters['src'], '1');
  });

  test('media source URLs retain provider audio and quality', () async {
    final api = _FakeApiClient(<String, Map<String, dynamic>>{
      '/api/sources': <String, dynamic>{
        'sources': <Map<String, dynamic>>[
          <String, dynamic>{
            'provider_id': 'provider-a',
            'provider_name': 'Provider A',
            'audio_type': 'dub',
            'quality': '1080p',
          },
        ],
      },
    });
    final controller = AtlasController(api: api);
    addTearDown(controller.dispose);
    final item = MediaItem.fromJson(<String, dynamic>{
      'id': 550,
      'title': 'Fight Club',
      'type': 'movie',
    });

    final sources = await controller.getSources(item);

    final url = Uri.parse(sources.single.url);
    expect(url.path, '/stream/resolve');
    expect(url.queryParameters['provider'], 'provider-a');
    expect(url.queryParameters['audio'], 'dub');
    expect(url.queryParameters['quality'], '1080p');
    expect(url.queryParameters['tmdb_id'], '550');
  });

  test('music resolve accepts the server track wrapper', () async {
    final api = _FakeApiClient(<String, Map<String, dynamic>>{
      '/api/music/resolve': <String, dynamic>{
        'status': 'ok',
        'track': <String, dynamic>{
          'video_id': 'abc123',
          'title': 'Song',
          'stream_url': 'https://atlas.example.test/api/music/stream/abc123',
        },
      },
    });
    final controller = AtlasController(api: api);
    addTearDown(controller.dispose);

    final track = await controller.resolveMusic('abc123');

    expect(track.videoId, 'abc123');
    expect(track.title, 'Song');
    expect(track.streamUrl, contains('/api/music/stream/abc123'));
  });

  test('catalog errors do not mark a healthy server offline', () async {
    final api = _FakeApiClient(<String, Map<String, dynamic>>{
      '/api/status': <String, dynamic>{'status': 'ok', 'version': '1.0'},
    });
    final controller = AtlasController(api: api);
    addTearDown(controller.dispose);

    await controller.refreshStatus();
    expect(controller.isOnline, isTrue);

    await controller.loadHome();

    expect(controller.serverError, isNotNull);
    expect(controller.isOnline, isTrue);
  });

  test('a failed status request marks the server offline', () async {
    final controller = AtlasController(
      api: _FakeApiClient(<String, Map<String, dynamic>>{}),
    );
    addTearDown(controller.dispose);

    await controller.refreshStatus();

    expect(controller.isOnline, isFalse);
  });
}
