import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../widgets/atlas_widgets.dart';
import '../widgets/player_sheet.dart';
import 'detail_screen.dart';
import 'settings_dialog.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, required this.controller});

  final AtlasController controller;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<MediaItem> _results = <MediaItem>[];
  bool _searching = false;
  String? _searchError;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    final query = value.trim();
    setState(() {
      _query = query;
      _searchError = null;
    });
    if (query.isEmpty) {
      setState(() {
        _results = <MediaItem>[];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await widget.controller.searchMedia(query);
      if (!mounted) return;
      setState(() => _results = results);
    } catch (error) {
      if (!mounted) return;
      setState(() => _searchError = error.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _openDetails(MediaItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            MediaDetailsScreen(controller: widget.controller, item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final searching = _query.isNotEmpty;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 900;
        final horizontal = wide ? 64.0 : 20.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontal,
            wide ? 28 : 20,
            horizontal,
            wide ? 158 : 100,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Discover',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Films, series and anime from your Atlas server',
                          style: TextStyle(color: context.atlas.muted),
                        ),
                      ],
                    ),
                  ),
                  if (wide) _ServerSummary(controller: controller),
                ],
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _searchController,
                onSubmitted: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search movies, series and anime',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            _search('');
                          },
                          icon: const Icon(Icons.close),
                        ),
                  filled: true,
                ),
                onChanged: (value) {
                  if (value.isEmpty && _query.isNotEmpty) _search('');
                  setState(() {});
                },
              ),
              const SizedBox(height: 26),
              if (searching) ...<Widget>[
                AtlasSectionHeader(
                  'Search results',
                  subtitle: 'Results for “$_query”',
                  trailing: _searching
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
                const SizedBox(height: 18),
                if (_searchError != null)
                  AtlasErrorState(
                    message: _searchError!,
                    onRetry: () => _search(_query),
                  )
                else if (!_searching && _results.isEmpty)
                  const AtlasEmptyState(
                    icon: Icons.search_off,
                    title: 'No titles found',
                    message: 'Try a different title or check the spelling.',
                  )
                else
                  _MediaGrid(
                    items: _results,
                    width: constraints.maxWidth,
                    onTap: _openDetails,
                  ),
              ] else if (controller.home == null) ...<Widget>[
                if (controller.serverError != null ||
                    controller.homeError != null)
                  AtlasErrorState(
                    message:
                        controller.homeError ?? controller.serverError ?? '',
                    onRetry: controller.loadHome,
                    onSettings: () => showAtlasSettings(context, controller),
                  )
                else
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(70),
                      child: CircularProgressIndicator(),
                    ),
                  ),
              ] else ...<Widget>[
                if (controller.homeError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: _InlineError(
                      message: controller.homeError!,
                      onRetry: controller.loadHome,
                    ),
                  ),
                _HeroCard(
                  item: controller.home!.hero,
                  onPlay: () {
                    final item = controller.home!.hero;
                    if (item != null) playMedia(context, controller, item);
                  },
                  onDetails: () {
                    final item = controller.home!.hero;
                    if (item != null) _openDetails(item);
                  },
                ),
                const SizedBox(height: 24),
                _OverviewStrip(controller: controller),
                const SizedBox(height: 30),
                ..._feedSections(controller.home!),
              ],
            ],
          ),
        );
      },
    );
  }

  List<Widget> _feedSections(MediaHome home) {
    const feeds = <String, String>{
      'trending': 'Trending now',
      'popular_movies': 'Popular movies',
      'popular_series': 'Popular series',
      'popular_anime': 'Popular anime',
      'top_rated_movies': 'Top rated movies',
      'top_rated_series': 'Top rated series',
    };
    return feeds.entries
        .where((entry) => home.feed(entry.key).isNotEmpty)
        .map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AtlasSectionHeader(entry.value),
                const SizedBox(height: 14),
                SizedBox(
                  height: 320,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: home.feed(entry.key).length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 14),
                    itemBuilder: (context, index) => MediaPosterCard(
                      home.feed(entry.key)[index],
                      onTap: () => _openDetails(home.feed(entry.key)[index]),
                    ),
                  ),
                ),
              ],
            ),
          ),
        )
        .toList();
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.item,
    required this.onPlay,
    required this.onDetails,
  });

  final MediaItem? item;
  final VoidCallback onPlay;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    if (item == null) {
      return const AtlasEmptyState(
        icon: Icons.movie_creation_outlined,
        title: 'Your catalog is ready',
        message: 'Search for a movie, series or anime to get started.',
      );
    }
    final value = item!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: <Widget>[
          SizedBox(
            height: 350,
            width: double.infinity,
            child: AtlasNetworkImage(
              value.backdropUrl.isNotEmpty
                  ? value.backdropUrl
                  : value.posterUrl,
              fit: BoxFit.cover,
              icon: Icons.movie_creation_outlined,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: <Color>[
                    Colors.black.withOpacity(0.92),
                    Colors.black.withOpacity(0.45),
                    Colors.black.withOpacity(0.05),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 30,
            right: 30,
            bottom: 28,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 570),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _TypeBadge(value.typeLabel),
                  const SizedBox(height: 12),
                  Text(
                    value.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    <String>[
                      if (value.year.isNotEmpty) value.year,
                      if (value.rating > 0)
                        '★ ${value.rating.toStringAsFixed(1)}',
                      if (value.genres.isNotEmpty)
                        value.genres.take(2).join(' · '),
                    ].join('   '),
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    value.overview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: onPlay,
                        style: FilledButton.styleFrom(
                          backgroundColor: context.atlas.primary,
                          foregroundColor: context.atlas.onPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 16,
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Play'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onDetails,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                        ),
                        icon: const Icon(Icons.info_outline),
                        label: const Text('More info'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: context.atlas.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: context.atlas.onPrimary,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _OverviewStrip extends StatelessWidget {
  const _OverviewStrip({required this.controller});
  final AtlasController controller;

  @override
  Widget build(BuildContext context) {
    final status = controller.status;
    final cards = <_StatCardData>[
      _StatCardData(
        Icons.live_tv,
        '${status?.liveCount ?? controller.channels.length}',
        'Live channels',
        context.atlas.sky,
      ),
      _StatCardData(
        Icons.radio,
        '${status?.radioCount ?? controller.radioStations.length}',
        'Radio stations',
        context.atlas.violet,
      ),
      _StatCardData(
        Icons.folder_open,
        '${status?.mediaCount ?? controller.mediaFiles.length}',
        'Local media',
        context.atlas.success,
      ),
      _StatCardData(
        Icons.video_library_outlined,
        '${status?.libraryCount ?? controller.libraryItems.length}',
        'My list',
        context.atlas.primary,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth > 760
            ? 4
            : constraints.maxWidth > 480
            ? 2
            : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: count,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: constraints.maxWidth > 760 ? 2.8 : 3.5,
          ),
          itemCount: cards.length,
          itemBuilder: (context, index) {
            final card = cards[index];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.atlas.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.atlas.outline),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: card.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(card.icon, color: card.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          card.value,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          card.label,
                          style: TextStyle(
                            color: context.atlas.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _StatCardData {
  const _StatCardData(this.icon, this.value, this.label, this.color);
  final IconData icon;
  final String value;
  final String label;
  final Color color;
}

class _ServerSummary extends StatelessWidget {
  const _ServerSummary({required this.controller});
  final AtlasController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.atlas.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.atlas.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.dns_outlined, size: 17, color: context.atlas.muted),
          const SizedBox(width: 7),
          Text(
            controller.status?.version.isNotEmpty == true
                ? 'Atlas ${controller.status!.version}'
                : 'Atlas server',
            style: TextStyle(color: context.atlas.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.atlas.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.warning_amber, color: context.atlas.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: context.atlas.warning),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _MediaGrid extends StatelessWidget {
  const _MediaGrid({
    required this.items,
    required this.width,
    required this.onTap,
  });
  final List<MediaItem> items;
  final double width;
  final ValueChanged<MediaItem> onTap;

  @override
  Widget build(BuildContext context) {
    final count = width > 1200
        ? 6
        : width > 900
        ? 5
        : width > 650
        ? 4
        : width > 420
        ? 3
        : 2;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: count,
        crossAxisSpacing: 14,
        mainAxisSpacing: 22,
        childAspectRatio: 0.50,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => MediaPosterCard(
        items[index],
        width: null,
        onTap: () => onTap(items[index]),
      ),
    );
  }
}
