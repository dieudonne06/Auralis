import 'package:flutter/material.dart';

import '../../core/theme/auralis_theme.dart';
import '../../data/models/lyrics.dart';
import 'ui_bits.dart';

class LyricsView extends StatefulWidget {
  const LyricsView({
    super.key,
    this.lyrics,
    this.position = Duration.zero,
    this.playing = false,
    this.onFetch,
    this.onImport,
    this.busy = false,
    this.onSeek,
    this.compact = false,
  });

  final SongLyrics? lyrics;
  final Duration position;
  final bool playing;
  final Future<void> Function()? onFetch;
  final Future<void> Function()? onImport;
  final bool busy;
  final ValueChanged<Duration>? onSeek;
  final bool compact;

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _keys = {};
  int _activeIndex = -1;

  @override
  void initState() {
    super.initState();
    _activeIndex = _computeActiveIndex();
  }

  @override
  void didUpdateWidget(covariant LyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _computeActiveIndex();
    if (next != _activeIndex) {
      _activeIndex = next;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToActive());
    }
  }

  int _computeActiveIndex() {
    final lines = widget.lyrics?.lines ?? const <LyricLine>[];
    if (lines.isEmpty) return -1;
    var index = 0;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].time <= widget.position) {
        index = i;
      } else {
        break;
      }
    }
    return index;
  }

  void _scrollToActive() {
    final key = _keys[_activeIndex];
    final context = key?.currentContext;
    if (context == null || !mounted) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.42,
      duration: const Duration(milliseconds: 480),
      curve: const Cubic(0.2, 0, 0, 1),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = theme.extension<AuralisTokens>()!;
    final lyrics = widget.lyrics;

    if (lyrics == null || lyrics.isEmpty) {
      return _EmptyLyrics(
        busy: widget.busy,
        onFetch: widget.onFetch,
        onImport: widget.onImport,
      );
    }

    if (!lyrics.isSynced) {
      final lines = (lyrics.plain ?? '')
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      return ListView.separated(
        controller: _scrollController,
        padding: EdgeInsets.only(
          top: widget.compact ? 8 : 24,
          bottom: 24,
          left: 2,
          right: 2,
        ),
        itemCount: lines.length,
        separatorBuilder: (context, index) => SizedBox(height: widget.compact ? 12 : 18),
        itemBuilder: (context, index) {
          return Text(
            lines[index],
            style: theme.textTheme.bodyLarge?.copyWith(
              height: 1.6,
              color: scheme.onSurface.withValues(alpha: 0.86),
            ),
          );
        },
      );
    }

    return Column(
      children: [
        if (!widget.compact)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                StatusDot(color: tokens.hiRes),
                const SizedBox(width: 8),
                Text(
                  'SYNC · ${lyrics.source.toUpperCase()}',
                  style: theme.textTheme.labelSmall?.copyWith(color: tokens.hiRes),
                ),
                const Spacer(),
                if (widget.onFetch != null)
                  IconButton(
                    tooltip: 'Actualiser les paroles',
                    onPressed: widget.busy ? null : widget.onFetch,
                    icon: widget.busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                  ),
              ],
            ),
          ),
        Expanded(
          child: ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: const [0, 0.09, 0.9, 1],
            ).createShader(bounds),
            blendMode: BlendMode.dstIn,
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.symmetric(vertical: widget.compact ? 40 : 64),
              itemCount: lyrics.lines.length,
              itemBuilder: (context, index) {
                final line = lyrics.lines[index];
                final isActive = index == _activeIndex;
                final isPast = index < _activeIndex;
                final lineStyle = isActive
                    ? (widget.compact ? theme.textTheme.titleLarge : theme.textTheme.headlineSmall)
                        ?.copyWith(color: tokens.accent, height: 1.35)
                    : theme.textTheme.bodyLarge?.copyWith(
                        height: 1.45,
                        color: scheme.onSurface.withValues(alpha: isPast ? 0.42 : 0.58),
                      );
                return KeyedSubtree(
                  key: _keys.putIfAbsent(index, GlobalKey.new),
                  child: InkWell(
                    onTap: widget.onSeek == null ? null : () => widget.onSeek!(line.time),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: widget.compact ? 9 : 13,
                      ),
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        style: lineStyle ?? const TextStyle(),
                        child: Text(line.text),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyLyrics extends StatelessWidget {
  const _EmptyLyrics({this.onFetch, this.onImport, this.busy = false});

  final Future<void> Function()? onFetch;
  final Future<void> Function()? onImport;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lyrics_outlined,
                size: 34,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 14),
              Text('Paroles indisponibles', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                'Importe un fichier .lrc ou cherche les paroles synchronisées en ligne.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (onFetch != null)
                    FilledButton.icon(
                      onPressed: busy ? null : onFetch,
                      icon: busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.travel_explore_rounded, size: 18),
                      label: const Text('Chercher en ligne'),
                    ),
                  if (onImport != null)
                    OutlinedButton.icon(
                      onPressed: onImport,
                      icon: const Icon(Icons.file_open_outlined, size: 18),
                      label: const Text('Fichier .lrc'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
