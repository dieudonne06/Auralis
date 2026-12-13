import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/track.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/settings_controller.dart';
import 'cover_art.dart';
import 'ui_bits.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    this.onTap,
    this.onOpenArtist,
    this.active = false,
    this.showMenu = true,
    this.showFavorite = true,
    this.trailing,
    this.dense = false,
  });

  final Track track;
  final VoidCallback? onTap;
  final ValueChanged<String>? onOpenArtist;
  final bool active;
  final bool showMenu;
  final bool showFavorite;
  final Widget? trailing;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;

    return Padding(
      padding: EdgeInsets.only(bottom: dense ? 6 : 8),
      child: Material(
        color: active ? scheme.surfaceContainerHigh : scheme.surfaceContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: dense ? 10 : 12,
              vertical: dense ? 8 : 9,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active ? tokens.accent : scheme.outlineVariant.withValues(alpha: 0.65),
                width: active ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    CoverArt(
                      track: track,
                      size: dense ? 40 : 46,
                      radius: 11,
                      iconSize: 16,
                    ),
                    if (active)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.graphic_eq_rounded,
                            color: Colors.white,
                            size: dense ? 18 : 20,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: active ? tokens.accent : scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      GestureDetector(
                        onTap: onOpenArtist == null ? null : () => onOpenArtist!(track.artist),
                        child: Row(
                          children: [
                            ArtistAvatar(
                              artist: track.artist,
                              imageAsset: track.artistImageAsset,
                              imagePath: track.artistImagePath,
                              imageUrl: track.artistImageUrl,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${track.artist} · ${track.qualityLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (track.duration != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    formatDuration(track.duration),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (showFavorite)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: track.favorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
                    onPressed: () {
                      context.read<LibraryController>().toggleFavorite(track.id);
                    },
                    icon: Icon(
                      track.favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      size: 18,
                      color: track.favorite ? tokens.accent : scheme.onSurfaceVariant,
                    ),
                  ),
                ?trailing,
                if (showMenu) _TrackMenu(track: track, onOpenArtist: onOpenArtist),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackMenu extends StatelessWidget {
  const _TrackMenu({required this.track, this.onOpenArtist});

  final Track track;
  final ValueChanged<String>? onOpenArtist;

  @override
  Widget build(BuildContext context) {
    final player = context.read<PlayerController>();
    final library = context.read<LibraryController>();
    final settings = context.read<SettingsController>();

    return PopupMenuButton<String>(
      tooltip: 'Actions',
      icon: Icon(
        Icons.more_vert_rounded,
        size: 18,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 230),
      onSelected: (action) async {
        switch (action) {
          case 'play':
            await player.playTrack(track, queue: library.tracks);
          case 'lyrics':
            final message = await player.fetchLyricsFor(track);
            if (context.mounted) showAuralisSnack(context, message);
          case 'import_lyrics':
            final lyrics = await library.pickLyricsFile();
            if (lyrics == null) {
              if (context.mounted) showAuralisSnack(context, 'Import annulé');
            } else {
              library.attachLyrics(track.id, lyrics);
              if (context.mounted) {
                showAuralisSnack(
                  context,
                  lyrics.isSynced ? 'Paroles synchronisées importées' : 'Paroles importées',
                );
              }
            }
          case 'artwork':
            final message = await player.fetchArtworkFor(track);
            if (context.mounted) showAuralisSnack(context, message);
          case 'internet':
            final message = await _enrichEverything(
              track,
              player: player,
              internetEnabled: settings.internetEnabled,
            );
            if (context.mounted) showAuralisSnack(context, message);
          case 'artist':
            onOpenArtist?.call(track.artist);
          case 'favorite':
            library.toggleFavorite(track.id);
          case 'remove':
            library.removeTrack(track.id);
            if (context.mounted) showAuralisSnack(context, '« ${track.title} » retiré de la bibliothèque');
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'play',
          child: _MenuRow(icon: Icons.play_arrow_rounded, label: 'Lire maintenant'),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'lyrics',
          child: _MenuRow(icon: Icons.lyrics_outlined, label: 'Paroles en ligne'),
        ),
        const PopupMenuItem(
          value: 'import_lyrics',
          child: _MenuRow(icon: Icons.file_open_outlined, label: 'Importer un fichier .lrc'),
        ),
        const PopupMenuItem(
          value: 'artwork',
          child: _MenuRow(icon: Icons.image_search_rounded, label: 'Visuel en ligne'),
        ),
        const PopupMenuItem(
          value: 'internet',
          child: _MenuRow(icon: Icons.travel_explore_rounded, label: 'Tout enrichir en ligne'),
        ),
        const PopupMenuDivider(),
        if (onOpenArtist != null)
          const PopupMenuItem(
            value: 'artist',
            child: _MenuRow(icon: Icons.person_outline_rounded, label: 'Fiche artiste'),
          ),
        const PopupMenuItem(
          value: 'favorite',
          child: _MenuRow(icon: Icons.favorite_border_rounded, label: 'Basculer favori'),
        ),
        const PopupMenuItem(
          value: 'remove',
          child: _MenuRow(
            icon: Icons.delete_outline_rounded,
            label: 'Retirer de la bibliothèque',
            destructive: true,
          ),
        ),
      ],
    );
  }

  Future<String> _enrichEverything(
    Track track, {
    required PlayerController player,
    required bool internetEnabled,
  }) async {
    if (!internetEnabled) return 'Active l’accès internet dans les paramètres';
    final lyricsMessage = await player.fetchLyricsFor(track);
    final artworkMessage = await player.fetchArtworkFor(track);
    return '$lyricsMessage · $artworkMessage';
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, this.destructive = false});

  final IconData icon;
  final String label;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = destructive ? scheme.error : scheme.onSurface;
    return Row(
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 10),
        Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color)),
      ],
    );
  }
}
