import 'package:flutter_test/flutter_test.dart';

import '../lib/src/models/atlas_models.dart';

void main() {
  test('parses a TMDB catalog item', () {
    final item = MediaItem.fromJson(<String, dynamic>{
      'id': 550,
      'title': 'Fight Club',
      'type': 'movie',
      'year': '1999',
      'poster_url': 'https://example.test/poster.jpg',
      'rating': 8.4,
    });

    expect(item.id, 'movie:550');
    expect(item.tmdbId, 550);
    expect(item.title, 'Fight Club');
    expect(item.year, '1999');
    expect(item.rating, 8.4);
    expect(item.isMovie, isTrue);
  });

  test('normalizes series IDs to the server library format', () {
    final item = MediaItem.fromJson(<String, dynamic>{
      'id': 1396,
      'title': 'Breaking Bad',
      'type': 'series',
    });

    expect(item.id, 'tv:1396');
  });

  test('parses a saved library item', () {
    final item = MediaItem.fromJson(<String, dynamic>{
      'id': 'tv:1396',
      'tmdb_id': 1396,
      'title': 'Breaking Bad',
      'type': 'series',
      'selected_provider': 'auto',
    });

    expect(item.id, 'tv:1396');
    expect(item.tmdbId, 1396);
    expect(item.type, 'series');
    expect(item.selectedProvider, 'auto');
  });

  test('parses live guide now and next programs', () {
    final entry = GuideEntry.fromJson(<String, dynamic>{
      'channel_id': 'tv:TRT1.tr',
      'now': <String, dynamic>{
        'title': 'News',
        'start_unix': 1700000000,
        'stop_unix': 1700003600,
      },
      'next': <String, dynamic>{'title': 'Documentary'},
    });

    expect(entry.channelId, 'tv:TRT1.tr');
    expect(entry.now?.title, 'News');
    expect(entry.next?.title, 'Documentary');
  });

  test('parses wrapped and flat music resolve responses', () {
    const trackJson = <String, dynamic>{
      'video_id': 'abc123',
      'title': 'Song',
      'author': 'Artist',
      'duration_seconds': 212,
      'stream_url': 'https://atlas.example.test/api/music/stream/abc123',
    };

    final wrapped = MusicTrack.fromJson(<String, dynamic>{
      'status': 'ok',
      'track': trackJson,
    });
    final flat = MusicTrack.fromJson(trackJson);

    expect(wrapped.videoId, 'abc123');
    expect(wrapped.durationSeconds, 212);
    expect(wrapped.streamUrl, flat.streamUrl);
  });

  test('keeps channel preference fields when toggling favorites', () {
    final channel = LiveChannel.fromJson(<String, dynamic>{
      'id': 'tv:TRT1.tr',
      'name': 'TRT 1',
      'favorite': false,
      'hidden': true,
      'custom_name': 'My channel',
      'custom_group': 'Favorites',
      'preferred_source': 'https://streams.example.test/main.m3u8',
    });

    expect(channel.hidden, isTrue);
    expect(channel.customName, 'My channel');
    expect(channel.customGroup, 'Favorites');
    expect(channel.preferredSource, 'https://streams.example.test/main.m3u8');
  });

  test('retains live source health metadata', () {
    final source = StreamSource.fromJson(<String, dynamic>{
      'index': 2,
      'name': 'Backup',
      'quality': '1080p',
      'alive': true,
      'health_status': 'ok',
      'latency_ms': 42,
    });

    expect(source.index, 2);
    expect(source.alive, isTrue);
    expect(source.healthStatus, 'ok');
    expect(source.latencyMs, 42);

    final choice = StreamSource.fromJson(<String, dynamic>{
      'label': 'Backup mirror',
      'url': 'https://streams.example.test/backup.m3u8',
    });
    expect(choice.name, 'Backup mirror');
    expect(choice.title, 'Backup mirror');
  });
}
