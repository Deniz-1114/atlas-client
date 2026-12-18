import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart' show Sliver;

import '../models/atlas_models.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../widgets/atlas_widgets.dart';
import '../widgets/player_sheet.dart';
import 'settings_dialog.dart';

class MediaDetailsScreen extends StatefulWidget {
  const MediaDetailsScreen({
    super.key,
    required this.controller,
    required this.item,
  });

  final AtlasController controller;
  final MediaItem item;

  @override
  State<MediaDetailsScreen> createState() => _MediaDetailsScreenState();
}

class _MediaDetailsScreenState extends State<MediaDetailsScreen> {
  late Future<MediaDetails> _details;
  int _season = 1;
  Future<List<EpisodeInfo>>? _episodes;

  @override
  void initState() {
    super.initState();
    _details = widget.controller.getDetails(widget.item).then((details) {
      if (details.episodes.isEmpty && widget.item.type != 'movie') {
        for (final season in details.seasons) {
          if (season.number <= 0) continue;
          _season = season.number;
          _episodes = widget.controller.getSeason(widget.item, season.number);
          break;
        }
      }
      return details;
    });
  }

  void _selectSeason(int season) {
    setState(() {
      _season = season;
      _episodes = widget.controller.getSeason(widget.item, season);
    });
  }

  Future<void> _toggleLibrary(MediaDetails details) async {
    final saved = widget.controller.inLibrary(details.item);
    try {
      if (saved) {
        await widget.controller.removeFromLibrary(details.item);
      } else {
        await widget.controller.addToLibrary(details.item);
      }
      if (!mounted) return;
      setState(() {});
      showAtlasMessage(
        context,
        saved ? 'Removed from My List.' : 'Added to My List.',
      );
    } catch (error) {
      if (mounted) showAtlasMessage(context, error.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<MediaDetails>(
        future: _details,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return AtlasErrorState(
              message: snapshot.error.toString(),
              onRetry: () => setState(
                () => _details = widget.controller.getDetails(widget.item),
              ),
              onSettings: () => showAtlasSettings(context, widget.controller),
            );
          }
          final details = snapshot.data!;
          final item = details.item;
          final saved = widget.controller.inLibrary(item);
          return CustomScrollView(
            slivers: <Sliver>[
              SliverAppBar(
                expandedHeight: 330,
                pinned: true,
                backgroundColor: context.atlas.background,
                leading: IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      AtlasNetworkImage(
                        item.backdropUrl.isNotEmpty
                            ? item.backdropUrl
                            : item.posterUrl,
                        icon: Icons.movie_creation_outlined,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Colors.transparent,
                              context.atlas.background,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            width: 148,
                            height: 222,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: context.atlas.surfaceHigh,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: AtlasNetworkImage(
                              item.posterUrl,
                              icon: Icons.movie_outlined,
                            ),
                          ),
                          const SizedBox(width: 22),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    item.typeLabel,
                                    style: TextStyle(
                                      color: context.atlas.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    item.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          height: 1.15,
                                        ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    <String>[
                                      if (item.year.isNotEmpty) item.year,
                                      if (details.runtime > 0)
                                        '${details.runtime} min',
                                      if (item.rating > 0)
                                        '★ ${item.rating.toStringAsFixed(1)}',
                                    ].join('  ·  '),
                                    style: TextStyle(
                                      color: context.atlas.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Wrap(
                                    spacing: 9,
                                    runSpacing: 9,
                                    children: <Widget>[
                                      FilledButton.icon(
                                        onPressed: () => playMedia(
                                          context,
                                          widget.controller,
                                          item,
                                          season: _season,
                                          episode: 1,
                                        ),
                                        icon: const Icon(Icons.play_arrow),
                                        label: const Text('Play'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _toggleLibrary(details),
                                        icon: Icon(
                                          saved ? Icons.check : Icons.add,
                                        ),
                                        label: Text(
                                          saved ? 'In My List' : 'My List',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      if (item.genres.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: item.genres
                              .map(
                                (genre) => Chip(
                                  label: Text(genre),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              )
                              .toList(),
                        ),
                      const SizedBox(height: 20),
                      Text(
                        'Overview',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.overview.isEmpty
                            ? 'No overview is available for this title.'
                            : item.overview,
                        style: TextStyle(
                          color: context.atlas.muted,
                          height: 1.6,
                        ),
                      ),
                      if (details.director.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 14),
                        Text(
                          'Director: ${details.director}',
                          style: TextStyle(color: context.atlas.muted),
                        ),
                      ],
                      if (details.cast.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 30),
                        AtlasSectionHeader('Cast'),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 112,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: details.cast.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 14),
                            itemBuilder: (context, index) {
                              final person = details.cast[index];
                              return SizedBox(
                                width: 76,
                                child: Column(
                                  children: <Widget>[
                                    CircleAvatar(
                                      radius: 32,
                                      backgroundColor:
                                          context.atlas.surfaceHigh,
                                      foregroundImage: person.profileUrl.isEmpty
                                          ? null
                                          : NetworkImage(person.profileUrl),
                                      child: person.profileUrl.isEmpty
                                          ? Icon(
                                              Icons.person,
                                              color: context.atlas.muted,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      person.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      if (item.type != 'movie') ...<Widget>[
                        const SizedBox(height: 30),
                        AtlasSectionHeader(
                          'Episodes',
                          subtitle: 'Select a season',
                        ),
                        const SizedBox(height: 14),
                        if (details.seasons.isNotEmpty)
                          SizedBox(
                            height: 42,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: details.seasons.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final season = details.seasons[index];
                                final selected = season.number == _season;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: ChoiceChip(
                                    label: Text('Season ${season.number}'),
                                    selected: selected,
                                    onSelected: (value) {
                                      if (value) _selectSeason(season.number);
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: 12),
                        _EpisodeList(
                          future:
                              _episodes ??
                              Future<List<EpisodeInfo>>.value(details.episodes),
                          onPlay: (episode) => playMedia(
                            context,
                            widget.controller,
                            item,
                            season: episode.season,
                            episode: episode.number,
                          ),
                        ),
                      ],
                      if (details.recommendations.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 30),
                        AtlasSectionHeader('More like this'),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 320,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: details.recommendations.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 14),
                            itemBuilder: (context, index) => MediaPosterCard(
                              details.recommendations[index],
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (context) => MediaDetailsScreen(
                                    controller: widget.controller,
                                    item: details.recommendations[index],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EpisodeList extends StatelessWidget {
  const _EpisodeList({required this.future, required this.onPlay});

  final Future<List<EpisodeInfo>> future;
  final ValueChanged<EpisodeInfo> onPlay;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EpisodeInfo>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Text(
            snapshot.error.toString(),
            style: TextStyle(color: context.atlas.warning),
          );
        }
        final episodes = snapshot.data ?? const <EpisodeInfo>[];
        if (episodes.isEmpty) {
          return const AtlasEmptyState(
            icon: Icons.video_library_outlined,
            title: 'No episodes available',
            message: 'Episode information has not been loaded for this season.',
          );
        }
        return Column(
          children: episodes.map((episode) {
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 4,
              ),
              leading: Container(
                width: 74,
                height: 48,
                decoration: BoxDecoration(
                  color: context.atlas.surfaceHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: AtlasNetworkImage(episode.imageUrl, icon: Icons.tv),
              ),
              title: Text(
                '${episode.number}. ${episode.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                episode.overview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                tooltip: 'Play episode',
                onPressed: () => onPlay(episode),
                icon: const Icon(Icons.play_circle_outline),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
