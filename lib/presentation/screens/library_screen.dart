import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/track.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/cover_art.dart';
import '../widgets/track_tile.dart';
import '../widgets/ui_bits.dart';

enum LibraryFilter {
  all('Tout'),
  favorites('Favoris'),
  local('Fichiers locaux'),
  demo('Démo');

  const LibraryFilter(this.label);
  final String label;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.onOpenArtist, this.compact = false});

  final ValueChanged<String>? onOpenArtist;
  final bool compact;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _search = TextEditingController();
  LibraryFilter _filter = LibraryFilter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      if (_query != _search.text) setState(() => _query = _search.text);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Track> _visibleTracks(List<Track> source) {
    final query = normalize(_query);
    return source.where((track) {
      final matchesFilter = switch (_filter) {
        LibraryFilter.all => true,
        LibraryFilter.favorites => track.favorite,
        LibraryFilter.local => track.source == TrackSource.local,
        LibraryFilter.demo => track.isDemo,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      final haystack = normalize('${track.title} ${track.artist} ${track.album}');
      return haystack.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryController>();
    final player = context.watch<PlayerController>();
    final settings = context.watch<SettingsController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tracks = _visibleTracks(library.tracks);
    final allTracks = library.tracks;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = widget.compact || constraints.maxWidth < 720;
        final padding = compact ? 18.0 : 28.0;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padding, compact ? 12 : 20, padding, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: 'Bibliothèque',
                      subtitle:
                          '${pluralize(allTracks.length, 'morceau', 'morceaux')} · ${pluralize(library.artists.length, 'artiste', 'artistes')} · ${library.demoCount} démo',
                      trailing: compact
                          ? null
                          : Row(
                              children: [
                                PillChip(
                                  label: 'Importer',
                                  icon: Icons.library_add_rounded,
                                  selected: true,
                                  onTap: () async {
                                    final result = await library.pickAndImport();
                                    if (context.mounted) showAuralisSnack(context, result.message);
                                  },
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  tooltip: 'Lecteur en cours',
                                  onPressed: player.current == null ? null : () {},
                                  icon: const Icon(Icons.play_circle_outline_rounded),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Rechercher un titre, un artiste, un album…',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Effacer',
                                onPressed: () {
                                  _search.clear();
                                  FocusScope.of(context).unfocus();
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final filter in LibraryFilter.values)
                          PillChip(
                            label: filter.label,
                            selected: _filter == filter,
                            dense: true,
                            onTap: () => setState(() => _filter = filter),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (allTracks.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(padding, compact ? 18 : 24, padding, 0),
                sliver: SliverToBoxAdapter(
                  child: _CollectionsRow(
                    tracks: allTracks,
                    onOpenArtist: widget.onOpenArtist,
                    compact: compact,
                  ),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(padding, 24, padding, 10),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Text(
                      _filter == LibraryFilter.all ? 'Morceaux disponibles' : _filter.label,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${tracks.length}',
                      style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const Spacer(),
                    if (tracks.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => player.playTrack(tracks.first, queue: tracks),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: const Text('Tout lire'),
                      ),
                  ],
                ),
              ),
            ),
            if (tracks.isEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(padding, 12, padding, 40),
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    icon: _query.isEmpty
                        ? Icons.library_music_outlined
                        : Icons.search_off_rounded,
                    title: _query.isEmpty ? 'Aucun morceau' : 'Aucun résultat',
                    message: _query.isEmpty
                        ? (settings.internetEnabled
                            ? 'Importe tes fichiers locaux ou explore le catalogue en ligne.'
                            : 'Importe tes fichiers audio pour commencer.')
                        : 'Aucun morceau ne correspond à « $_query ».',
                    action: _query.isEmpty
                        ? FilledButton.icon(
                            onPressed: () async {
                              final result = await library.pickAndImport();
                              if (context.mounted) showAuralisSnack(context, result.message);
                            },
                            icon: const Icon(Icons.library_add_rounded, size: 18),
                            label: const Text('Importer de la musique'),
                          )
                        : null,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(padding, 0, padding, 24),
                sliver: SliverList.builder(
                  itemCount: tracks.length,
                  itemBuilder: (context, index) {
                    final track = tracks[index];
                    return TrackTile(
                      track: track,
                      dense: compact,
                      active: track.id == player.current?.id,
                      onOpenArtist: widget.onOpenArtist,
                      onTap: () => player.playTrack(track, queue: tracks),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CollectionsRow extends StatelessWidget {
  const _CollectionsRow({
    required this.tracks,
    this.onOpenArtist,
    this.compact = false,
  });

  final List<Track> tracks;
  final ValueChanged<String>? onOpenArtist;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final artists = <String, List<Track>>{};
    for (final track in tracks) {
      artists.putIfAbsent(track.artist, () => []).add(track);
    }
    final entries = artists.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Collections', style: theme.textTheme.titleLarge),
            const SizedBox(width: 8),
            Text(
              '${entries.length}',
              style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const Spacer(),
            Text(
              'Vos artistes en un geste',
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: compact ? 118 : 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: entries.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final first = entry.value.first;
              final localCount = entry.value.where((t) => t.source == TrackSource.local).length;
              return GestureDetector(
                onTap: onOpenArtist == null ? null : () => onOpenArtist!(entry.key),
                child: Container(
                  width: compact ? 210 : 232,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      CoverArt(track: first, size: compact ? 60 : 70, radius: 12, iconSize: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              entry.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              pluralize(entry.value.length, 'titre', 'titres'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                StatusDot(
                                  size: 6,
                                  color: localCount > 0 ? tokens.hiRes : tokens.accent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    localCount > 0 ? 'LOCAL · ${first.format}' : 'EN LIGNE',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: localCount > 0 ? tokens.hiRes : tokens.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
