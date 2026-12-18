int _int(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _double(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

String _string(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final text = value.toString().trim();
  return text.isEmpty ? fallback : text;
}

String _year(dynamic value) {
  final text = _string(value);
  return text.length >= 4 ? text.substring(0, 4) : text;
}

bool _bool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value.toLowerCase() == 'true' || value == '1';
  return fallback;
}

Map<String, dynamic> _map(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}

List<Map<String, dynamic>> _maps(dynamic value) {
  if (value is! List) return const <Map<String, dynamic>>[];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

List<String> _strings(dynamic value) {
  if (value is! List) return const <String>[];
  return value.map((item) => item.toString()).toList();
}

class MediaItem {
  const MediaItem({
    required this.id,
    required this.tmdbId,
    required this.title,
    this.originalTitle = '',
    this.year = '',
    this.type = 'movie',
    this.posterUrl = '',
    this.backdropUrl = '',
    this.overview = '',
    this.rating = 0,
    this.genres = const <String>[],
    this.selectedProvider = 'auto',
    this.workingProviders = const <String>[],
  });

  final String id;
  final int tmdbId;
  final String title;
  final String originalTitle;
  final String year;
  final String type;
  final String posterUrl;
  final String backdropUrl;
  final String overview;
  final double rating;
  final List<String> genres;
  final String selectedProvider;
  final List<String> workingProviders;

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawIdText = _string(rawId);
    final type = _string(json['type'], 'movie').toLowerCase();
    final tmdbId = _int(json['tmdb_id'], _int(rawId));
    final title = _string(
      json['title'] ?? json['name'] ?? json['original_title'],
      'Untitled',
    );
    final canonicalId = tmdbId > 0
        ? '${type == 'movie' ? 'movie' : 'tv'}:$tmdbId'
        : rawIdText;
    return MediaItem(
      id: rawIdText.contains(':')
          ? rawIdText
          : canonicalId.isNotEmpty
          ? canonicalId
          : title,
      tmdbId: tmdbId,
      title: title,
      originalTitle: _string(json['original_title'] ?? json['original_name']),
      year: _year(
        json['year'] ?? json['release_date'] ?? json['first_air_date'],
      ),
      type: type,
      posterUrl: _string(json['poster_url'] ?? json['poster']),
      backdropUrl: _string(json['backdrop_url'] ?? json['backdrop']),
      overview: _string(json['overview'] ?? json['description']),
      rating: _double(json['rating'] ?? json['vote_average']),
      genres: _strings(json['genres']),
      selectedProvider: _string(json['selected_provider'], 'auto'),
      workingProviders: _strings(json['working_providers']),
    );
  }

  Map<String, dynamic> toLibraryJson() => <String, dynamic>{
    'id': id,
    'tmdb_id': tmdbId,
    'title': title,
    'original_title': originalTitle,
    'year': year,
    'type': type,
    'poster_url': posterUrl,
    'backdrop_url': backdropUrl,
    'overview': overview,
    'selected_provider': selectedProvider,
  };

  bool get isMovie => type == 'movie';
  bool get isAnime => type == 'anime';
  String get typeLabel => isAnime
      ? 'ANIME'
      : isMovie
      ? 'FILM'
      : 'DİZİ';
}

class MediaHome {
  const MediaHome({this.hero, this.feeds = const <String, List<MediaItem>>{}});

  final MediaItem? hero;
  final Map<String, List<MediaItem>> feeds;

  factory MediaHome.fromJson(Map<String, dynamic> json) {
    const keys = <String>[
      'trending',
      'popular_movies',
      'popular_series',
      'popular_anime',
      'top_rated_movies',
      'top_rated_series',
    ];
    final feeds = <String, List<MediaItem>>{
      for (final key in keys)
        key: _maps(json[key]).map(MediaItem.fromJson).toList(),
    };
    MediaItem? hero;
    final rawHero = json['hero'];
    if (rawHero is Map) {
      hero = MediaItem.fromJson(Map<String, dynamic>.from(rawHero));
    } else if (feeds['trending']!.isNotEmpty) {
      hero = feeds['trending']!.first;
    }
    return MediaHome(hero: hero, feeds: feeds);
  }

  List<MediaItem> feed(String key) =>
      feeds[key] ?? feeds['trending'] ?? const <MediaItem>[];
}

class ServerStatus {
  const ServerStatus({
    this.version = '',
    this.libraryCount = 0,
    this.liveCount = 0,
    this.radioCount = 0,
    this.mediaCount = 0,
    this.providerCount = 0,
    this.tlsEnabled = false,
    this.multiUser = false,
  });

  final String version;
  final int libraryCount;
  final int liveCount;
  final int radioCount;
  final int mediaCount;
  final int providerCount;
  final bool tlsEnabled;
  final bool multiUser;

  factory ServerStatus.fromJson(Map<String, dynamic> json) => ServerStatus(
    version: _string(json['version']),
    libraryCount: _int(json['library_count']),
    liveCount: _int(json['live_channels_count']),
    radioCount: _int(json['radio_stations_count']),
    mediaCount: _int(json['local_media_count']),
    providerCount: _int(json['providers_count']),
    tlsEnabled: _bool(json['tls_enabled']),
    multiUser: _bool(json['multi_user']),
  );
}

class LiveChannel {
  const LiveChannel({
    required this.id,
    required this.name,
    this.group = '',
    this.logo = '',
    this.language = '',
    this.streamUrl = '',
    this.favorite = false,
    this.hidden = false,
    this.isSport = false,
    this.customName = '',
    this.customGroup = '',
    this.preferredSource = '',
  });

  final String id;
  final String name;
  final String group;
  final String logo;
  final String language;
  final String streamUrl;
  final bool favorite;
  final bool hidden;
  final bool isSport;
  final String customName;
  final String customGroup;
  final String preferredSource;

  factory LiveChannel.fromJson(Map<String, dynamic> json) => LiveChannel(
    id: _string(json['id']),
    name: _string(json['name'], _string(json['id'], 'Channel')),
    group: _string(json['clean_group'] ?? json['group']),
    logo: _string(json['logo']),
    language: _string(json['lang']),
    streamUrl: _string(json['stream_url']),
    favorite: _bool(json['favorite']),
    hidden: _bool(json['hidden']),
    isSport: _bool(json['is_sport']),
    customName: _string(json['custom_name']),
    customGroup: _string(json['custom_group']),
    preferredSource: _string(json['preferred_source']),
  );
}

class LiveChannelData {
  const LiveChannelData({
    this.channels = const <LiveChannel>[],
    this.groups = const <String>[],
  });

  final List<LiveChannel> channels;
  final List<String> groups;

  factory LiveChannelData.fromJson(Map<String, dynamic> json) {
    final groups = _maps(json['groups'])
        .map((group) => _string(group['name']))
        .where((name) => name.isNotEmpty)
        .toList();
    return LiveChannelData(
      channels: _maps(json['channels']).map(LiveChannel.fromJson).toList(),
      groups: groups,
    );
  }
}

class GuideProgram {
  const GuideProgram({
    required this.channelId,
    required this.title,
    this.description = '',
    this.startUnix = 0,
    this.stopUnix = 0,
  });

  final String channelId;
  final String title;
  final String description;
  final int startUnix;
  final int stopUnix;

  factory GuideProgram.fromJson(Map<String, dynamic> json) => GuideProgram(
    channelId: _string(json['channel_id'] ?? json['channel_key']),
    title: _string(json['title'], 'Program'),
    description: _string(json['description']),
    startUnix: _int(json['start_unix']),
    stopUnix: _int(json['stop_unix']),
  );
}

class GuideEntry {
  const GuideEntry({required this.channelId, this.now, this.next});

  final String channelId;
  final GuideProgram? now;
  final GuideProgram? next;

  factory GuideEntry.fromJson(Map<String, dynamic> json) {
    final now = json['now'];
    final next = json['next'];
    return GuideEntry(
      channelId: _string(json['channel_id'] ?? json['channel_key']),
      now: now is Map
          ? GuideProgram.fromJson(Map<String, dynamic>.from(now))
          : null,
      next: next is Map
          ? GuideProgram.fromJson(Map<String, dynamic>.from(next))
          : null,
    );
  }
}

class RadioStation {
  const RadioStation({
    required this.id,
    required this.name,
    this.genre = '',
    this.country = '',
    this.url = '',
    this.logo = '',
    this.enabled = true,
    this.builtin = false,
    this.codec = '',
    this.bitrate = 0,
    this.votes = 0,
    this.uuid = '',
  });

  final String id;
  final String name;
  final String genre;
  final String country;
  final String url;
  final String logo;
  final bool enabled;
  final bool builtin;
  final String codec;
  final int bitrate;
  final int votes;
  final String uuid;

  factory RadioStation.fromJson(Map<String, dynamic> json) => RadioStation(
    id: _string(json['id'] ?? json['stationuuid']),
    name: _string(json['name'], 'Radio'),
    genre: _string(json['genre']),
    country: _string(json['country']),
    url: _string(json['url'] ?? json['stream_url']),
    logo: _string(json['logo']),
    enabled: _bool(json['enabled'], true),
    builtin: _bool(json['builtin']),
    codec: _string(json['codec']),
    bitrate: _int(json['bitrate']),
    votes: _int(json['votes']),
    uuid: _string(json['stationuuid'] ?? json['uuid']),
  );
}

class RadioData {
  const RadioData({this.stations = const <RadioStation>[], this.count = 0});

  final List<RadioStation> stations;
  final int count;

  factory RadioData.fromJson(Map<String, dynamic> json) => RadioData(
    stations: _maps(json['stations']).map(RadioStation.fromJson).toList(),
    count: _int(json['count'], _maps(json['stations']).length),
  );
}

class MediaFile {
  const MediaFile({
    required this.id,
    required this.name,
    this.kind = 'audio',
    this.url = '',
    this.folder = '',
    this.sizeBytes = 0,
    this.deletable = false,
  });

  final String id;
  final String name;
  final String kind;
  final String url;
  final String folder;
  final int sizeBytes;
  final bool deletable;

  factory MediaFile.fromJson(Map<String, dynamic> json) => MediaFile(
    id: _string(json['id']),
    name: _string(json['name'], 'Media'),
    kind: _string(json['kind'], 'audio'),
    url: _string(json['url']),
    folder: _string(json['folder']),
    sizeBytes: _int(json['size_bytes']),
    deletable: _bool(json['deletable']),
  );
}

class MediaData {
  const MediaData({this.items = const <MediaFile>[], this.count = 0});

  final List<MediaFile> items;
  final int count;

  factory MediaData.fromJson(Map<String, dynamic> json) => MediaData(
    items: _maps(json['items']).map(MediaFile.fromJson).toList(),
    count: _int(json['count'], _maps(json['items']).length),
  );
}

class ProviderInfo {
  const ProviderInfo({
    required this.id,
    required this.name,
    this.title = '',
    this.category = '',
    this.icon = 'bolt',
    this.domain = '',
  });

  final String id;
  final String name;
  final String title;
  final String category;
  final String icon;
  final String domain;

  factory ProviderInfo.fromJson(Map<String, dynamic> json) => ProviderInfo(
    id: _string(json['id']),
    name: _string(json['name']),
    title: _string(json['title'], _string(json['name'])),
    category: _string(json['category']),
    icon: _string(json['icon'], 'bolt'),
    domain: _string(json['domain']),
  );
}

class YouTubeVideo {
  const YouTubeVideo({
    required this.id,
    required this.title,
    this.channel = '',
    this.channelId = '',
    this.channelThumbnail = '',
    this.thumbnail = '',
    this.duration = '',
    this.publishedText = '',
  });

  final String id;
  final String title;
  final String channel;
  final String channelId;
  final String channelThumbnail;
  final String thumbnail;
  final String duration;
  final String publishedText;

  factory YouTubeVideo.fromJson(Map<String, dynamic> json) => YouTubeVideo(
    id: _string(json['id'] ?? json['video_id']),
    title: _string(json['title'], 'YouTube video'),
    channel: _string(json['channel'] ?? json['author']),
    channelId: _string(json['channel_id']),
    channelThumbnail: _string(json['channel_thumbnail']),
    thumbnail: _string(json['thumbnail']),
    duration: _string(json['duration']),
    publishedText: _string(json['published_text']),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'channel': channel,
    'channel_id': channelId,
    'channel_thumbnail': channelThumbnail,
    'thumbnail': thumbnail,
    'duration': duration,
    'published_text': publishedText,
  };
}

class MusicTrack {
  const MusicTrack({
    required this.videoId,
    required this.title,
    this.author = '',
    this.durationSeconds = 0,
    this.streamUrl = '',
    this.thumbnail = '',
    this.webUrl = '',
  });

  final String videoId;
  final String title;
  final String author;
  final int durationSeconds;
  final String streamUrl;
  final String thumbnail;
  final String webUrl;

  factory MusicTrack.fromJson(Map<String, dynamic> json) {
    final nested = json['track'];
    final value = nested is Map ? Map<String, dynamic>.from(nested) : json;
    return MusicTrack(
      videoId: _string(value['video_id'] ?? value['id']),
      title: _string(value['title'], 'Music'),
      author: _string(value['author'] ?? value['channel']),
      durationSeconds: _int(value['duration_seconds'] ?? value['duration']),
      streamUrl: _string(value['stream_url']),
      thumbnail: _string(value['thumbnail']),
      webUrl: _string(value['web_url']),
    );
  }
}

class StreamSource {
  const StreamSource({
    this.providerId = '',
    this.providerName = '',
    this.name = '',
    this.title = '',
    this.url = '',
    this.quality = '',
    this.format = '',
    this.audioType = '',
    this.audioLabel = '',
    this.availableQualities = const <String>[],
    this.index = 0,
    this.alive = false,
    this.healthStatus = '',
    this.latencyMs = 0,
  });

  final String providerId;
  final String providerName;
  final String name;
  final String title;
  final String url;
  final String quality;
  final String format;
  final String audioType;
  final String audioLabel;
  final List<String> availableQualities;
  final int index;
  final bool alive;
  final String healthStatus;
  final int latencyMs;

  factory StreamSource.fromJson(Map<String, dynamic> json) => StreamSource(
    providerId: _string(json['provider_id']),
    providerName: _string(json['provider_name']),
    name: _string(json['name'] ?? json['label']),
    title: _string(json['title'] ?? json['label']),
    url: _string(json['url']),
    quality: _string(json['quality']),
    format: _string(json['format']),
    audioType: _string(json['audio_type']),
    audioLabel: _string(json['audio_label']),
    availableQualities: _strings(json['available_qualities']),
    index: _int(json['index']),
    alive: _bool(json['alive']),
    healthStatus: _string(json['health_status']),
    latencyMs: _int(json['latency_ms']),
  );
}

class CastMember {
  const CastMember({
    required this.id,
    required this.name,
    this.character = '',
    this.profileUrl = '',
  });
  final int id;
  final String name;
  final String character;
  final String profileUrl;

  factory CastMember.fromJson(Map<String, dynamic> json) => CastMember(
    id: _int(json['id']),
    name: _string(json['name']),
    character: _string(json['character']),
    profileUrl: _string(json['profile_url']),
  );
}

class SeasonInfo {
  const SeasonInfo({
    required this.number,
    this.name = '',
    this.episodeCount = 0,
  });
  final int number;
  final String name;
  final int episodeCount;

  factory SeasonInfo.fromJson(Map<String, dynamic> json) => SeasonInfo(
    number: _int(json['season_number'] ?? json['number']),
    name: _string(json['name']),
    episodeCount: _int(json['episode_count']),
  );
}

class EpisodeInfo {
  const EpisodeInfo({
    required this.number,
    this.season = 1,
    this.name = '',
    this.overview = '',
    this.imageUrl = '',
  });
  final int number;
  final int season;
  final String name;
  final String overview;
  final String imageUrl;

  factory EpisodeInfo.fromJson(Map<String, dynamic> json) {
    final still = _string(json['still_path']);
    return EpisodeInfo(
      number: _int(json['episode_number'] ?? json['number']),
      season: _int(json['season_number'] ?? json['season']),
      name: _string(json['name'] ?? json['title'], 'Episode'),
      overview: _string(json['overview']),
      imageUrl: still.startsWith('http')
          ? still
          : still.isEmpty
          ? ''
          : 'https://image.tmdb.org/t/p/w300$still',
    );
  }
}

class MediaDetails {
  const MediaDetails({
    required this.item,
    this.runtime = 0,
    this.director = '',
    this.trailerKey = '',
    this.cast = const <CastMember>[],
    this.seasons = const <SeasonInfo>[],
    this.episodes = const <EpisodeInfo>[],
    this.recommendations = const <MediaItem>[],
  });

  final MediaItem item;
  final int runtime;
  final String director;
  final String trailerKey;
  final List<CastMember> cast;
  final List<SeasonInfo> seasons;
  final List<EpisodeInfo> episodes;
  final List<MediaItem> recommendations;

  factory MediaDetails.fromJson(Map<String, dynamic> json) => MediaDetails(
    item: MediaItem.fromJson(json),
    runtime: _int(json['runtime']),
    director: _string(json['director']),
    trailerKey: _string(json['trailer_key']),
    cast: _maps(json['cast']).map(CastMember.fromJson).toList(),
    seasons: _maps(json['seasons']).map(SeasonInfo.fromJson).toList(),
    episodes: _maps(
      json['episodes'] ?? json['first_episodes'],
    ).map(EpisodeInfo.fromJson).toList(),
    recommendations: _maps(
      json['recommendations'],
    ).map(MediaItem.fromJson).toList(),
  );
}
