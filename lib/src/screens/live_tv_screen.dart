import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import '../widgets/atlas_widgets.dart';
import '../widgets/player_sheet.dart';
import 'settings_dialog.dart';

class LiveTvScreen extends StatefulWidget {
  const LiveTvScreen({super.key, required this.controller});

  final AtlasController controller;

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _group = 'all';
  bool _favoritesOnly = false;
  bool _guide = false;
  Future<List<GuideEntry>>? _guideFuture;

  @override
  void initState() {
    super.initState();
    if (widget.controller.channels.isEmpty) widget.controller.loadChannels();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LiveChannel> get _channels {
    return widget.controller.channels.where((channel) {
      final query = _query.toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          channel.name.toLowerCase().contains(query) ||
          channel.group.toLowerCase().contains(query);
      final matchesGroup = _group == 'all' || channel.group == _group;
      final matchesFavorite = !_favoritesOnly || channel.favorite;
      return matchesQuery && matchesGroup && matchesFavorite;
    }).toList();
  }

  void _showGuide() {
    setState(() {
      _guide = true;
      _guideFuture = widget.controller.getLiveGuide();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final groups = <String>[
      'all',
      ...controller.channelGroups.where((group) => group.isNotEmpty),
    ];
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
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _guide ? 'Live TV Guide' : 'Live TV',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _guide
                              ? 'Now and next on your channels'
                              : '${controller.channels.length} channels from your Atlas server',
                          style: TextStyle(color: context.atlas.muted),
                        ),
                      ],
                    ),
                  ),
                  if (!_guide)
                    IconButton(
                      tooltip: 'Refresh channels',
                      onPressed: controller.loadChannels,
                      icon: const Icon(Icons.refresh),
                    ),
                  FilledButton.tonalIcon(
                    onPressed: _guide
                        ? () => setState(() => _guide = false)
                        : _showGuide,
                    icon: Icon(_guide ? Icons.grid_view : Icons.schedule),
                    label: Text(_guide ? 'Channels' : 'Guide'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (!_guide) ...<Widget>[
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search channels',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      ...groups.map(
                        (group) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              group == 'all' ? 'All channels' : group,
                            ),
                            selected: _group == group,
                            onSelected: (selected) {
                              if (selected) setState(() => _group = group);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      FilterChip(
                        label: const Text('Favorites'),
                        selected: _favoritesOnly,
                        onSelected: (selected) =>
                            setState(() => _favoritesOnly = selected),
                        avatar: const Icon(Icons.star_outline, size: 18),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (controller.channels.isEmpty &&
                    controller.serverError != null)
                  AtlasErrorState(
                    message: controller.serverError!,
                    onRetry: controller.loadChannels,
                    onSettings: () => showAtlasSettings(context, controller),
                  )
                else if (controller.channels.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(60),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_channels.isEmpty)
                  const AtlasEmptyState(
                    icon: Icons.tv_off_outlined,
                    title: 'No channels match',
                    message: 'Try another channel, group or favorites filter.',
                  )
                else
                  _ChannelGrid(
                    channels: _channels,
                    width: constraints.maxWidth - padding * 2,
                    onPlay: (channel) =>
                        playLiveChannel(context, controller, channel),
                    onFavorite: (channel) async {
                      try {
                        await controller.setChannelFavorite(
                          channel,
                          !channel.favorite,
                        );
                      } catch (error) {
                        if (mounted)
                          showAtlasMessage(
                            context,
                            error.toString(),
                            error: true,
                          );
                      }
                    },
                  ),
              ] else ...<Widget>[
                const SizedBox(height: 8),
                _GuideList(
                  future: _guideFuture ?? controller.getLiveGuide(),
                  channels: controller.channels,
                  onPlay: (channelId) {
                    LiveChannel? selected;
                    for (final channel in controller.channels) {
                      if (channel.id == channelId) {
                        selected = channel;
                        break;
                      }
                    }
                    if (selected != null)
                      playLiveChannel(context, controller, selected);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ChannelGrid extends StatelessWidget {
  const _ChannelGrid({
    required this.channels,
    required this.width,
    required this.onPlay,
    required this.onFavorite,
  });

  final List<LiveChannel> channels;
  final double width;
  final ValueChanged<LiveChannel> onPlay;
  final ValueChanged<LiveChannel> onFavorite;

  @override
  Widget build(BuildContext context) {
    final count = width > 1200
        ? 4
        : width > 800
        ? 3
        : width > 520
        ? 2
        : 1;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: count,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: count == 1 ? 3.8 : 1.8,
      ),
      itemCount: channels.length,
      itemBuilder: (context, index) {
        final channel = channels[index];
        return InkWell(
          onTap: () => onPlay(channel),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.atlas.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.atlas.outline),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: context.atlas.surfaceHigh,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: AtlasNetworkImage(channel.logo, icon: Icons.tv),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        channel.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        <String>[
                          if (channel.group.isNotEmpty) channel.group,
                          if (channel.language.isNotEmpty)
                            channel.language.toUpperCase(),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.atlas.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: channel.favorite
                      ? 'Remove favorite'
                      : 'Add favorite',
                  onPressed: () => onFavorite(channel),
                  icon: Icon(
                    channel.favorite ? Icons.star : Icons.star_border,
                    color: channel.favorite
                        ? context.atlas.warning
                        : context.atlas.muted,
                  ),
                ),
                Icon(Icons.play_circle_outline, color: context.atlas.primary),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GuideList extends StatelessWidget {
  const _GuideList({
    required this.future,
    required this.channels,
    required this.onPlay,
  });

  final Future<List<GuideEntry>> future;
  final List<LiveChannel> channels;
  final ValueChanged<String> onPlay;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<GuideEntry>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(50),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (snapshot.hasError) {
          return AtlasErrorState(message: snapshot.error.toString());
        }
        final entries = snapshot.data ?? const <GuideEntry>[];
        if (entries.isEmpty) {
          return const AtlasEmptyState(
            icon: Icons.schedule_outlined,
            title: 'Guide unavailable',
            message:
                'The server has not loaded an electronic program guide yet.',
          );
        }
        String channelName(String id) {
          for (final channel in channels) {
            if (channel.id == id ||
                channel.id.endsWith(id) ||
                id.endsWith(channel.id))
              return channel.name;
          }
          return id;
        }

        String time(int unix) {
          if (unix <= 0) return '';
          final date = DateTime.fromMillisecondsSinceEpoch(unix * 1000);
          return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: entries.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final entry = entries[index];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: context.atlas.primaryContainer,
                child: Text(
                  channelName(entry.channelId).isEmpty
                      ? '?'
                      : channelName(entry.channelId)[0],
                ),
              ),
              title: Text(
                channelName(entry.channelId),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (entry.now != null) ...<Widget>[
                    const SizedBox(height: 5),
                    Text(
                      'NOW  ${entry.now!.title}  ${time(entry.now!.startUnix)}–${time(entry.now!.stopUnix)}',
                    ),
                  ],
                  if (entry.next != null)
                    Text(
                      'NEXT  ${entry.next!.title}  ${time(entry.next!.startUnix)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
              trailing: IconButton(
                tooltip: 'Watch channel',
                onPressed: () => onPlay(entry.channelId),
                icon: const Icon(Icons.play_circle_outline),
              ),
            );
          },
        );
      },
    );
  }
}
