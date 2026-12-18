import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../state/atlas_controller.dart';
import 'atlas_widgets.dart';
import 'player_common.dart';

class AtlasTvPlayerPage extends StatelessWidget {
  const AtlasTvPlayerPage({required this.controller});

  final AtlasController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final player = controller.playbackController;
        return AnimatedBuilder(
          animation: player ?? controller,
          builder: (context, _) {
            final link = controller.nowPlaying;
            final currentPlayer = controller.playbackController;
            String? error = controller.playbackError;
            if (error == null &&
                currentPlayer != null &&
                currentPlayer.value.hasError) {
              error =
                  currentPlayer.value.errorDescription ?? 'Playback failed.';
            }
            return Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final overlayHeight = constraints.maxHeight < 290
                        ? constraints.maxHeight
                        : 290.0;
                    return Align(
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                        width: double.infinity,
                        height: overlayHeight,
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: AtlasPlayerBackground(
                                link: link,
                                player: currentPlayer,
                              ),
                            ),
                            Positioned.fill(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.contain,
                                  child: SizedBox(
                                    width: 1920,
                                    height: 290,
                                    child: _TvPlayerDesign(
                                      controller: controller,
                                      link: link,
                                      player: currentPlayer,
                                      error: error,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TvPlayerDesign extends StatelessWidget {
  const _TvPlayerDesign({
    required this.controller,
    required this.link,
    required this.player,
    required this.error,
  });

  final AtlasController controller;
  final PlayableLink? link;
  final VideoPlayerController? player;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final currentLink = link;
    if (currentLink == null) {
      return _TvEmpty(onClose: () => Navigator.of(context).maybePop());
    }

    final value = player?.value;
    final hasError = error != null && error.isNotEmpty;
    final loading =
        !hasError &&
        (controller.isPlaybackLoading ||
            player == null ||
            !player.value.isInitialized);
    final canPlay =
        !hasError &&
        !loading &&
        player != null &&
        player.value.isInitialized &&
        !player.value.hasError;
    final position = value?.position ?? Duration.zero;
    final duration = value?.duration ?? Duration.zero;
    final canSeek = canPlay && !currentLink.isLive && duration > Duration.zero;
    final status = atlasPlayerStatus(controller, player);
    final quality = currentLink.qualityLabel.toUpperCase();
    final audio = currentLink.audioLabel.toUpperCase();
    final statusDetails = <String>[
      if (quality.isNotEmpty) quality,
      if (audio.isNotEmpty) audio,
      if (quality.isEmpty && audio.isEmpty && currentLink.isLive) 'LIVE',
    ].join(' · ');

    return Stack(
      children: <Widget>[
        Positioned(
          left: 16,
          top: 12,
          child: AtlasPlayerCircleButton(
            icon: Icons.close,
            tooltip: 'Close player',
            size: 32,
            background: const Color(0x66000000),
            foreground: Colors.white70,
            border: BorderSide.none,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        Positioned(
          left: 64,
          top: 48,
          child: _TvStatusBadge(status: status, details: statusDetails),
        ),
        Positioned(
          right: 52,
          top: 24,
          width: 346,
          height: 210,
          child: _TvOptionsPanel(
            onPressed: () =>
                showAtlasPlaybackOptions(context, controller, currentLink),
          ),
        ),
        Positioned(
          top: 94,
          left: 0,
          right: 0,
          child: Center(
            child: AtlasPlayerPlayButton(
              playing: player?.value.isPlaying == true,
              enabled: hasError || canPlay,
              loading: loading,
              filled: false,
              onPressed: hasError
                  ? controller.retryPlayback
                  : controller.togglePlayback,
              icon: hasError ? Icons.refresh : null,
              tooltip: hasError ? 'Retry playback' : null,
            ),
          ),
        ),
        Positioned(
          right: 52,
          top: 240,
          width: 320,
          height: 34,
          child: Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: const Color(0xFF242424),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              atlasPlayerAudioLabel(currentLink),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: atlasPlayerMuted, fontSize: 14),
            ),
          ),
        ),
        Positioned(
          left: 64,
          right: 64,
          top: 136,
          height: 104,
          child: _TvTransportBar(
            controller: controller,
            link: currentLink,
            position: position,
            duration: duration,
            canPlay: canPlay,
            canSeek: canSeek,
            hasError: hasError,
            loading: loading,
          ),
        ),
      ],
    );
  }
}

class _TvStatusBadge extends StatelessWidget {
  const _TvStatusBadge({required this.status, required this.details});

  final String status;
  final String details;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0x66000000),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            status,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          if (details.isNotEmpty) ...<Widget>[
            const SizedBox(width: 16),
            Text(
              details,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TvOptionsPanel extends StatelessWidget {
  const _TvOptionsPanel({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: atlasPlayerPanel.withOpacity(0.97),
        border: Border.all(color: atlasPlayerPanelBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Expanded(
            child: Text(
              'Playback Options',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          AtlasPlayerCircleButton(
            icon: Icons.tune,
            tooltip: 'Volume, speed and source options',
            size: 36,
            background: Colors.transparent,
            foreground: Colors.white70,
            border: BorderSide.none,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

class _TvTransportBar extends StatelessWidget {
  const _TvTransportBar({
    required this.controller,
    required this.link,
    required this.position,
    required this.duration,
    required this.canPlay,
    required this.canSeek,
    required this.hasError,
    required this.loading,
  });

  final AtlasController controller;
  final PlayableLink link;
  final Duration position;
  final Duration duration;
  final bool canPlay;
  final bool canSeek;
  final bool hasError;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: atlasPlayerPanel.withOpacity(0.97),
        border: Border.all(color: atlasPlayerPanelBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AtlasNetworkImage(
              link.imageUrl,
              width: 48,
              height: 48,
              icon: link.isLive
                  ? Icons.live_tv
                  : link.isAudio
                  ? Icons.music_note
                  : Icons.movie_outlined,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 220,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  link.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  atlasPlayerDetails(link),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: atlasPlayerMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          SizedBox(
            width: 68,
            child: Text(
              link.isLive ? 'LIVE' : atlasPlayerTime(position),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: link.isLive
                ? Row(
                    children: <Widget>[
                      const Icon(
                        Icons.live_tv,
                        color: atlasPlayerRed,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      if (controller.isPlaybackBuffering)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  )
                : AtlasPlayerTimeline(
                    position: position,
                    duration: duration,
                    enabled: canSeek,
                    onSeek: (progress) => controller.seekPlayback(
                      Duration(
                        milliseconds: (progress * duration.inMilliseconds)
                            .round(),
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          if (!link.isLive)
            SizedBox(
              width: 68,
              child: Text(
                atlasPlayerTime(duration),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (!link.isLive) ...<Widget>[
            const SizedBox(width: 20),
            AtlasPlayerCircleButton(
              icon: Icons.replay_10,
              tooltip: 'Back 10 seconds',
              size: 48,
              onPressed: canPlay
                  ? () => controller.skipPlayback(const Duration(seconds: -10))
                  : null,
            ),
            const SizedBox(width: 12),
          ],
          AtlasPlayerPlayButton(
            playing: controller.isPlaybackPlaying,
            enabled: hasError || canPlay,
            loading: loading,
            onPressed: hasError
                ? controller.retryPlayback
                : controller.togglePlayback,
            icon: hasError ? Icons.refresh : null,
            tooltip: hasError ? 'Retry playback' : null,
            size: 56,
          ),
          if (!link.isLive) ...<Widget>[
            const SizedBox(width: 12),
            AtlasPlayerCircleButton(
              icon: Icons.forward_10,
              tooltip: 'Forward 10 seconds',
              size: 48,
              onPressed: canPlay
                  ? () => controller.skipPlayback(const Duration(seconds: 10))
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _TvEmpty extends StatelessWidget {
  const _TvEmpty({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text(
            'No media selected',
            style: TextStyle(color: Colors.white, fontSize: 24),
          ),
          const SizedBox(width: 20),
          AtlasPlayerCircleButton(
            icon: Icons.close,
            tooltip: 'Close player',
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
