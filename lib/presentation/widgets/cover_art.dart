import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/auralis_theme.dart';
import '../../data/models/track.dart';

class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    required this.track,
    this.size = 64,
    this.radius = 16,
    this.glow = false,
    this.iconSize,
  });

  final Track? track;
  final double size;
  final double radius;
  final bool glow;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<AuralisTokens>()!;
    final scheme = theme.colorScheme;
    final track = this.track;

    Widget image;
    if (track?.artworkAsset != null) {
      image = Image.asset(
        track!.artworkAsset!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => _fallback(context),
      );
    } else if (track?.artworkPath != null && File(track!.artworkPath!).existsSync()) {
      image = Image.file(
        File(track.artworkPath!),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => _fallback(context),
      );
    } else if (track?.artworkUrl != null) {
      image = CachedNetworkImage(
        imageUrl: track!.artworkUrl!,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 220),
        placeholder: (context, url) => _fallback(context, loading: true),
        errorWidget: (context, url, error) => _fallback(context),
      );
    } else {
      image = _fallback(context);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: tokens.accent.withValues(alpha: 0.32),
                  blurRadius: size * 0.22,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.3),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(width: size, height: size, child: image),
      ),
    );
  }

  Widget _fallback(BuildContext context, {bool loading = false}) {
    final theme = Theme.of(context);
    final tokens = theme.extension<AuralisTokens>()!;
    final scheme = theme.colorScheme;
    final label = (track?.title ?? 'A').trim();
    final initials = label.isEmpty
        ? 'A'
        : label.split(RegExp(r'\s+')).take(2).map((word) => word.characters.first).join().toUpperCase();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(scheme.surfaceContainerHigh, tokens.accent, 0.4)!,
            Color.lerp(scheme.surfaceContainerLowest, tokens.hiRes, 0.25)!,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -size * 0.2,
            top: -size * 0.2,
            child: Container(
              width: size * 0.8,
              height: size * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.accent.withValues(alpha: 0.25),
              ),
            ),
          ),
          Center(
            child: loading
                ? SizedBox(
                    width: size * 0.24,
                    height: size * 0.24,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    initials,
                    style: TextStyle(
                      fontFamily: 'SpaceGrotesk',
                      fontWeight: FontWeight.w700,
                      fontSize: iconSize ?? size * 0.28,
                      color: Colors.white.withValues(alpha: 0.9),
                      letterSpacing: -0.5,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Pochette qui « respire » doucement pendant la lecture.
class BreathingCoverArt extends StatefulWidget {
  const BreathingCoverArt({
    super.key,
    required this.track,
    this.size = 280,
    this.radius = 24,
    this.playing = false,
    this.reduceMotion = false,
  });

  final Track? track;
  final double size;
  final double radius;
  final bool playing;
  final bool reduceMotion;

  @override
  State<BreathingCoverArt> createState() => _BreathingCoverArtState();
}

class _BreathingCoverArtState extends State<BreathingCoverArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final Animation<double> _scale = Tween<double>(begin: 1, end: 1.022).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant BreathingCoverArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing || oldWidget.reduceMotion != widget.reduceMotion) {
      _sync();
    }
  }

  void _sync() {
    if (widget.playing && !widget.reduceMotion && !MediaQuery.of(context).disableAnimations) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: CoverArt(
        track: widget.track,
        size: widget.size,
        radius: widget.radius,
        glow: true,
        iconSize: widget.size * 0.34,
      ),
    );
  }
}

class ArtistAvatar extends StatelessWidget {
  const ArtistAvatar({
    super.key,
    required this.artist,
    this.imageAsset,
    this.imagePath,
    this.imageUrl,
    this.size = 26,
    this.border = true,
  });

  final String artist;
  final String? imageAsset;
  final String? imagePath;
  final String? imageUrl;
  final double size;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<AuralisTokens>()!;
    Widget image;
    if (imageAsset != null) {
      image = Image.asset(imageAsset!, fit: BoxFit.cover);
    } else if (imagePath != null && File(imagePath!).existsSync()) {
      image = Image.file(File(imagePath!), fit: BoxFit.cover);
    } else if (imageUrl != null) {
      image = CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => _fallback(tokens, artist),
        errorWidget: (context, url, error) => _fallback(tokens, artist),
      );
    } else {
      image = _fallback(tokens, artist);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: border ? Border.all(color: scheme.outlineVariant) : null,
      ),
      child: ClipOval(child: image),
    );
  }

  Widget _fallback(AuralisTokens tokens, String artist) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [tokens.accent, Color.lerp(tokens.accent, tokens.hiRes, 0.7)!],
        ),
      ),
      child: Center(
        child: Text(
          artist.isEmpty ? '?' : artist.characters.first.toUpperCase(),
          style: TextStyle(
            fontFamily: 'SpaceGrotesk',
            fontWeight: FontWeight.w700,
            fontSize: size * 0.44,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
