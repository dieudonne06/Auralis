import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/app_settings.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/theme_switcher.dart';
import '../widgets/ui_bits.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final library = context.watch<LibraryController>();
    final player = context.watch<PlayerController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final isCompact = compact || MediaQuery.sizeOf(context).width < 760;
    final padding = isCompact ? 18.0 : 28.0;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, isCompact ? 12 : 20, padding, 0),
          sliver: SliverToBoxAdapter(
            child: SectionHeader(
              title: 'Paramètres & Thèmes',
              subtitle:
                  'Personnalise l’ambiance visuelle, les animations et le comportement de la bibliothèque.',
              trailing: isCompact
                  ? null
                  : Row(
                      children: [
                        PillChip(
                          label: settings.darkMode ? 'Mode sombre' : 'Mode clair',
                          icon: settings.darkMode
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          selected: true,
                          onTap: settings.toggleDarkMode,
                        ),
                        const SizedBox(width: 8),
                        const ThemeDots(size: 18),
                      ],
                    ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 20, padding, 0),
          sliver: SliverToBoxAdapter(
            child: _SettingsSection(
              title: 'Thèmes visuels',
              subtitle: '4 ambiances · application instantanée',
              icon: Icons.palette_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ThemeGrid(),
                  const SizedBox(height: 12),
                  _SettingSwitch(
                    title: 'Mode sombre',
                    subtitle: 'Surfaces obsidienne ou ivoire haute lisibilité.',
                    icon: settings.darkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    value: settings.darkMode,
                    onChanged: settings.setDarkMode,
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 14, padding, 0),
          sliver: SliverToBoxAdapter(
            child: _SettingsSection(
              title: 'Animations',
              subtitle: 'Visualiseur, bords et respect de la réduction de mouvement.',
              icon: Icons.auto_awesome_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Style du visualiseur', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final style in VisualizerStyle.values)
                        PillChip(
                          label: style.label,
                          dense: true,
                          selected: settings.visualizerStyle == style,
                          onTap: () => settings.setVisualizerStyle(style),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Pulsation des bords', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final style in EdgeStyle.values)
                        PillChip(
                          label: style.label,
                          dense: true,
                          selected: settings.edgeStyle == style,
                          onTap: () => settings.setEdgeStyle(style),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SettingSwitch(
                    title: 'Réduire les animations',
                    subtitle: 'Désactive la respiration de la pochette et les bords animés.',
                    icon: Icons.motion_photos_off_rounded,
                    value: settings.reduceMotion,
                    onChanged: settings.setReduceMotion,
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 14, padding, 0),
          sliver: SliverToBoxAdapter(
            child: _SettingsSection(
              title: 'Contenu en ligne',
              subtitle: 'Paroles LRCLIB · visuels Deezer et iTunes · aucune clé requise.',
              icon: Icons.public_rounded,
              child: Column(
                children: [
                  _SettingSwitch(
                    title: 'Accès internet',
                    subtitle: 'Autorise la recherche de paroles et de visuels.',
                    icon: Icons.wifi_rounded,
                    value: settings.internetEnabled,
                    onChanged: settings.setInternetEnabled,
                  ),
                  _SettingSwitch(
                    title: 'Paroles automatiques',
                    subtitle: 'Cherche les paroles synchronisées à la lecture.',
                    icon: Icons.lyrics_outlined,
                    value: settings.autoFetchLyrics,
                    onChanged: settings.setAutoFetchLyrics,
                    enabled: settings.internetEnabled,
                  ),
                  _SettingSwitch(
                    title: 'Visuels automatiques',
                    subtitle: 'Récupère pochette et portrait d’artiste manquants.',
                    icon: Icons.image_search_rounded,
                    value: settings.autoFetchArtwork,
                    onChanged: settings.setAutoFetchArtwork,
                    enabled: settings.internetEnabled,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Enrichir toute la bibliothèque (paroles + visuels).',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: !settings.internetEnabled || library.count == 0
                            ? null
                            : () async {
                                final tracks = library.tracks;
                                var updated = 0;
                                for (final track in tracks) {
                                  final lyrics = await player.fetchLyricsFor(track);
                                  final artwork = await player.fetchArtworkFor(track);
                                  if (lyrics.contains('import') || artwork.contains('importé')) {
                                    updated++;
                                  }
                                }
                                if (context.mounted) {
                                  showAuralisSnack(
                                    context,
                                    updated == 0
                                        ? 'Aucun contenu trouvé pour la bibliothèque'
                                        : '$updated morceau${updated > 1 ? 'x' : ''} enrichi${updated > 1 ? 's' : ''}',
                                  );
                                }
                              },
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 17),
                        label: const Text('Tout enrichir'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 14, padding, 0),
          sliver: SliverToBoxAdapter(
            child: _SettingsSection(
              title: 'Bibliothèque',
              subtitle:
                  '${pluralize(library.count, 'morceau', 'morceaux')} · ${pluralize(library.demoCount, 'démo', 'démos')} · ${pluralize(library.localTracks.length, 'fichier local', 'fichiers locaux')}',
              icon: Icons.library_music_outlined,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      final result = await library.pickAndImport();
                      if (context.mounted) showAuralisSnack(context, result.message);
                    },
                    icon: const Icon(Icons.library_add_rounded, size: 18),
                    label: const Text('Importer des fichiers'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await library.restoreDemoCatalog();
                      if (context.mounted) {
                        showAuralisSnack(context, 'Catalogue de démonstration restauré');
                      }
                    },
                    icon: const Icon(Icons.restart_alt_rounded, size: 17),
                    label: const Text('Restaurer la démo'),
                  ),
                  TextButton.icon(
                    onPressed: () => _confirmReset(context, library),
                    icon: Icon(Icons.delete_outline_rounded, size: 17, color: scheme.error),
                    label: Text(
                      'Vider la bibliothèque',
                      style: TextStyle(color: scheme.error),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 14, padding, 0),
          sliver: SliverToBoxAdapter(
            child: GlassPanel(
              radius: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: tokens.accent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.graphic_eq_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Auralis Studio Hi-Res', style: theme.textTheme.titleMedium),
                            Text(
                              'Version 0.1.0 · Flutter multiplateforme',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusDot(color: tokens.hiRes),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Lecteur audio local et streaming avec paroles synchronisées, visuels en ligne, '
                    'égaliseur 5 bandes et visualiseur réactif. Moteur média_kit / libmpv.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: const [
                      PillChip(label: 'Flutter 3', dense: true, mono: true),
                      PillChip(label: 'media_kit', dense: true, mono: true),
                      PillChip(label: 'LRCLIB', dense: true, mono: true),
                      PillChip(label: 'Deezer', dense: true, mono: true),
                      PillChip(label: 'iTunes', dense: true, mono: true),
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

  Future<void> _confirmReset(BuildContext context, LibraryController library) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vider la bibliothèque ?'),
        content: const Text(
          'Tous les morceaux importés et le catalogue de démonstration seront retirés. '
          'Les fichiers audio sur ton disque restent intacts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Vider'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await library.resetLibrary();
    if (context.mounted) showAuralisSnack(context, 'Bibliothèque vidée');
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return GlassPanel(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: tokens.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: enabled ? onChanged : null,
              activeTrackColor: tokens.accent.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
