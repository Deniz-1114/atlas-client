import 'package:flutter_test/flutter_test.dart';

import '../lib/src/api/api_client.dart';

void main() {
  test('builds an absolute API URL with encoded query parameters', () {
    final client = ApiClient(baseUrl: 'https://atlas.example.test');
    final url = client.buildUrl('/stream/resolve', <String, dynamic>{
      'type': 'movie',
      'tmdb_id': 550,
      'title': 'A title & more',
    });

    expect(url.scheme, 'https');
    expect(url.host, 'atlas.example.test');
    expect(url.path, '/stream/resolve');
    expect(url.queryParameters['type'], 'movie');
    expect(url.queryParameters['tmdb_id'], '550');
    expect(url.queryParameters['title'], 'A title & more');
  });

  test('builds a relative URL when no server is configured', () {
    final client = ApiClient();
    expect(client.buildUrl('/api/status').toString(), '/api/status');
  });

  test('validates server URLs before connecting', () {
    expect(
      ApiClient.validateBaseUrl(' https://atlas.example.test '),
      'https://atlas.example.test',
    );
    expect(ApiClient.validateBaseUrl(''), isEmpty);
    expect(
      () => ApiClient.validateBaseUrl('localhost:8085'),
      throwsFormatException,
    );
    expect(
      () => ApiClient.validateBaseUrl('ftp://atlas.example.test'),
      throwsFormatException,
    );
  });

  test('adds session tokens only to Atlas playback URLs', () {
    final client = ApiClient(
      baseUrl: 'https://atlas.example.test',
      sessionToken: 'secret',
    );
    final atlasUrl = Uri.parse(
      client.authenticatedPlaybackUrl(
        'https://atlas.example.test/live/stream?id=tv%3A1&src=2',
      ),
    );
    expect(atlasUrl.queryParameters['token'], 'secret');
    expect(atlasUrl.queryParameters['src'], '2');

    final relativeUrl = Uri.parse(
      client.authenticatedPlaybackUrl('/live/stream?id=tv%3A1'),
    );
    expect(relativeUrl.queryParameters['token'], 'secret');

    const external = 'https://streams.example.test/video.m3u8?token=public';
    expect(client.authenticatedPlaybackUrl(external), external);
  });
}
