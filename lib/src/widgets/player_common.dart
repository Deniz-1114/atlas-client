import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../state/atlas_controller.dart';
import '../utils/platform_utils.dart';
import 'atlas_widgets.dart';

const Color atlasPlayerRed = Color(0xFFE50914);
const Color atlasPlayerPanel = Color(0xFF1C1B1B);
const Color atlasPlayerPanelBorder = Color(0xFF313030);
const Color atlasPlayerMuted = Color(0xFFB3B3B3);

String atlasPlayerTime(Duration value) {
  final seconds = value.inSeconds < 0 ? 0 : value.inSeconds;
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final remaining = seconds % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${remaining.toString().padLeft(2, '0')}';
  }
  return '$minutes:${remaining.toString().padLeft(2, '0')}';
}

double atlasPlayerProgress(Duration position, Duration duration) {
  final total = duration.inMilliseconds;
  if (total <= 0) return 0;
  final current = position.inMilliseconds < 0
      ? 0
      : position.inMilliseconds > total
      ? total
      : position.inMilliseconds;
  return current / total;
}

double atlasPlayerUnit(double value) {
  if (value < 0) return 0;
  if (value > 1) return 1;
  return value;
}

String atlasPlayerStatus(
  AtlasController controller,
  VideoPlayerController? player,
) {
  if (controller.isPlaybackLoading) return 'LOADING';
  if (controller.playbackError != null || player?.value.hasError == true) {
    return 'ERROR';
  }
  return player?.value.isPlaying == true ? 'PLAYING' : 'PAUSED';
}

String atlasPlayerDetails(PlayableLink link) {
  final parts = <String>[];
  void add(String value) {
    final clean = value.trim();
    if (clean.isEmpty) return;
    if (parts.any((part) => part.contains(clean))) return;
    parts.add(clean);
  }

  add(link.subtitle);
  add(link.qualityLabel);
  add(link.audioLabel);
  return parts.join(' · ');
}

String atlasPlayerAudioLabel(PlayableLink link) {
  if (link.audioLabel.isNotEmpty) return link.audioLabel;
  return link.isAudio ? 'Audio' : 'Default audio';
}

String atlasPlayerSubtitleLabel(PlayableLink link) {
  return link.subtitleLabel.isNotEmpty ? link.subtitleLabel : 'Not available';
}

class AtlasPlayerBackground extends StatelessWidget {
  const AtlasPlayerBackground({
    super.key,
    required this.link,
    required this.player,
  });

  final PlayableLink? link;
  final VideoPlayerController? player;

  @override
  Widget build(BuildContext context) {
    final canShowVideo =
        link != null &&
        !link!.isAudio &&
        player != null &&
        player!.value.isInitialized &&
        !player!.value.hasError;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (canShowVideo)
          LayoutBuilder(
            builder: (context, constraints) =>
                _coverVideo(player!, constraints),
          )
        else if (link != null && link!.imageUrl.isNotEmpty)
          Positioned.fill(
            child: AtlasNetworkImage(
              link!.imageUrl,
              fit: BoxFit.cover,
              icon: link!.isAudio ? Icons.music_note : Icons.movie_outlined,
            ),
          )
        else
          const Positioned.fill(child: ColoredBox(color: Color(0xFF0A0A0A))),
        const Positioned.fill(child: ColoredBox(color: Color(0x66000000))),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x14000000), Color(0x94000000)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Widget _coverVideo(VideoPlayerController player, BoxConstraints constraints) {
  final aspectRatio = player.value.aspectRatio;
  final ratio = aspectRatio > 0 && aspectRatio.isFinite ? aspectRatio : 16 / 9;
  final maxWidth = constraints.maxWidth;
  final maxHeight = constraints.maxHeight;
  if (!maxWidth.isFinite ||
      !maxHeight.isFinite ||
      maxWidth <= 0 ||
      maxHeight <= 0) {
    return VideoPlayer(player);
  }

  // Cover the whole reference frame, cropping the video instead of
  // letterboxing it behind the controls.
  final width = maxWidth > maxHeight * ratio ? maxWidth : maxHeight * ratio;
  return Center(
    child: SizedBox(
      width: width,
      height: width / ratio,
      child: VideoPlayer(player),
    ),
  );
}

class AtlasPlayerPlayButton extends StatelessWidget {
  const AtlasPlayerPlayButton({
    super.key,
    required this.playing,
    required this.enabled,
    required this.onPressed,
    this.size = 84,
    this.filled = true,
    this.loading = false,
    this.icon,
    this.tooltip,
  });

  final bool playing;
  final bool enabled;
  final VoidCallback? onPressed;
  final double size;
  final bool filled;
  final bool loading;
  final IconData? icon;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final label = loading
        ? 'Loading playback'
        : tooltip ?? (playing ? 'Pause' : 'Play');
    final active = enabled && onPressed != null && !loading;
    final foreground = Colors.white.withOpacity(active ? 1.0 : 0.5);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: active,
        label: label,
        child: InkWell(
          onTap: active ? onPressed : null,
          borderRadius: BorderRadius.circular(size / 2),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: filled
                  ? atlasPlayerRed.withOpacity(active ? 1.0 : 0.45)
                  : const Color(0x66000000),
              shape: BoxShape.circle,
              border: Border.all(color: foreground, width: filled ? 3 : 2),
            ),
            child: Center(
              child: loading
                  ? SizedBox(
                      width: size * 0.28,
                      height: size * 0.28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    )
                  : Icon(
                      icon ?? (playing ? Icons.pause : Icons.play_arrow),
                      color: foreground,
                      size: size * 0.46,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class AtlasPlayerCircleButton extends StatelessWidget {
  const AtlasPlayerCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 44,
    this.background = const Color(0xFF242424),
    this.foreground = Colors.white,
    this.border = const BorderSide(color: atlasPlayerPanelBorder),
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final Color background;
  final Color foreground;
  final BorderSide border;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(size / 2),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
              border: Border.fromBorderSide(border),
            ),
            child: Center(
              child: Icon(icon, color: foreground, size: size * 0.48),
            ),
          ),
        ),
      ),
    );
  }
}

class AtlasPlayerTimeline extends StatefulWidget {
  const AtlasPlayerTimeline({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.enabled = true,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<double> onSeek;
  final bool enabled;

  @override
  State<AtlasPlayerTimeline> createState() => _AtlasPlayerTimelineState();
}

class _AtlasPlayerTimelineState extends State<AtlasPlayerTimeline> {
  double? _dragValue;

  @override
  void didUpdateWidget(covariant AtlasPlayerTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _dragValue = null;
  }

  @override
  Widget build(BuildContext context) {
    final value =
        _dragValue ?? atlasPlayerProgress(widget.position, widget.duration);
    return SizedBox(
      height: 24,
      child: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: atlasPlayerRed,
          inactiveTrackColor: const Color(0xFF4A4A4A),
          thumbColor: Colors.transparent,
          overlayColor: MaterialStateProperty.all(Colors.transparent),
          trackHeight: 4,
        ),
        child: Slider(
          value: value,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onChanged: widget.enabled
              ? (next) => setState(() => _dragValue = next)
              : null,
          onChangeEnd: widget.enabled
              ? (next) {
                  widget.onSeek(next);
                  setState(() => _dragValue = null);
                }
              : null,
        ),
      ),
    );
  }
}

class AtlasPlayerOptionRow extends StatelessWidget {
  const AtlasPlayerOptionRow({
    super.key,
    required this.label,
    required this.value,
    this.selected = false,
    this.outlined = false,
  });

  final String label;
  final String value;
  final bool selected;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            color: atlasPlayerMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF242424),
            border: Border.all(
              color: outlined ? Colors.white : atlasPlayerPanelBorder,
              width: outlined ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : atlasPlayerMuted,
                    fontSize: 13,
                  ),
                ),
              ),
              if (selected) ...<Widget>[
                const SizedBox(width: 8),
                const Icon(Icons.check, color: atlasPlayerRed, size: 20),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> showAtlasPlaybackOptions(
  BuildContext context,
  AtlasController controller,
  PlayableLink link,
) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: atlasPlayerPanel,
      surfaceTintColor: Colors.transparent,
      title: const Text(
        'Playback Options',
        style: TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final player = controller.playbackController;
            return AnimatedBuilder(
              animation: player ?? controller,
              builder: (context, _) {
                final currentPlayer = controller.playbackController;
                final value = currentPlayer?.value;
                final speeds = <double>[0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
                final currentSpeed = value?.playbackSpeed ?? 1.0;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AtlasPlayerOptionRow(
                      label: 'AUDIO',
                      value: atlasPlayerAudioLabel(link),
                      selected: true,
                      outlined: true,
                    ),
                    const SizedBox(height: 12),
                    AtlasPlayerOptionRow(
                      label: 'SUBTITLES',
                      value: atlasPlayerSubtitleLabel(link),
                      selected: link.subtitleLabel.isNotEmpty,
                    ),
                    if (link.qualityLabel.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      AtlasPlayerOptionRow(
                        label: 'QUALITY',
                        value: link.qualityLabel,
                        selected: true,
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: <Widget>[
                        Icon(
                          value?.volume == 0
                              ? Icons.volume_off
                              : Icons.volume_up,
                          color: atlasPlayerMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Slider(
                            value: atlasPlayerUnit(value?.volume ?? 1),
                            activeColor: atlasPlayerRed,
                            onChanged: currentPlayer == null
                                ? null
                                : controller.setPlaybackVolume,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        const Text(
                          'Speed',
                          style: TextStyle(color: atlasPlayerMuted),
                        ),
                        const Spacer(),
                        DropdownButton<double>(
                          value: speeds.contains(currentSpeed)
                              ? currentSpeed
                              : 1.0,
                          dropdownColor: atlasPlayerPanel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          underline: const SizedBox.shrink(),
                          items: <DropdownMenuItem<double>>[
                            for (final speed in speeds)
                              DropdownMenuItem<double>(
                                value: speed,
                                child: Text('${speed}×'),
                              ),
                          ],
                          onChanged: currentPlayer == null
                              ? null
                              : (double? speed) {
                                  if (speed != null) {
                                    controller.setPlaybackSpeed(speed);
                                  }
                                },
                        ),
                      ],
                    ),
                    if (controller.playbackError != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        controller.playbackError!,
                        style: const TextStyle(
                          color: Color(0xFFFF8A80),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ),
      actions: <Widget>[
        TextButton.icon(
          onPressed: () => openExternal(link.url),
          icon: const Icon(Icons.open_in_new),
          label: const Text('External player'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
