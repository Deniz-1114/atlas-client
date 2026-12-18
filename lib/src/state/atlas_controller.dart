import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../api/api_client.dart';
import '../models/atlas_models.dart';

class PlayableLink {
  const PlayableLink({
    required this.title,
    required this.url,
    this.subtitle = '',
    this.imageUrl = '',
    this.isLive = false,
    this.isAudio = false,
    this.audioLabel = '',
    this.subtitleLabel = '',
    this.qualityLabel = '',
  });

  final String title;
  final String subtitle;
  final String url;
  final String imageUrl;
  final bool isLive;
  final bool isAudio;
  final String audioLabel;
  final String subtitleLabel;
  final String qualityLabel;
}

class AtlasController extends ChangeNotifier {
  AtlasController({ApiClient? api})
    : api =
          api ??
          ApiClient(baseUrl: const String.fromEnvironment('ATLAS_SERVER_URL'));

  ApiClient api;
  String adminToken = '';
  String sessionToken = '';
  String username = '';

  int selectedTab = 0;
  int accentIndex = 0;
  bool isDark = true;

  bool initialized = false;
  // Catalog failures are shown separately and must not override a successful
  // /api/status health check.
  bool get isOnline => status != null;
  String? serverError;
  ServerStatus? status;
  MediaHome? home;
  String? homeError;

  List<MediaItem> libraryItems = <MediaItem>[];
  List<LiveChannel> channels = <LiveChannel>[];
  List<String> channelGroups = <String>[];
  List<RadioStation> radioStations = <RadioStation>[];
  List<MediaFile> mediaFiles = <MediaFile>[];
  List<ProviderInfo> providers = <ProviderInfo>[];

  PlayableLink? nowPlaying;

  VideoPlayerController? _playbackController;
  bool _playbackLoading = false;
  String? _playbackError;
  int _playbackGeneration = 0;
  VideoPlayerValue? _lastPlaybackValue;

  VideoPlayerController? get playbackController => _playbackController;
  bool get isPlaybackLoading => _playbackLoading;
  String? get playbackError => _playbackError;
  bool get isPlaybackPlaying => _playbackController?.value.isPlaying ?? false;
  bool get isPlaybackBuffering =>
      _playbackController?.value.isBuffering ?? false;

  Future<void> initialize() async {
    if (initialized) return;
    initialized = true;
    await refreshStatus();
    await Future.wait<void>(<Future<void>>[
      loadHome(),
      loadLibrary(),
      loadProviders(),
    ]);
    // These catalogs can be large or slow. Load them without blocking the
    // first frame; each screen also refreshes its own catalog when opened.
    loadChannels();
    loadRadio();
    loadMedia();
  }

  Future<void> refreshStatus() async {
    try {
      final data = await api.getMap('/api/status');
      status = ServerStatus.fromJson(data);
      serverError = null;
    } catch (error) {
      status = null;
      serverError = errorText(error);
    }
    notifyListeners();
  }

  Future<void> loadHome() async {
    try {
      final data = await api.getMap('/api/tmdb/home');
      home = MediaHome.fromJson(data);
      homeError = null;
    } catch (error) {
      homeError = errorText(error);
    }
    notifyListeners();
  }

  Future<void> loadLibrary() async {
    try {
      final values = await api.getList('/api/library');
      libraryItems = _mediaList(values);
    } catch (error) {
      serverError = errorText(error);
    }
    notifyListeners();
  }

  Future<void> loadChannels() async {
    try {
      final data = await api.getMap('/api/live/channels');
      final catalog = LiveChannelData.fromJson(data);
      channels = catalog.channels;
      channelGroups = catalog.groups;
    } catch (error) {
      serverError = errorText(error);
    }
    notifyListeners();
  }

  Future<void> loadRadio() async {
    try {
      final data = await api.getMap('/api/radio');
      radioStations = RadioData.fromJson(data).stations;
    } catch (error) {
      serverError = errorText(error);
    }
    notifyListeners();
  }

  Future<void> loadMedia() async {
    try {
      final data = await api.getMap('/api/media');
      mediaFiles = MediaData.fromJson(data).items;
    } catch (error) {
      serverError = errorText(error);
    }
    notifyListeners();
  }

  Future<void> loadProviders() async {
    try {
      final values = await api.getList('/api/providers');
      providers = values
          .whereType<Map>()
          .map(
            (value) => ProviderInfo.fromJson(Map<String, dynamic>.from(value)),
          )
          .toList();
    } catch (error) {
      serverError = errorText(error);
    }
    notifyListeners();
  }

  void selectTab(int index) {
    selectedTab = index;
    notifyListeners();
    if (index == 3 && channels.isEmpty) loadChannels();
    if (index == 4 && radioStations.isEmpty) loadRadio();
    if (index == 4 && mediaFiles.isEmpty) loadMedia();
    if (index == 5 && providers.isEmpty) loadProviders();
  }

  void setDark(bool value) {
    isDark = value;
    notifyListeners();
  }

  void setAccent(int index) {
    accentIndex = index < 0
        ? 0
        : index > 3
        ? 3
        : index;
    notifyListeners();
  }

  Future<void> setServer(String url, {String? token}) async {
    final cleanUrl = ApiClient.validateBaseUrl(url);
    adminToken = token ?? adminToken;
    sessionToken = '';
    username = '';
    api = ApiClient(baseUrl: cleanUrl, adminToken: adminToken);
    status = null;
    home = null;
    homeError = null;
    libraryItems = <MediaItem>[];
    channels = <LiveChannel>[];
    channelGroups = <String>[];
    radioStations = <RadioStation>[];
    mediaFiles = <MediaFile>[];
    providers = <ProviderInfo>[];
    clearPlayer();
    initialized = false;
    serverError = null;
    notifyListeners();
    await initialize();
  }

  Future<void> setAdminToken(String token) async {
    adminToken = token.trim();
    api = ApiClient(
      baseUrl: api.baseUrl,
      adminToken: adminToken,
      sessionToken: sessionToken,
    );
    await refreshStatus();
  }

  Future<void> login(String user, String password) async {
    final data = await api.postMap(
      '/api/auth/login',
      body: <String, dynamic>{'username': user.trim(), 'password': password},
    );
    sessionToken = data['token']?.toString() ?? '';
    if (sessionToken.isEmpty) {
      throw const ApiException('The server did not return a session token.');
    }
    username = user.trim();
    api = ApiClient(
      baseUrl: api.baseUrl,
      adminToken: adminToken,
      sessionToken: sessionToken,
    );
    serverError = null;
    initialized = false;
    await initialize();
  }

  Future<void> logout() async {
    try {
      await api.postMap('/api/auth/logout');
    } finally {
      sessionToken = '';
      username = '';
      api = ApiClient(baseUrl: api.baseUrl, adminToken: adminToken);
      clearPlayer();
      libraryItems = <MediaItem>[];
      notifyListeners();
    }
  }

  static bool _sameMedia(MediaItem a, MediaItem b) {
    if (a.tmdbId <= 0 || b.tmdbId <= 0) return a.id == b.id;
    if (a.tmdbId != b.tmdbId) return false;
    return a.type == b.type || (a.type != 'movie' && b.type != 'movie');
  }

  bool inLibrary(MediaItem item) {
    return libraryItems.any((saved) => _sameMedia(saved, item));
  }

  Future<void> addToLibrary(MediaItem item) async {
    final response = await api.postMap(
      '/api/library/add',
      body: item.toLibraryJson(),
    );
    final rawItem = response['item'];
    if (rawItem is Map) {
      final saved = MediaItem.fromJson(Map<String, dynamic>.from(rawItem));
      libraryItems = <MediaItem>[
        saved,
        ...libraryItems.where((entry) => !_sameMedia(entry, saved)),
      ];
    } else {
      await loadLibrary();
    }
    notifyListeners();
  }

  Future<void> removeFromLibrary(MediaItem item) async {
    await api.postMap(
      '/api/library/remove',
      body: <String, dynamic>{'id': item.id},
    );
    libraryItems = libraryItems
        .where((entry) => !_sameMedia(entry, item))
        .toList();
    notifyListeners();
  }

  Future<List<MediaItem>> searchMedia(String query) async {
    final values = await api.getList(
      '/api/search',
      query: <String, dynamic>{'q': query},
    );
    return _mediaList(values);
  }

  Future<MediaDetails> getDetails(MediaItem item) async {
    final data = await api.getMap(
      '/api/tmdb/details',
      query: <String, dynamic>{'id': item.tmdbId, 'type': item.type},
    );
    return MediaDetails.fromJson(data);
  }

  Future<List<EpisodeInfo>> getSeason(MediaItem item, int season) async {
    final data = await api.getMap(
      '/api/tmdb/season',
      query: <String, dynamic>{'id': item.tmdbId, 'season': season},
    );
    return (data['episodes'] as List? ?? const <dynamic>[])
        .whereType<Map>()
        .map((value) => EpisodeInfo.fromJson(Map<String, dynamic>.from(value)))
        .toList();
  }

  Future<List<StreamSource>> getSources(
    MediaItem item, {
    int season = 1,
    int episode = 1,
  }) async {
    final data = await api.getMap(
      '/api/sources',
      query: <String, dynamic>{
        'type': item.type,
        'tmdb_id': item.tmdbId,
        'title': item.title,
        'original_title': item.originalTitle,
        'year': item.year,
        'season': season,
        'episode': episode,
      },
    );
    final sources = <StreamSource>[];
    for (final value in data['sources'] as List? ?? const <dynamic>[]) {
      if (value is! Map) continue;
      final raw = Map<String, dynamic>.from(value);
      final source = StreamSource.fromJson(raw);
      if (source.url.isEmpty) {
        raw['url'] = api.buildUrl('/stream/resolve', <String, dynamic>{
          'type': item.type,
          'tmdb_id': item.tmdbId,
          'title': item.title,
          'original_title': item.originalTitle,
          'year': item.year,
          'season': season,
          'episode': episode,
          'provider': source.providerId,
          'audio': source.audioType,
          'quality': source.quality,
        }).toString();
      }
      sources.add(StreamSource.fromJson(raw));
    }
    return sources;
  }

  Future<List<StreamSource>> getLiveSources(String channelId) async {
    // /api/live/sources?id=... contains health probes but deliberately omits
    // stream URLs. The path form returns the same SourceChoice list used by
    // the server's M3U player, including its stable src indexes.
    final data = await api.getMap(
      '/api/live/sources/${Uri.encodeComponent(channelId)}',
    );
    final sources = <StreamSource>[];
    final values = data['sources'] as List? ?? const <dynamic>[];
    for (var index = 0; index < values.length; index++) {
      final value = values[index];
      if (value is! Map) continue;
      final raw = Map<String, dynamic>.from(value);
      raw['index'] = index;
      raw['url'] = api.buildUrl('/live/stream', <String, dynamic>{
        'id': channelId,
        'src': index,
      }).toString();
      sources.add(StreamSource.fromJson(raw));
    }
    return sources;
  }

  Future<List<GuideEntry>> getLiveGuide() async {
    final data = await api.getMap('/api/live/epg');
    return (data['items'] as List? ?? const <dynamic>[])
        .whereType<Map>()
        .map((value) => GuideEntry.fromJson(Map<String, dynamic>.from(value)))
        .toList();
  }

  Future<void> setChannelFavorite(LiveChannel channel, bool favorite) async {
    await api.jsonRequest(
      'PUT',
      '/api/live/prefs/${Uri.encodeComponent(channel.id)}',
      jsonBody: <String, dynamic>{
        'hidden': channel.hidden,
        'favorite': favorite,
        'custom_name': channel.customName,
        'custom_group': channel.customGroup,
        'preferred_source': channel.preferredSource,
      },
    );
    await loadChannels();
  }

  Future<List<YouTubeVideo>> searchYouTube(String query) async {
    final values = await api.getList(
      '/api/youtube/search',
      query: <String, dynamic>{'q': query},
    );
    return values
        .whereType<Map>()
        .map((value) => YouTubeVideo.fromJson(Map<String, dynamic>.from(value)))
        .toList();
  }

  Future<List<MusicTrack>> searchMusic(String query) async {
    final data = await api.getMap(
      '/api/music/search',
      query: <String, dynamic>{'q': query, 'limit': 12},
    );
    return (data['results'] as List? ?? const <dynamic>[])
        .whereType<Map>()
        .map((value) => MusicTrack.fromJson(Map<String, dynamic>.from(value)))
        .toList();
  }

  Future<MusicTrack> resolveMusic(String videoId) async {
    final data = await api.getMap(
      '/api/music/resolve',
      query: <String, dynamic>{'id': videoId},
    );
    return MusicTrack.fromJson(data);
  }

  Future<String> resolveYouTube(String videoId) async {
    final data = await api.getMap(
      '/api/youtube/stream',
      query: <String, dynamic>{'id': videoId},
    );
    return data['url']?.toString() ?? '';
  }

  Future<void> addRadioStation({
    required String name,
    required String url,
    String genre = '',
    String country = '',
  }) async {
    await api.postMap(
      '/api/radio',
      body: <String, dynamic>{
        'name': name,
        'url': url,
        'genre': genre,
        'country': country,
      },
    );
    await loadRadio();
  }

  Future<void> deleteMedia(String id) async {
    await api.jsonRequest('DELETE', '/api/media/${Uri.encodeComponent(id)}');
    await loadMedia();
  }

  void play(PlayableLink link) {
    unawaited(_startPlayback(link));
  }

  Future<void> _startPlayback(PlayableLink link) async {
    final generation = ++_playbackGeneration;
    _releasePlaybackController();
    nowPlaying = link;
    _playbackLoading = true;
    _playbackError = null;
    notifyListeners();

    try {
      final uri = Uri.tryParse(link.url);
      if (uri == null || !uri.hasScheme) {
        throw const FormatException('The playback URL is invalid.');
      }
      final next = VideoPlayerController.networkUrl(uri);
      _playbackController = next;
      next.addListener(_onPlaybackChanged);
      await next.initialize();
      if (generation != _playbackGeneration ||
          !identical(_playbackController, next)) {
        return;
      }
      _playbackLoading = false;
      notifyListeners();
      await next.play();
    } catch (error) {
      if (generation == _playbackGeneration) {
        _playbackLoading = false;
        _playbackError = errorText(error);
        notifyListeners();
      }
    }
  }

  void _onPlaybackChanged() {
    final player = _playbackController;
    if (player == null) return;
    final value = player.value;
    final previous = _lastPlaybackValue;
    if (previous != null &&
        previous.isPlaying == value.isPlaying &&
        previous.isBuffering == value.isBuffering &&
        previous.hasError == value.hasError &&
        previous.errorDescription == value.errorDescription &&
        previous.isInitialized == value.isInitialized) {
      return;
    }
    _lastPlaybackValue = value;
    notifyListeners();
  }

  void _releasePlaybackController() {
    final previous = _playbackController;
    _playbackController = null;
    _lastPlaybackValue = null;
    if (previous == null) return;
    previous.removeListener(_onPlaybackChanged);
    previous.dispose();
  }

  void clearPlayer() {
    ++_playbackGeneration;
    _releasePlaybackController();
    nowPlaying = null;
    _playbackLoading = false;
    _playbackError = null;
    notifyListeners();
  }

  void togglePlayback() {
    final player = _playbackController;
    if (player == null || !player.value.isInitialized) return;
    if (player.value.isPlaying) {
      player.pause();
    } else {
      player.play();
    }
  }

  void seekPlayback(Duration position) {
    final player = _playbackController;
    if (player == null || !player.value.isInitialized) return;
    final duration = player.value.duration;
    var target = position < Duration.zero ? Duration.zero : position;
    if (duration > Duration.zero && target > duration) target = duration;
    player.seekTo(target);
  }

  void skipPlayback(Duration offset) {
    final player = _playbackController;
    if (player == null || !player.value.isInitialized) return;
    seekPlayback(player.value.position + offset);
  }

  void setPlaybackVolume(double volume) {
    final safeVolume = volume < 0
        ? 0.0
        : volume > 1
        ? 1.0
        : volume;
    _playbackController?.setVolume(safeVolume);
  }

  void setPlaybackSpeed(double speed) {
    final safeSpeed = speed < 0.25
        ? 0.25
        : speed > 2
        ? 2.0
        : speed;
    _playbackController?.setPlaybackSpeed(safeSpeed);
  }

  void retryPlayback() {
    final link = nowPlaying;
    if (link != null) play(link);
  }

  @override
  void dispose() {
    ++_playbackGeneration;
    _releasePlaybackController();
    super.dispose();
  }

  static List<MediaItem> _mediaList(List<dynamic> values) {
    return values
        .whereType<Map>()
        .map((value) => MediaItem.fromJson(Map<String, dynamic>.from(value)))
        .toList();
  }
}

String errorText(Object error) {
  if (error is ApiException) return error.message;
  final text = error.toString();
  return text.startsWith('Exception:') ? text.substring(10) : text;
}

// Keep errors readable in snackbars instead of exposing an Exception prefix.
