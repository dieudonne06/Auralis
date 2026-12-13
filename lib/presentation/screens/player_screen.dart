import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/track.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/audio_visualizer.dart';
import '../widgets/cover_art.dart';
import '../widgets/transport.dart';
import '../widgets/ui_bits.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({
    super.key,
    this.compact = false,
    this.onOpenArtist,
    this.onOpenDiscover,
  });

  final bool compact;
  final ValueChanged<String>? onOpenArtist;
  final VoidCallback? onOpenDiscover;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final library = context.watch<LibraryController>();
    final settings = context.watch<SettingsController>();
    final track = player.current;

    if (track == null) {
      return EmptyState(
        icon: Icons.music_note_rounded,
        title: 'Aucun morceau en lecture',
        message: 'Importe un fichier audio ou choisis une piste de la bibliothèque.',
        action: FilledButton.icon(
          onPressed: () async {
            final result = await library.pickAndImport();
            if (context.mounted) showAuralisSnack(context, result.message);
          },
          icon: const Icon(Icons.library_add_rounded, size: 18),
          label: const Text('Importer de la musique'),
        ),
      );
    }

    final tokens = Theme.of(context).extension<AuralisTokens>()!;
    final theme = Theme.of(context);

    final coverSize = compact
        ? (MediaQuery.sizeOf(context).width * 0.62).clamp(190.0, 280.0)
        : (MediaQuery.sizeOf(context).height * 0.31).clamp(220.0, 330.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!compact) ...[
              _PlayerTopBar(track: track, player: player, settings: settings),
              const SizedBox(height: 18),
            ],
            Flexible(
              flex: 0,
              child: BreathingCoverArt(
                track: track,
                size: coverSize,
                radius: compact ? 22 : 26,
                playing: player.isPlaying,
                reduceMotion: settings.reduceMotion,
              ),
            ),
            SizedBox(height: compact ? 16 : 22),
            _VisualizerCard(player: player, settings: settings),
            SizedBox(height: compact ? 14 : 20),
            _TrackHeading(
              track: track,
              player: player,
              compact: compact,
              onOpenArtist: onOpenArtist,
              onOpenDiscover: onOpenDiscover,
            ),
            SizedBox(height: compact ? 12 : 18),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: compact ? 620 : 640),
              child: TrackProgress(compact: compact),
            ),
            SizedBox(height: compact ? 2 : 4),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: compact ? 620 : 660),
              child: TransportControls(
                compact: compact,
                showShuffleRepeat: !compact,
              ),
            ),
            SizedBox(height: compact ? 12 : 18),
            _QuickTools(player: player, settings: settings, compact: compact),
            if (!compact) ...[
              const SizedBox(height: 12),
              const _EnrichActions(),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: const VolumeSlider(),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  StatusDot(color: tokens.hiRes),
                  const SizedBox(width: 8),
                  Text(
                    'Moteur Hi-Res · ${track.qualityLabel} · ${track.source.label}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ],
        );

        if (compact) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
            child: content,
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 14, 32, 22),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 36),
            child: content,
          ),
        );
      },
    );
  }
}

class _PlayerTopBar extends StatelessWidget {
  const _PlayerTopBar({required this.track, required this.player, required this.settings});

  final Track track;
  final PlayerController player;
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<AuralisTokens>()!;
    final scheme = theme.colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusDot(color: player.isPlaying ? tokens.accent : scheme.outline),
              const SizedBox(width: 8),
              Text(
                '${track.source.label.toUpperCase()} · ${track.format}',
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          player.isPlaying ? 'Lecture en direct' : 'En pause',
          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const Spacer(),
        _VisualizerStyleSelector(settings: settings),
        const SizedBox(width: 8),
        _EdgeStyleButton(settings: settings),
      ],
    );
  }
}

class _VisualizerCard extends StatelessWidget {
  const _VisualizerCard({required this.player, required this.settings});

  final PlayerController player;
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.8)),
        ),
        child: Column(
          children: [
            AudioVisualizer(
              playing: player.isPlaying,
              style: settings.visualizerStyle,
              accent: tokens.accent,
              secondary: tokens.hiRes,
              height: 54,
              reduceMotion: settings.reduceMotion,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  settings.visualizerStyle.label.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
                ),
                const Spacer(),
                Text(
                  '${player.durationLabel} · ${(player.duration.inMilliseconds / 1000).toStringAsFixed(1)} s',
                  style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackHeading extends StatelessWidget {
  const _TrackHeading({
    required this.track,
    required this.player,
    required this.compact,
    this.onOpenArtist,
    this.onOpenDiscover,
  });

  final Track track;
  final PlayerController player;
  final bool compact;
  final ValueChanged<String>? onOpenArtist;
  final VoidCallback? onOpenDiscover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                Text(
                  track.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: compact ? TextAlign.start : TextAlign.center,
                  style: (compact ? theme.textTheme.displaySmall : theme.textTheme.displayLarge)
                      ?.copyWith(height: 1.06),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: onOpenArtist == null ? null : () => onOpenArtist!(track.artist),
                      child: ArtistAvatar(
                        artist: track.artist,
                        imageAsset: track.artistImageAsset,
                        imagePath: track.artistImagePath,
                        imageUrl: track.artistImageUrl,
                        size: compact ? 24 : 26,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: GestureDetector(
                        onTap: onOpenArtist == null ? null : () => onOpenArtist!(track.artist),
                        child: Text(
                          track.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              IconCircleButton(
                icon: player.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                tooltip: player.isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
                active: player.isFavorite,
                filled: false,
                size: compact ? 38 : 40,
                onTap: player.toggleFavoriteCurrent,
              ),
              if (compact && onOpenDiscover != null) ...[
                const SizedBox(height: 8),
                IconCircleButton(
                  icon: Icons.travel_explore_rounded,
                  tooltip: 'Découvrir en ligne',
                  size: 38,
                  onTap: onOpenDiscover,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickTools extends StatelessWidget {
  const _QuickTools({required this.player, required this.settings, required this.compact});

  final PlayerController player;
  final SettingsController settings;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _QuickChip(
          icon: Icons.surround_sound_rounded,
          label: settings.spatialEnabled ? 'Spatial 3D' : 'Spatial off',
          active: settings.spatialEnabled,
          onTap: player.toggleSpatial,
        ),
        _QuickChip(
          icon: Icons.speed_rounded,
          label: formatSpeed(settings.playbackSpeed),
          mono: true,
          onTap: player.cycleSpeed,
        ),
        _QuickChip(
          icon: Icons.timer_outlined,
          label: player.sleepMinutes == 0 ? 'Minuteur' : player.sleepLabel,
          active: player.sleepMinutes > 0,
          onTap: player.cycleSleepTimer,
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.icon,
    required this.label,
    this.active = false,
    this.mono = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool mono;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<AuralisTokens>()!;
    final scheme = theme.colorScheme;
    return Material(
      color: active ? tokens.accent : scheme.surfaceContainer,
      shape: StadiumBorder(
        side: BorderSide(color: active ? tokens.accent : scheme.outlineVariant),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: active ? Colors.white : scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                label,
                style: (mono ? theme.textTheme.labelSmall : theme.textTheme.labelMedium)
                    ?.copyWith(color: active ? Colors.white : scheme.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EnrichActions extends StatelessWidget {
  const _EnrichActions();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final library = context.read<LibraryController>();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: player.lyricsBusy
              ? null
              : () async {
                  final message = await player.fetchLyricsForCurrent();
                  if (context.mounted) showAuralisSnack(context, message);
                },
          icon: player.lyricsBusy
              ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.lyrics_outlined, size: 17),
          label: const Text('Paroles'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: player.artworkBusy
              ? null
              : () async {
                  final message = await player.fetchArtworkForCurrent();
                  if (context.mounted) showAuralisSnack(context, message);
                },
          icon: player.artworkBusy
              ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.image_search_rounded, size: 17),
          label: const Text('Visuel'),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Importer des paroles .lrc',
          onPressed: () async {
            final lyrics = await library.pickLyricsFile();
            if (lyrics != null) {
              player.setLyricsForCurrent(lyrics);
              if (context.mounted) showAuralisSnack(context, 'Paroles importées');
            }
          },
          icon: const Icon(Icons.file_open_outlined, size: 19),
        ),
      ],
    );
  }
}

class _VisualizerStyleSelector extends StatelessWidget {
  const _VisualizerStyleSelector({required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final style in VisualizerStyle.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Material(
                color: settings.visualizerStyle == style ? tokens.accent : Colors.transparent,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => settings.setVisualizerStyle(style),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      style.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: settings.visualizerStyle == style ? Colors.white : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EdgeStyleButton extends StatelessWidget {
  const _EdgeStyleButton({required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Tooltip(
      message: 'Style d’animation des bords',
      child: OutlinedButton.icon(
        onPressed: () {
          final values = EdgeStyle.values;
          final next = values[(values.indexOf(settings.edgeStyle) + 1) % values.length];
          settings.setEdgeStyle(next);
        },
        icon: const Icon(Icons.auto_awesome_rounded, size: 16),
        label: Text('Bords: ${settings.edgeStyle.label}'),
        style: OutlinedButton.styleFrom(
          textStyle: theme.textTheme.labelSmall,
          foregroundColor: scheme.onSurface,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ),
    );
  }
}
