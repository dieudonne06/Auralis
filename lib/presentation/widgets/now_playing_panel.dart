import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../data/models/track.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../widgets/cover_art.dart';
import '../widgets/equalizer_panel.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/ui_bits.dart';

/// Panneau latéral du lecteur desktop : paroles, file d'attente, égaliseur.
class NowPlayingPanel extends StatefulWidget {
  const NowPlayingPanel({super.key, this.onOpenArtist});

  final ValueChanged<String>? onOpenArtist;

  @override
  State<NowPlayingPanel> createState() => _NowPlayingPanelState();
}

class _NowPlayingPanelState extends State<NowPlayingPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final player = context.watch<PlayerController>();

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow.withValues(alpha: 0.55),
        border: Border(left: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                StatusDot(color: player.isPlaying ? tokens.accent : scheme.outline),
                const SizedBox(width: 8),
                Text(
                  player.isPlaying ? 'EN LECTURE' : 'EN PAUSE',
                  style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
                ),
                const Spacer(),
                Text(
                  '${player.positionLabel} / ${player.durationLabel}',
                  style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabs,
            labelStyle: theme.textTheme.labelMedium,
            unselectedLabelStyle: theme.textTheme.labelMedium,
            tabs: const [
              Tab(text: 'Paroles'),
              Tab(text: 'File'),
              Tab(text: 'EQ'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: LyricsView(
                    lyrics: player.lyrics,
                    position: player.position,
                    playing: player.isPlaying,
                    busy: player.lyricsBusy,
                    onSeek: player.seek,
                    onFetch: () async {
                      final message = await player.fetchLyricsForCurrent();
                      if (context.mounted) showAuralisSnack(context, message);
                    },
                    onImport: () async {
                      final library = context.read<LibraryController>();
                      final lyrics = await library.pickLyricsFile();
                      if (lyrics != null) {
                        player.setLyricsForCurrent(lyrics);
                        if (context.mounted) showAuralisSnack(context, 'Paroles importées');
                      }
                    },
                  ),
                ),
                _QueueList(onOpenArtist: widget.onOpenArtist),
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                  child: const EqualizerPanel(compact: true, showHeader: false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueList extends StatelessWidget {
  const _QueueList({this.onOpenArtist});

  final ValueChanged<String>? onOpenArtist;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final queue = player.queue;

    if (queue.isEmpty) {
      return Center(
        child: Text(
          'La file de lecture est vide',
          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
      itemCount: queue.length,
      itemBuilder: (context, index) {
        final track = queue[index];
        final active = track.id == player.current?.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: active ? tokens.accent.withValues(alpha: 0.16) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => player.playTrack(track, queue: player.queue),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      child: active
                          ? Icon(Icons.graphic_eq_rounded, size: 16, color: tokens.accent)
                          : Text(
                              '${index + 1}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                    ),
                    const SizedBox(width: 6),
                    CoverArt(track: track, size: 36, radius: 9, iconSize: 13),
                    const SizedBox(width: 10),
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
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Fiche artiste',
                      onPressed: onOpenArtist == null ? null : () => onOpenArtist!(track.artist),
                      icon: Icon(
                        Icons.person_outline_rounded,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bandeau d'enrichissement internet (paroles + visuels) pour un morceau.
class TrackEnrichBar extends StatelessWidget {
  const TrackEnrichBar({super.key, required this.track, this.compact = false});

  final Track track;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: player.lyricsBusy
              ? null
              : () async {
                  final message = await player.fetchLyricsFor(track);
                  if (context.mounted) showAuralisSnack(context, message);
                },
          icon: player.lyricsBusy
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.lyrics_outlined, size: 17),
          label: const Text('Paroles en ligne'),
        ),
        OutlinedButton.icon(
          onPressed: player.artworkBusy
              ? null
              : () async {
                  final message = await player.fetchArtworkFor(track);
                  if (context.mounted) showAuralisSnack(context, message);
                },
          icon: player.artworkBusy
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.image_search_rounded, size: 17),
          label: const Text('Visuel en ligne'),
        ),
        if (!compact)
          Text(
            'Internet · ${player.settings.internetEnabled ? 'activé' : 'désactivé'}',
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
      ],
    );
  }
}
