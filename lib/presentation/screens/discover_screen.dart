import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/track.dart';
import '../../data/services/online_catalog_service.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/cover_art.dart';
import '../widgets/track_tile.dart';
import '../widgets/ui_bits.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, this.onOpenArtist, this.compact = false});

  final ValueChanged<String>? onOpenArtist;
  final bool compact;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;
  List<OnlineTrack> _online = const [];
  bool _busy = false;
  bool _hasSearched = false;
  String? _error;
  String _query = '';

  static const _genres = ['Tout', 'Synth-Wave', 'Soul', 'Ambient', 'Électro'];

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _online = const [];
        _hasSearched = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () => _runSearch(value));
  }

  Future<void> _runSearch(String query) async {
    final settings = context.read<SettingsController>();
    if (!settings.internetEnabled) {
      setState(() {
        _error = 'Active l’accès internet dans les paramètres pour chercher en ligne.';
        _online = const [];
        _hasSearched = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _hasSearched = true;
    });
    final catalog = context.read<OnlineCatalogService>();
    final results = await catalog.searchTracks(query);
    if (!mounted) return;
    setState(() {
      _online = results;
      _busy = false;
      _error = results.isEmpty ? 'Aucun résultat en ligne pour « $query ».' : null;
    });
  }

  Future<void> _playOnline(List<OnlineTrack> results, int index) async {
    final queue = results.map((track) => track.toTrack()).toList();
    final selected = queue[index];
    await context.read<PlayerController>().playTrack(selected, queue: queue);
    if (!mounted) return;
    showAuralisSnack(
      context,
      selected.isPlayable
          ? 'Extrait de 30 s · ${selected.title}'
          : 'Aucun extrait disponible pour « ${selected.title} »',
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryController>();
    final player = context.watch<PlayerController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final compact = widget.compact || MediaQuery.sizeOf(context).width < 760;
    final padding = compact ? 18.0 : 28.0;
    final curated = library.tracks;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, compact ? 12 : 20, padding, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Découverte',
                  subtitle:
                      'Nouveautés, mix personnalisés et recherche en ligne (Deezer · iTunes).',
                  trailing: compact
                      ? null
                      : PillChip(
                          label: 'Recherche en ligne',
                          icon: Icons.travel_explore_rounded,
                          selected: _query.isNotEmpty,
                          onTap: () => _onQueryChanged(_search.text),
                        ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQueryChanged,
                  onSubmitted: _runSearch,
                  decoration: InputDecoration(
                    hintText: 'Artiste, titre, album…',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _busy
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Effacer',
                                onPressed: () {
                                  _search.clear();
                                  _onQueryChanged('');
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
                    for (final genre in _genres)
                      PillChip(
                        label: genre,
                        dense: true,
                        selected: genre == 'Tout',
                        onTap: () {},
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                if (_query.isEmpty)
                  _MixHero(
                    tracks: curated,
                    onPlay: () async {
                      if (curated.isEmpty) return;
                      await player.playTrack(curated.first, queue: curated);
                    },
                    onOpenArtist: widget.onOpenArtist,
                  ),
              ],
            ),
          ),
        ),
        if (_hasSearched)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 22, padding, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Text('Résultats en ligne', style: theme.textTheme.headlineSmall),
                  const SizedBox(width: 10),
                  Text(
                    '${_online.length}',
                    style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const Spacer(),
                  Text(
                    'Aperçus 30 s',
                    style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
                  ),
                ],
              ),
            ),
          ),
        if (_hasSearched && _busy && _online.isEmpty)
          const SliverPadding(
            padding: EdgeInsets.symmetric(vertical: 36),
            sliver: SliverToBoxAdapter(
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (_hasSearched && _error != null)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 12, padding, 12),
            sliver: SliverToBoxAdapter(
              child: GlassPanel(
                child: Row(
                  children: [
                    Icon(Icons.cloud_off_rounded, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _error!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _runSearch(_query),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (_hasSearched)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 0, padding, 20),
            sliver: SliverList.builder(
              itemCount: _online.length,
              itemBuilder: (context, index) {
                final result = _online[index];
                final track = result.toTrack();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _OnlineTile(
                    track: track,
                    provider: result.provider,
                    active: track.id == player.current?.id,
                    onTap: () => _playOnline(_online, index),
                    onOpenArtist: widget.onOpenArtist,
                  ),
                );
              },
            ),
          ),
        if (_query.isEmpty && curated.isNotEmpty) ...[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 26, padding, 10),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Text('Nouveautés & mix personnalisés', style: theme.textTheme.headlineSmall),
                  const Spacer(),
                  Text(
                    '${curated.length} SÉLECTIONS',
                    style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 0, padding, 8),
            sliver: SliverList.builder(
              itemCount: curated.length,
              itemBuilder: (context, index) {
                final track = curated[index];
                return TrackTile(
                  track: track,
                  dense: compact,
                  active: track.id == player.current?.id,
                  onOpenArtist: widget.onOpenArtist,
                  onTap: () => player.playTrack(track, queue: curated),
                );
              },
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 18, padding, 28),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Artistes à découvrir', style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 108,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: library.artists.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final artist = library.artists[index];
                        final artistTracks = library.forArtist(artist);
                        final first = artistTracks.first;
                        return GestureDetector(
                          onTap: widget.onOpenArtist == null
                              ? null
                              : () => widget.onOpenArtist!(artist),
                          child: Container(
                            width: 160,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ArtistAvatar(
                                  artist: artist,
                                  imageAsset: first.artistImageAsset,
                                  imagePath: first.artistImagePath,
                                  imageUrl: first.artistImageUrl,
                                  size: 44,
                                ),
                                const Spacer(),
                                Text(
                                  artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                                Text(
                                  pluralize(artistTracks.length, 'titre', 'titres'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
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
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _OnlineTile extends StatelessWidget {
  const _OnlineTile({
    required this.track,
    required this.provider,
    required this.active,
    required this.onTap,
    this.onOpenArtist,
  });

  final Track track;
  final String provider;
  final bool active;
  final VoidCallback onTap;
  final ValueChanged<String>? onOpenArtist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    return Material(
      color: active ? scheme.surfaceContainerHigh : scheme.surfaceContainer.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? tokens.accent : scheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Row(
            children: [
              CoverArt(track: track, size: 46, radius: 11, iconSize: 16),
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
                      child: Text(
                        '${track.artist}${track.album.isEmpty ? '' : ' · ${track.album}'}',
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
              const SizedBox(width: 8),
              Text(
                formatDuration(track.duration),
                style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(width: 8),
              PillChip(
                label: provider.toUpperCase(),
                dense: true,
                mono: true,
                accent: tokens.hiRes,
              ),
              const SizedBox(width: 6),
              Icon(Icons.play_arrow_rounded, size: 20, color: tokens.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _MixHero extends StatelessWidget {
  const _MixHero({required this.tracks, required this.onPlay, this.onOpenArtist});

  final List<Track> tracks;
  final VoidCallback onPlay;
  final ValueChanged<String>? onOpenArtist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final lead = tracks.isEmpty ? null : tracks.first;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(scheme.surfaceContainerHigh, tokens.accent, 0.28)!,
            Color.lerp(scheme.surfaceContainerHigh, tokens.hiRes, 0.16)!,
          ],
        ),
        border: Border.all(color: tokens.accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          if (lead != null) ...[
            CoverArt(track: lead, size: 96, radius: 18, glow: true, iconSize: 30),
            const SizedBox(width: 18),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MIX PERSONNALISÉ · HI-RES 24-BIT',
                  style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
                ),
                const SizedBox(height: 5),
                Text(
                  'Pulsations Nocturnes',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  lead == null
                      ? 'Importe des fichiers pour générer un mix à partir de ta bibliothèque.'
                      : 'Une sélection dynamique autour de ${tracks.map((e) => e.artist).toSet().take(3).join(', ')} et de la scène électro locale.',
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: lead == null ? null : onPlay,
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Écouter le mix'),
                    ),
                    OutlinedButton.icon(
                      onPressed: lead == null || onOpenArtist == null
                          ? null
                          : () => onOpenArtist!(lead.artist),
                      icon: const Icon(Icons.person_outline_rounded, size: 17),
                      label: const Text('Voir l’artiste'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
