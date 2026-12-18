import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../utils/formatters.dart';
import '../widgets/atlas_widgets.dart';
import '../widgets/player_sheet.dart';
import 'settings_dialog.dart';

class YouTubeMusicScreen extends StatefulWidget {
  const YouTubeMusicScreen({super.key, required this.controller});

  final AtlasController controller;

  @override
  State<YouTubeMusicScreen> createState() => _YouTubeMusicScreenState();
}

class _YouTubeMusicScreenState extends State<YouTubeMusicScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _music = false;
  bool _searching = false;
  String? _error;
  String _query = '';
  List<YouTubeVideo> _videos = <YouTubeVideo>[];
  List<MusicTrack> _tracks = <MusicTrack>[];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    final query = value.trim();
    setState(() {
      _query = query;
      _error = null;
    });
    if (query.isEmpty) {
      setState(() {
        _videos = <YouTubeVideo>[];
        _tracks = <MusicTrack>[];
      });
      return;
    }
    setState(() => _searching = true);
    try {
      if (_music) {
        _tracks = await widget.controller.searchMusic(query);
      } else {
        _videos = await widget.controller.searchYouTube(query);
      }
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final hasQuery = _query.isNotEmpty;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 900;
        final padding = wide ? 64.0 : 20.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            padding,
            wide ? 28 : 20,
            padding,
            wide ? 158 : 100,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'YouTube & Music',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Watch videos and listen to music through Atlas',
                style: TextStyle(color: context.atlas.muted),
              ),
              const SizedBox(height: 24),
              SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('YouTube'),
                    icon: Icon(Icons.play_circle_outline),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Music'),
                    icon: Icon(Icons.music_note_outlined),
                  ),
                ],
                selected: <bool>{_music},
                onSelectionChanged: (selection) {
                  setState(() {
                    _music = selection.first;
                    _error = null;
                  });
                  if (_query.isNotEmpty) _search(_query);
                },
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _searchController,
                onSubmitted: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: _music
                      ? 'Search songs, artists or albums'
                      : 'Search YouTube',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
                onChanged: (value) {
                  if (value.isEmpty && _query.isNotEmpty) _search('');
                  setState(() {});
                },
              ),
              const SizedBox(height: 26),
              if (!hasQuery)
                AtlasEmptyState(
                  icon: _music
                      ? Icons.music_note_outlined
                      : Icons.play_circle_outline,
                  title: _music
                      ? 'Find your next favorite song'
                      : 'Find something to watch',
                  message: _music
                      ? 'Search for a song or artist. Atlas will resolve an ad-free audio stream.'
                      : 'Search YouTube and play videos without leaving Atlas.',
                )
              else if (_error != null)
                AtlasErrorState(
                  message: _error!,
                  onRetry: () => _search(_query),
                  onSettings: () => showAtlasSettings(context, controller),
                )
              else if (_searching)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(50),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_music && _tracks.isEmpty)
                const AtlasEmptyState(
                  icon: Icons.music_off_outlined,
                  title: 'No music found',
                  message: 'Try a different song or artist.',
                )
              else if (!_music && _videos.isEmpty)
                const AtlasEmptyState(
                  icon: Icons.search_off,
                  title: 'No videos found',
                  message: 'Try a different search.',
                )
              else if (_music)
                _MusicResults(
                  tracks: _tracks,
                  onPlay: (track) => playMusic(context, controller, track),
                )
              else
                _VideoResults(
                  videos: _videos,
                  onPlay: (video) => playYouTube(context, controller, video),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _VideoResults extends StatelessWidget {
  const _VideoResults({required this.videos, required this.onPlay});
  final List<YouTubeVideo> videos;
  final ValueChanged<YouTubeVideo> onPlay;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _crossAxisCount(context),
        crossAxisSpacing: 14,
        mainAxisSpacing: 20,
        childAspectRatio: 1.25,
      ),
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
        return InkWell(
          onTap: () => onPlay(video),
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.atlas.surfaceHigh,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AtlasNetworkImage(
                          video.thumbnail,
                          icon: Icons.play_circle_outline,
                        ),
                      ),
                    ),
                    if (video.duration.isNotEmpty)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            video.duration,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Icon(
                        Icons.play_circle_fill,
                        color: Colors.white.withOpacity(0.9),
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Text(
                video.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                <String>[
                  if (video.channel.isNotEmpty) video.channel,
                  if (video.publishedText.isNotEmpty) video.publishedText,
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.atlas.muted, fontSize: 11),
              ),
            ],
          ),
        );
      },
    );
  }

  int _crossAxisCount(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width > 1200) return 4;
    if (width > 850) return 3;
    if (width > 520) return 2;
    return 1;
  }
}

class _MusicResults extends StatelessWidget {
  const _MusicResults({required this.tracks, required this.onPlay});
  final List<MusicTrack> tracks;
  final ValueChanged<MusicTrack> onPlay;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tracks.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final track = tracks[index];
        return Container(
          decoration: BoxDecoration(
            color: context.atlas.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.atlas.outline),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            leading: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: context.atlas.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: AtlasNetworkImage(track.thumbnail, icon: Icons.music_note),
            ),
            title: Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              <String>[
                track.author,
                if (track.durationSeconds > 0)
                  formatDuration(track.durationSeconds),
              ].where((value) => value.isNotEmpty).join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: 'Play music',
              onPressed: () => onPlay(track),
              icon: Icon(
                Icons.play_circle_fill,
                color: context.atlas.primary,
                size: 30,
              ),
            ),
          ),
        );
      },
    );
  }
}
