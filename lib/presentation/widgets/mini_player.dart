import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../controllers/player_controller.dart';
import 'cover_art.dart';

/// Barre de lecture réduite affichée sous les écrans de contenu.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, this.onOpenPlayer, this.dense = false});

  final VoidCallback? onOpenPlayer;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerController>();
    final track = player.current;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;

    if (track == null) return const SizedBox.shrink();

    return Material(
      color: scheme.surfaceContainerHigh,
      child: InkWell(
        onTap: onOpenPlayer,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.8)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 2,
                child: LinearProgressIndicator(
                  value: player.progress,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation(tokens.accent),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: dense ? 12 : 18,
                  vertical: dense ? 8 : 10,
                ),
                child: Row(
                  children: [
                    CoverArt(
                      track: track,
                      size: dense ? 38 : 44,
                      radius: 10,
                      iconSize: 15,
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
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            '${track.artist} · ${player.positionLabel} / ${player.durationLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!dense) ...[
                      Text(
                        formatSpeed(context.watch<PlayerController>().settings.playbackSpeed),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    IconButton(
                      tooltip: 'Morceau précédent',
                      onPressed: player.previous,
                      icon: const Icon(Icons.skip_previous_rounded, size: 22),
                    ),
                    _MiniPlay(player: player, dense: dense),
                    IconButton(
                      tooltip: 'Morceau suivant',
                      onPressed: player.next,
                      icon: const Icon(Icons.skip_next_rounded, size: 22),
                    ),
                    if (!dense)
                      Icon(
                        player.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: player.isFavorite ? tokens.accent : scheme.onSurfaceVariant,
                        size: 18,
                      ),
                    if (!dense) const SizedBox(width: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniPlay extends StatelessWidget {
  const _MiniPlay({required this.player, required this.dense});

  final PlayerController player;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AuralisTokens>()!;
    final size = dense ? 38.0 : 42.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: tokens.accent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: player.togglePlay,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: Colors.white,
              size: size * 0.56,
            ),
          ),
        ),
      ),
    );
  }
}
