import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../state/atlas_controller.dart';
import 'atlas_tv_player.dart';
import 'player_common.dart';

Future<void> showAtlasPlayer(BuildContext context, AtlasController controller) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close player',
    barrierColor: Colors.black.withOpacity(0.92),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) {
      final wide = MediaQuery.sizeOf(context).width >= 840;
      return wide
          ? AtlasTvPlayerPage(controller: controller)
          : _AtlasPlayerPage(controller: controller);
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

class _AtlasPlayerPage extends StatelessWidget {
  const _AtlasPlayerPage({required this.controller});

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
              backgroundColor: Colors.black,
              body: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: AtlasPlayerBackground(
                      link: link,
                      player: currentPlayer,
                    ),
                  ),
                  SafeArea(
                    child: LayoutBuilder(
                      builder: (context, _) => Center(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: 390,
                            height: 884,
                            child: _PhonePlayerDesign(
                              controller: controller,
                              link: link,
                              player: currentPlayer,
                              error: error,
                            ),
                          ),
                        ),
                      ),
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

class _PhonePlayerDesign extends StatelessWidget {
  const _PhonePlayerDesign({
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
      return _PhoneEmpty(onClose: () => Navigator.of(context).maybePop());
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
    final statusDetails = <String>[
      if (quality.isNotEmpty) quality,
      if (quality.isEmpty && currentLink.isLive) 'LIVE',
    ].join(' · ');
    final cardSubtitle = hasError ? error! : atlasPlayerDetails(currentLink);

    return Stack(
      children: <Widget>[
        Positioned(
          top: 24,
          left: 16,
          right: 16,
          child: Row(
            children: <Widget>[
              _PhoneBackButton(
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const Spacer(),
              _PhoneStatusBadge(status: status, details: statusDetails),
            ],
          ),
        ),
        Positioned(
          top: 234,
          left: 0,
          right: 0,
          child: Center(
            child: AtlasPlayerPlayButton(
              playing: player?.value.isPlaying == true,
              enabled: hasError || canPlay,
              loading: loading,
              onPressed: hasError
                  ? controller.retryPlayback
                  : controller.togglePlayback,
              icon: hasError ? Icons.refresh : null,
              tooltip: hasError ? 'Retry playback' : null,
            ),
          ),
        ),
        Positioned(
          top: 342,
          left: 16,
          right: 16,
          height: 126,
          child: _PhoneTitleCard(
            link: currentLink,
            controller: controller,
            position: position,
            duration: duration,
            canPlay: canPlay,
            canSeek: canSeek,
            subtitle: cardSubtitle,
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          height: 230,
          child: _PhoneOptionsPanel(controller: controller, link: currentLink),
        ),
      ],
    );
  }
}

class _PhoneBackButton extends StatelessWidget {
  const _PhoneBackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0x66000000),
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.arrow_back, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text(
              'Back',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhoneStatusBadge extends StatelessWidget {
  const _PhoneStatusBadge({required this.status, required this.details});

  final String status;
  final String details;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14),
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
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          if (details.isNotEmpty) ...<Widget>[
            const SizedBox(width: 12),
            Text(
              details,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PhoneTitleCard extends StatelessWidget {
  const _PhoneTitleCard({
    required this.link,
    required this.controller,
    required this.position,
    required this.duration,
    required this.canPlay,
    required this.canSeek,
    required this.subtitle,
  });

  final PlayableLink link;
  final AtlasController controller;
  final Duration position;
  final Duration duration;
  final bool canPlay;
  final bool canSeek;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: atlasPlayerPanel.withOpacity(0.96),
        border: Border.all(color: atlasPlayerPanelBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  link.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!link.isLive) ...<Widget>[
                const SizedBox(width: 8),
                AtlasPlayerCircleButton(
                  icon: Icons.replay_10,
                  tooltip: 'Back 10 seconds',
                  size: 44,
                  onPressed: canPlay
                      ? () => controller.skipPlayback(
                          const Duration(seconds: -10),
                        )
                      : null,
                ),
                const SizedBox(width: 8),
                AtlasPlayerCircleButton(
                  icon: Icons.forward_10,
                  tooltip: 'Forward 10 seconds',
                  size: 44,
                  onPressed: canPlay
                      ? () =>
                            controller.skipPlayback(const Duration(seconds: 10))
                      : null,
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: atlasPlayerMuted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          if (link.isLive)
            Row(
              children: <Widget>[
                const Icon(Icons.live_tv, color: atlasPlayerRed, size: 16),
                const SizedBox(width: 6),
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                if (controller.isPlaybackBuffering)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            )
          else
            Row(
              children: <Widget>[
                SizedBox(
                  width: 68,
                  child: Text(
                    atlasPlayerTime(position),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: AtlasPlayerTimeline(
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
                const SizedBox(width: 6),
                SizedBox(
                  width: 68,
                  child: Text(
                    atlasPlayerTime(duration),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PhoneOptionsPanel extends StatelessWidget {
  const _PhoneOptionsPanel({required this.controller, required this.link});

  final AtlasController controller;
  final PlayableLink link;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: atlasPlayerPanel.withOpacity(0.97),
        border: Border.all(color: atlasPlayerPanelBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Playback Options',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AtlasPlayerCircleButton(
                icon: Icons.tune,
                tooltip: 'Volume, speed and source options',
                size: 32,
                background: Colors.transparent,
                foreground: Colors.white70,
                border: BorderSide.none,
                onPressed: () =>
                    showAtlasPlaybackOptions(context, controller, link),
              ),
            ],
          ),
          const Divider(height: 20, color: atlasPlayerPanelBorder),
          AtlasPlayerOptionRow(
            label: 'AUDIO',
            value: atlasPlayerAudioLabel(link),
            selected: true,
            outlined: true,
          ),
          const SizedBox(height: 10),
          AtlasPlayerOptionRow(
            label: 'SUBTITLES',
            value: atlasPlayerSubtitleLabel(link),
            selected: link.subtitleLabel.isNotEmpty,
          ),
        ],
      ),
    );
  }
}

class _PhoneEmpty extends StatelessWidget {
  const _PhoneEmpty({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text(
            'No media selected',
            style: TextStyle(color: Colors.white, fontSize: 22),
          ),
          const SizedBox(height: 20),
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
