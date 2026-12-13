import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/cover_art.dart';
import '../widgets/equalizer_panel.dart';
import '../widgets/transport.dart';
import '../widgets/ui_bits.dart';

class EqualizerScreen extends StatelessWidget {
  const EqualizerScreen({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final settings = context.watch<SettingsController>();
    final library = context.watch<LibraryController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final track = player.current;
    final isCompact = compact || MediaQuery.sizeOf(context).width < 760;
    final padding = isCompact ? 18.0 : 28.0;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, isCompact ? 12 : 20, padding, 0),
          sliver: SliverToBoxAdapter(
            child: SectionHeader(
              title: 'Égaliseur Studio',
              subtitle:
                  'Sculpte la réponse en fréquence et la spatialisation en temps réel via le moteur audio.',
              trailing: isCompact
                  ? null
                  : PillChip(
                      label: settings.eqEnabled ? 'Égaliseur actif' : 'Désactivé',
                      icon: Icons.tune_rounded,
                      selected: settings.eqEnabled,
                      onTap: player.toggleEq,
                    ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 18, padding, 0),
          sliver: SliverToBoxAdapter(
            child: GlassPanel(
              radius: 20,
              padding: EdgeInsets.all(isCompact ? 16 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (track != null) ...[
                        CoverArt(track: track, size: 46, radius: 11, iconSize: 16),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track?.title ?? 'Aucun morceau',
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              track == null
                                  ? 'Sélectionne un morceau pour entendre le traitement.'
                                  : '${track.artist} · ${track.qualityLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isCompact)
                        Text(
                          settings.eqPreset.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  EqualizerPanel(compact: isCompact, showHeader: false),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 16, padding, 0),
          sliver: SliverToBoxAdapter(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 760;
                final spatial = _SpatialCard(settings: settings);
                final extras = _PlaybackCard(player: player, settings: settings);
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: spatial),
                      const SizedBox(width: 12),
                      Expanded(child: extras),
                    ],
                  );
                }
                return Column(
                  children: [
                    spatial,
                    const SizedBox(height: 12),
                    extras,
                  ],
                );
              },
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 16, padding, 0),
          sliver: SliverToBoxAdapter(
            child: GlassPanel(
              radius: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 18, color: tokens.hiRes),
                      const SizedBox(width: 8),
                      Text('Moteur audio', style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Les filtres sont appliqués à la sortie libmpv (equalizer biquad, 5 bandes). '
                    'Le traitement spatial élargit légèrement l’image stéréo sans dégrader la dynamique.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      PillChip(
                        label: '${library.count} morceaux',
                        dense: true,
                        mono: true,
                      ),
                      PillChip(
                        label: formatGain(settings.eqBands.reduce((a, b) => a + b) / settings.eqBands.length),
                        dense: true,
                        mono: true,
                      ),
                      PillChip(
                        label: '${settings.eqBands.length} bandes',
                        dense: true,
                        mono: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 28)),
      ],
    );
  }
}

class _SpatialCard extends StatelessWidget {
  const _SpatialCard({required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return GlassPanel(
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Spatialisation 3D', style: theme.textTheme.titleMedium),
                    Text(
                      settings.spatialEnabled ? 'Image stéréo élargie' : 'Désactivée',
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: settings.spatialEnabled,
                onChanged: settings.setSpatialEnabled,
                activeTrackColor: tokens.accent.withValues(alpha: 0.6),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.surround_sound_rounded, size: 18, color: tokens.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Recommandé avec un casque. Le traitement reste transparent sur les enceintes.',
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlaybackCard extends StatelessWidget {
  const _PlaybackCard({required this.player, required this.settings});

  final PlayerController player;
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return GlassPanel(
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Lecteur', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Vitesse · ${formatSpeed(settings.playbackSpeed)}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              for (final speed in const [1.0, 1.25, 1.5])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: PillChip(
                    label: formatSpeed(speed),
                    dense: true,
                    mono: true,
                    selected: (settings.playbackSpeed - speed).abs() < 0.01,
                    onTap: () => settings.setPlaybackSpeed(speed),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          VolumeSlider(),
          const SizedBox(height: 6),
          Row(
            children: [
              StatusDot(color: player.isPlaying ? tokens.accent : scheme.outline),
              const SizedBox(width: 8),
              Text(
                player.isPlaying ? 'Lecture en cours' : 'En pause',
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: player.cycleSleepTimer,
                icon: const Icon(Icons.timer_outlined, size: 17),
                label: Text(player.sleepLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
