import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/auralis_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/services/online_catalog_service.dart';
import '../controllers/library_controller.dart';
import '../controllers/player_controller.dart';
import '../controllers/settings_controller.dart';
import '../widgets/cover_art.dart';
import '../widgets/track_tile.dart';
import '../widgets/ui_bits.dart';

class ArtistScreen extends StatefulWidget {
  const ArtistScreen({
    super.key,
    required this.artist,
    this.onBack,
    this.onSelectArtist,
    this.compact = false,
  });

  final String artist;
  final VoidCallback? onBack;
  final ValueChanged<String>? onSelectArtist;
  final bool compact;

  @override
  State<ArtistScreen> createState() => _ArtistScreenState();
}

class _ArtistScreenState extends State<ArtistScreen> {
  List<OnlineTrack> _online = const [];
  bool _loading = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadOnline();
  }

  @override
  void didUpdateWidget(covariant ArtistScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artist != widget.artist) {
      _loaded = false;
      _online = const [];
      _loadOnline();
    }
  }

  Future<void> _loadOnline() async {
    final settings = context.read<SettingsController>();
    if (!settings.internetEnabled) return;
    setState(() => _loading = true);
    final results = await context.read<OnlineCatalogService>().tracksByArtist(widget.artist);
    if (!mounted) return;
    setState(() {
      _online = results;
      _loading = false;
      _loaded = true;
    });
  }

  Future<void> _playOnline(OnlineTrack item) async {
    final queue = _online.map((track) => track.toTrack()).toList();
    final track = item.toTrack();
    await context.read<PlayerController>().playTrack(track, queue: queue);
    if (!mounted) return;
    showAuralisSnack(context, 'Extrait de 30 s · ${track.title}');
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

    final artistTracks = library.forArtist(widget.artist);
    final allArtists = library.artists;
    final lead = artistTracks.isEmpty ? null : artistTracks.first;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, compact ? 10 : 18, padding, 0),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                if (widget.onBack != null)
                  IconButton(
                    tooltip: 'Retour',
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                Text(
                  'Fiche artiste',
                  style: theme.textTheme.titleLarge,
                ),
                const Spacer(),
                Text(
                  '${allArtists.length} artistes',
                  style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 8, padding, 0),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                for (final artist in allArtists.take(6)) ...[
                  PillChip(
                    label: artist,
                    dense: true,
                    selected: artist.toLowerCase() == widget.artist.toLowerCase(),
                    onTap: widget.onSelectArtist == null
                        ? null
                        : () => widget.onSelectArtist!(artist),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 18, padding, 0),
          sliver: SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.all(compact ? 18 : 24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(scheme.surfaceContainerHigh, tokens.accent, 0.24)!,
                    Color.lerp(scheme.surfaceContainerHigh, tokens.hiRes, 0.12)!,
                  ],
                ),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ArtistAvatar(
                    artist: widget.artist,
                    imageAsset: lead?.artistImageAsset,
                    imagePath: lead?.artistImagePath,
                    imageUrl: lead?.artistImageUrl,
                    size: compact ? 76 : 104,
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.verified_rounded, size: 15, color: tokens.hiRes),
                            const SizedBox(width: 6),
                            Text(
                              'ARTISTE AURALIS · HI-RES',
                              style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(widget.artist, style: theme.textTheme.displaySmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 22,
                          runSpacing: 8,
                          children: [
                            _Stat(
                              value: artistTracks.isEmpty ? '—' : '${artistTracks.length}',
                              label: 'Titres',
                            ),
                            _Stat(
                              value: artistTracks.isEmpty
                                  ? '—'
                                  : pluralize(
                                      artistTracks.map((t) => t.album).toSet().length,
                                      'album',
                                      'albums',
                                    ),
                              label: 'Albums',
                            ),
                            _Stat(
                              value: lead?.format ?? 'MP3',
                              label: 'Qualité',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: artistTracks.isEmpty
                                  ? null
                                  : () => player.playTrack(artistTracks.first, queue: artistTracks),
                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                              label: const Text('Tout lire'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                if (artistTracks.isEmpty) return;
                                library.toggleFavorite(artistTracks.first.id);
                              },
                              icon: const Icon(Icons.favorite_border_rounded, size: 17),
                              label: const Text('Suivi'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 24, padding, 8),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Text('Titres populaires', style: theme.textTheme.headlineSmall),
                const SizedBox(width: 10),
                Text(
                  'CLASSEMENT STUDIO',
                  style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        if (artistTracks.isEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 8, padding, 8),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Ce morceau vient du catalogue en ligne : ajoute des fichiers locaux pour enrichir cette fiche.',
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(padding, 0, padding, 8),
            sliver: SliverList.builder(
              itemCount: artistTracks.length,
              itemBuilder: (context, index) {
                final track = artistTracks[index];
                return TrackTile(
                  track: track,
                  dense: compact,
                  active: track.id == player.current?.id,
                  onOpenArtist: widget.onSelectArtist,
                  onTap: () => player.playTrack(track, queue: artistTracks),
                );
              },
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 18, padding, 0),
          sliver: SliverToBoxAdapter(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bio = _bioFor(widget.artist);
                final facts = _factsFor(widget.artist);
                final bioCard = GlassPanel(
                  radius: 18,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Biographie', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        bio,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.55,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final fact in facts)
                            PillChip(label: fact, dense: true, mono: true),
                        ],
                      ),
                    ],
                  ),
                );
                final onlineCard = GlassPanel(
                  radius: 18,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Discographie en ligne', style: theme.textTheme.titleMedium),
                          const Spacer(),
                          if (_loading)
                            const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            StatusDot(color: _loaded ? tokens.hiRes : scheme.outline),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (!_loaded && !_loading)
                        Text(
                          'Active l’accès internet pour compléter la discographie.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      else if (_loaded && _online.isEmpty)
                        Text(
                          'Aucune sortie en ligne trouvée pour cet artiste.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (final item in _online.take(5))
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _playOnline(item),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      CoverArt(
                                        track: item.toTrack(),
                                        size: 34,
                                        radius: 8,
                                        iconSize: 12,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.titleSmall,
                                            ),
                                            Text(
                                              item.album.isEmpty
                                                  ? item.provider
                                                  : '${item.album} · ${item.provider}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodySmall?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        formatDuration(item.duration),
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.play_circle_outline_rounded,
                                        size: 20,
                                        color: tokens.accent,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                );
                if (constraints.maxWidth > 760) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: bioCard),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: onlineCard),
                    ],
                  );
                }
                return Column(
                  children: [
                    bioCard,
                    const SizedBox(height: 12),
                    onlineCard,
                  ],
                );
              },
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }

  String _bioFor(String artist) {
    final library = context.read<LibraryController>();
    final tracks = library.forArtist(artist);
    if (tracks.isEmpty) {
      return '$artist est présenté dans le catalogue en ligne Auralis. '
          'Importe ses titres pour construire une fiche locale complète.';
    }
    final albums = tracks.map((track) => track.album).where((album) => album.isNotEmpty).toSet();
    return '$artist façonne une musique électro-acoustique enregistrée en prise directe. '
        'Ses morceaux privilégient la dynamique brute, les timbres chaleureux et une '
        'masterisation haute résolution${albums.isEmpty ? '' : ' (${albums.join(', ')})'}.';
  }

  List<String> _factsFor(String artist) {
    final library = context.read<LibraryController>();
    final tracks = library.forArtist(artist);
    final formats = tracks.map((track) => track.format).toSet();
    return [
      if (formats.isNotEmpty) formats.join(' · '),
      'Master 96 kHz',
      'Prise analogique',
      'Édition Auralis',
    ];
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
