import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_controller.dart';
import '../theme/atlas_theme.dart';
import 'atlas_player.dart';
import 'atlas_widgets.dart';

Future<void> playLink(
  BuildContext context,
  AtlasController controller,
  PlayableLink link,
) async {
  if (link.url.isEmpty) {
    if (context.mounted) {
      showAtlasMessage(
        context,
        'This source has no playable URL.',
        error: true,
      );
    }
    return;
  }
  final authenticatedUrl = controller.api.authenticatedPlaybackUrl(link.url);
  final resolvedUrl = controller.api.absoluteUrl(authenticatedUrl);
  final target = PlayableLink(
    title: link.title,
    subtitle: link.subtitle,
    url: resolvedUrl,
    imageUrl: link.imageUrl,
    isLive: link.isLive,
    isAudio: link.isAudio,
    audioLabel: link.audioLabel,
    subtitleLabel: link.subtitleLabel,
    qualityLabel: link.qualityLabel,
  );
  controller.play(target);
  if (context.mounted) await showAtlasPlayer(context, controller);
}

Future<void> showStreamSources(
  BuildContext context,
  AtlasController controller, {
  required String title,
  required String subtitle,
  required String imageUrl,
  required Future<List<StreamSource>> Function() loadSources,
  bool isLive = false,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _StreamSourceDialog(
      controller: controller,
      title: title,
      subtitle: subtitle,
      imageUrl: imageUrl,
      loadSources: loadSources,
      isLive: isLive,
    ),
  );
}

Future<void> playMedia(
  BuildContext context,
  AtlasController controller,
  MediaItem item, {
  int season = 1,
  int episode = 1,
}) {
  return showStreamSources(
    context,
    controller,
    title: item.title,
    subtitle: <String>[
      if (item.year.isNotEmpty) item.year,
      if (season > 1 || item.type != 'movie') 'S$season · E$episode',
    ].join(' · '),
    imageUrl: item.backdropUrl.isNotEmpty ? item.backdropUrl : item.posterUrl,
    loadSources: () =>
        controller.getSources(item, season: season, episode: episode),
  );
}

Future<void> playLiveChannel(
  BuildContext context,
  AtlasController controller,
  LiveChannel channel,
) {
  return showStreamSources(
    context,
    controller,
    title: channel.name,
    subtitle: channel.group,
    imageUrl: channel.logo,
    isLive: true,
    loadSources: () => controller.getLiveSources(channel.id),
  );
}

Future<void> playYouTube(
  BuildContext context,
  AtlasController controller,
  YouTubeVideo video,
) async {
  try {
    final url = await controller.resolveYouTube(video.id);
    if (url.isEmpty)
      throw const FormatException('No playable YouTube stream was returned.');
    if (!context.mounted) return;
    await playLink(
      context,
      controller,
      PlayableLink(
        title: video.title,
        subtitle: video.channel,
        url: url,
        imageUrl: video.thumbnail,
      ),
    );
  } catch (error) {
    if (context.mounted)
      showAtlasMessage(context, error.toString(), error: true);
  }
}

Future<void> playMusic(
  BuildContext context,
  AtlasController controller,
  MusicTrack track,
) async {
  try {
    final resolved = track.streamUrl.isNotEmpty
        ? track
        : await controller.resolveMusic(track.videoId);
    if (resolved.streamUrl.isEmpty) {
      throw const FormatException('No playable music stream was returned.');
    }
    if (!context.mounted) return;
    await playLink(
      context,
      controller,
      PlayableLink(
        title: resolved.title,
        subtitle: resolved.author,
        url: resolved.streamUrl,
        imageUrl: resolved.thumbnail,
        isAudio: true,
      ),
    );
  } catch (error) {
    if (context.mounted)
      showAtlasMessage(context, error.toString(), error: true);
  }
}

class _StreamSourceDialog extends StatefulWidget {
  const _StreamSourceDialog({
    required this.controller,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.loadSources,
    required this.isLive,
  });

  final AtlasController controller;
  final String title;
  final String subtitle;
  final String imageUrl;
  final Future<List<StreamSource>> Function() loadSources;
  final bool isLive;

  @override
  State<_StreamSourceDialog> createState() => _StreamSourceDialogState();
}

class _StreamSourceDialogState extends State<_StreamSourceDialog> {
  late Future<List<StreamSource>> _sources;

  @override
  void initState() {
    super.initState();
    _sources = widget.loadSources();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 650),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AspectRatio(
              aspectRatio: 16 / 7,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  AtlasNetworkImage(
                    widget.imageUrl,
                    icon: widget.isLive ? Icons.tv : Icons.movie,
                  ),
                  Container(color: Colors.black.withOpacity(0.28)),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (widget.isLive)
                          const Text(
                            'LIVE',
                            style: TextStyle(
                              color: Color(0xFFFF8A80),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                              fontSize: 11,
                            ),
                          ),
                        Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (widget.subtitle.isNotEmpty)
                          Text(
                            widget.subtitle,
                            style: const TextStyle(color: Colors.white70),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<StreamSource>>(
                future: _sources,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return AtlasErrorState(
                      message: snapshot.error.toString(),
                      onRetry: () =>
                          setState(() => _sources = widget.loadSources()),
                    );
                  }
                  final sources = snapshot.data ?? const <StreamSource>[];
                  if (sources.isEmpty) {
                    return const AtlasEmptyState(
                      icon: Icons.link_off,
                      title: 'No playable sources found',
                      message: 'Try another title, episode, or provider.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: sources.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final source = sources[index];
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: context.atlas.outline),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: context.atlas.primaryContainer,
                          child: Icon(
                            Icons.play_arrow,
                            color: context.atlas.primary,
                          ),
                        ),
                        title: Text(
                          source.title.isNotEmpty ? source.title : source.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          <String>[
                            if (source.providerName.isNotEmpty)
                              source.providerName,
                            if (source.quality.isNotEmpty) source.quality,
                            if (source.format.isNotEmpty)
                              source.format.toUpperCase(),
                            if (source.audioLabel.isNotEmpty) source.audioLabel,
                          ].join(' · '),
                          maxLines: 2,
                        ),
                        trailing: const Icon(Icons.play_circle_outline),
                        onTap: () async {
                          if (source.url.isEmpty) return;
                          Navigator.of(context).pop();
                          await playLink(
                            context,
                            widget.controller,
                            PlayableLink(
                              title: widget.title,
                              subtitle: widget.subtitle,
                              url: source.url,
                              imageUrl: widget.imageUrl,
                              isLive: widget.isLive,
                              audioLabel: source.audioLabel.isNotEmpty
                                  ? source.audioLabel
                                  : source.audioType,
                              qualityLabel: source.quality,
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.controller});

  final AtlasController controller;

  @override
  Widget build(BuildContext context) {
    final link = controller.nowPlaying;
    if (link == null) return const SizedBox.shrink();
    final playing = controller.isPlaybackPlaying;
    final loading = controller.isPlaybackLoading;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      decoration: BoxDecoration(
        color: context.atlas.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.atlas.outline),
      ),
      child: ListTile(
        dense: true,
        onTap: () => showAtlasPlayer(context, controller),
        leading: loading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : CircleAvatar(
                backgroundColor: context.atlas.primaryContainer,
                child: Icon(
                  link.isLive
                      ? Icons.live_tv
                      : link.isAudio
                      ? Icons.music_note
                      : Icons.play_arrow,
                  color: context.atlas.primary,
                ),
              ),
        title: Text(link.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          controller.playbackError ?? link.subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              tooltip: playing ? 'Pause' : 'Play',
              onPressed: loading ? null : controller.togglePlayback,
              icon: Icon(playing ? Icons.pause : Icons.play_arrow),
            ),
            IconButton(
              tooltip: 'Close player',
              onPressed: controller.clearPlayer,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
