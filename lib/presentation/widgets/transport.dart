import 'package:flutter/material.dart' hide RepeatMode;
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../controllers/player_controller.dart';

class TrackProgress extends StatefulWidget {
  const TrackProgress({super.key, this.compact = false});

  final bool compact;

  @override
  State<TrackProgress> createState() => _TrackProgressState();
}

class _TrackProgressState extends State<TrackProgress> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final value = _dragValue ?? player.progress;
    final displayedPosition = _dragValue == null
        ? player.positionLabel
        : formatDuration(
            Duration(milliseconds: (player.duration.inMilliseconds * _dragValue!).round()),
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: widget.compact ? 3 : 4,
            thumbShape: RoundSliderThumbShape(
              enabledThumbRadius: _dragValue == null ? 5 : 7,
            ),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: tokens.accent,
            inactiveTrackColor: scheme.surfaceContainerHighest,
            thumbColor: tokens.accent,
          ),
          child: Slider(
            value: value.clamp(0.0, 1.0),
            onChangeStart: (next) => setState(() => _dragValue = next),
            onChanged: (next) => setState(() => _dragValue = next),
            onChangeEnd: (next) {
              setState(() => _dragValue = null);
              player.seekFraction(next);
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.compact ? 2 : 10),
          child: Row(
            children: [
              Text(
                displayedPosition,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              Text(
                player.durationLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TransportControls extends StatelessWidget {
  const TransportControls({
    super.key,
    this.compact = false,
    this.showShuffleRepeat = true,
  });

  final bool compact;
  final bool showShuffleRepeat;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final playSize = compact ? 62.0 : 68.0;
    final sideSize = compact ? 40.0 : 44.0;

    final shuffle = _TransportButton(
      icon: Icons.shuffle_rounded,
      active: player.shuffle,
      size: compact ? 36 : 40,
      tooltip: 'Lecture aléatoire',
      onTap: player.toggleShuffle,
    );
    final repeat = _TransportButton(
      icon: player.repeat == RepeatMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
      active: player.repeat != RepeatMode.off,
      size: compact ? 36 : 40,
      tooltip: switch (player.repeat) {
        RepeatMode.off => 'Répétition désactivée',
        RepeatMode.all => 'Répéter la file',
        RepeatMode.one => 'Répéter le morceau',
      },
      onTap: player.cycleRepeat,
    );

    return Row(
      children: [
        if (showShuffleRepeat) shuffle,
        if (showShuffleRepeat) const Spacer(),
        _TransportButton(
          icon: Icons.replay_10_rounded,
          size: sideSize,
          tooltip: 'Reculer de 10 s',
          onTap: player.rewind10,
        ),
        const SizedBox(width: 2),
        _TransportButton(
          icon: Icons.skip_previous_rounded,
          size: sideSize,
          tooltip: 'Morceau précédent',
          onTap: player.previous,
        ),
        SizedBox(width: compact ? 6 : 12),
        _PlayButton(player: player, size: playSize),
        SizedBox(width: compact ? 6 : 12),
        _TransportButton(
          icon: Icons.skip_next_rounded,
          size: sideSize,
          tooltip: 'Morceau suivant',
          onTap: player.next,
        ),
        const SizedBox(width: 2),
        _TransportButton(
          icon: Icons.forward_10_rounded,
          size: sideSize,
          tooltip: 'Avancer de 10 s',
          onTap: player.forward10,
        ),
        if (showShuffleRepeat) const Spacer(),
        if (showShuffleRepeat) repeat,
      ],
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.size,
    required this.tooltip,
    this.onTap,
    this.active = false,
  });

  final IconData icon;
  final double size;
  final String tooltip;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AuralisTokens>()!;
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(
              icon,
              size: size * 0.56,
              color: active ? tokens.accent : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.player, required this.size});

  final PlayerController player;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AuralisTokens>()!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tokens.accent,
        boxShadow: [
          BoxShadow(
            color: tokens.accent.withValues(alpha: player.isPlaying ? 0.55 : 0.28),
            blurRadius: player.isPlaying ? size * 0.46 : size * 0.24,
            spreadRadius: player.isPlaying ? 2 : 0,
          ),
        ],
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: player.togglePlay,
          child: Icon(
            player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white,
            size: size * 0.52,
          ),
        ),
      ),
    );
  }
}

class VolumeSlider extends StatelessWidget {
  const VolumeSlider({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return Row(
      children: [
        IconButton(
          tooltip: player.settings.volume == 0 ? 'Activer le son' : 'Couper le son',
          onPressed: () => player.setVolume(player.settings.volume == 0 ? 0.8 : 0),
          icon: Icon(
            player.settings.volume == 0
                ? Icons.volume_off_rounded
                : player.settings.volume < 0.5
                    ? Icons.volume_down_rounded
                    : Icons.volume_up_rounded,
            size: compact ? 18 : 20,
            color: scheme.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: tokens.accent,
              inactiveTrackColor: scheme.surfaceContainerHighest,
              thumbColor: tokens.accent,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            ),
            child: Slider(
              value: player.settings.volume.clamp(0, 1),
              onChanged: player.setVolume,
            ),
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '${(player.settings.volume * 100).round()}%',
            textAlign: TextAlign.right,
            style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
