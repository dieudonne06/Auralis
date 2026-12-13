import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/app_settings.dart';

class AudioVisualizer extends StatefulWidget {
  const AudioVisualizer({
    super.key,
    required this.playing,
    this.style = VisualizerStyle.bars,
    required this.accent,
    required this.secondary,
    this.height = 52,
    this.bars = 36,
    this.reduceMotion = false,
  });

  final bool playing;
  final VisualizerStyle style;
  final Color accent;
  final Color secondary;
  final double height;
  final int bars;
  final bool reduceMotion;

  @override
  State<AudioVisualizer> createState() => _AudioVisualizerState();
}

class _AudioVisualizerState extends State<AudioVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant AudioVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing ||
        oldWidget.reduceMotion != widget.reduceMotion ||
        oldWidget.style != widget.style) {
      _sync();
    }
  }

  void _sync() {
    final canAnimate = !widget.reduceMotion && !MediaQuery.of(context).disableAnimations;
    if (widget.playing && canAnimate) {
      _controller.repeat();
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
    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _VisualizerPainter(
                phase: _controller.value,
                playing: widget.playing,
                style: widget.style,
                accent: widget.accent,
                secondary: widget.secondary,
                bars: widget.bars,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VisualizerPainter extends CustomPainter {
  _VisualizerPainter({
    required this.phase,
    required this.playing,
    required this.style,
    required this.accent,
    required this.secondary,
    required this.bars,
  });

  final double phase;
  final bool playing;
  final VisualizerStyle style;
  final Color accent;
  final Color secondary;
  final int bars;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    switch (style) {
      case VisualizerStyle.bars:
        _paintBars(canvas, size);
      case VisualizerStyle.wave:
        _paintWave(canvas, size);
      case VisualizerStyle.orbit:
        _paintOrbit(canvas, size);
    }
  }

  double _energy(int index) {
    if (!playing) {
      return 0.10 + 0.035 * math.sin(index * 0.9).abs();
    }
    final t = phase * math.pi * 2;
    final seed = (math.sin(index * 12.9898) * 43758.5453).abs() % 1;
    final slow = 0.5 + 0.5 * math.sin(t * 1.6 + index * 0.55);
    final fast = 0.5 + 0.5 * math.sin(t * 3.1 + seed * 6.28 + index * 0.2);
    return (0.16 + slow * 0.55 * fast + 0.12 * seed).clamp(0.0, 1.0);
  }

  void _paintBars(Canvas canvas, Size size) {
    final gap = size.width * 0.008;
    final barWidth = math.max(2.0, (size.width - gap * (bars - 1)) / bars);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [accent, secondary],
      ).createShader(Offset.zero & size);
    for (var i = 0; i < bars; i++) {
      final energy = _energy(i);
      final height = math.max(3.0, size.height * energy);
      final left = i * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, (size.height - height) / 2, barWidth, height),
        Radius.circular(barWidth / 2),
      );
      paint.color = Color.lerp(accent, secondary, i / bars)!.withValues(
        alpha: playing ? 0.92 : 0.4,
      );
      canvas.drawRRect(rect, paint);
    }
  }

  void _paintWave(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    for (var layer = 0; layer < 2; layer++) {
      final path = Path();
      final amplitude = size.height * (layer == 0 ? 0.32 : 0.2) * (playing ? 1 : 0.4);
      for (var x = 0.0; x <= size.width; x += 2) {
        final nx = x / size.width;
        final wave = math.sin(nx * math.pi * 6 + phase * math.pi * 2 + layer) * 0.6 +
            math.sin(nx * math.pi * 13 - phase * math.pi * 4) * 0.4;
        final y = centerY + wave * amplitude;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = layer == 0 ? 2 : 1
        ..color = (layer == 0 ? accent : secondary).withValues(
          alpha: playing ? (layer == 0 ? 0.95 : 0.5) : 0.35,
        )
        ..maskFilter = layer == 0 ? const MaskFilter.blur(BlurStyle.normal, 0.6) : null;
      canvas.drawPath(path, paint);
    }
  }

  void _paintOrbit(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final base = math.min(size.width, size.height) * 0.22;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (var ring = 0; ring < 3; ring++) {
      final radius = base + ring * size.height * 0.12 + math.sin(phase * math.pi * 2 + ring) * 4;
      final rect = Rect.fromCircle(center: center, radius: radius * (playing ? 1.05 : 0.8));
      paint.color = Color.lerp(accent, secondary, ring / 3)!.withValues(
        alpha: playing ? 0.6 - ring * 0.12 : 0.24,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: rect.width * (2.2 + ring * 0.5),
          height: rect.height * 2,
        ),
        paint,
      );
    }

    for (var i = 0; i < 7; i++) {
      final angle = phase * math.pi * 2 + i * (math.pi * 2 / 7);
      final radius = base * (1.7 + 0.08 * math.sin(phase * math.pi * 2 + i));
      final dot = Offset(
        center.dx + math.cos(angle) * radius * 1.9,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawCircle(
        dot,
        playing ? 2.4 : 1.6,
        Paint()..color = (i.isEven ? accent : secondary).withValues(alpha: playing ? 0.9 : 0.4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VisualizerPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.playing != playing ||
      oldDelegate.style != style ||
      oldDelegate.accent != accent;
}

/// Animation lumineuse sur le pourtour de la fenêtre.
class EdgeRhythmOverlay extends StatefulWidget {
  const EdgeRhythmOverlay({
    super.key,
    required this.playing,
    required this.style,
    required this.accent,
    required this.secondary,
    this.reduceMotion = false,
  });

  final bool playing;
  final EdgeStyle style;
  final Color accent;
  final Color secondary;
  final bool reduceMotion;

  @override
  State<EdgeRhythmOverlay> createState() => _EdgeRhythmOverlayState();
}

class _EdgeRhythmOverlayState extends State<EdgeRhythmOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant EdgeRhythmOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing || oldWidget.reduceMotion != widget.reduceMotion) {
      _sync();
    }
  }

  void _sync() {
    final canAnimate = !widget.reduceMotion && !MediaQuery.of(context).disableAnimations;
    if (widget.playing && canAnimate) {
      _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 500),
        opacity: widget.playing ? 0.85 : 0.12,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _EdgePainter(
                phase: _controller.value,
                style: widget.style,
                accent: widget.accent,
                secondary: widget.secondary,
              ),
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }
}

class _EdgePainter extends CustomPainter {
  _EdgePainter({
    required this.phase,
    required this.style,
    required this.accent,
    required this.secondary,
  });

  final double phase;
  final EdgeStyle style;
  final Color accent;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case EdgeStyle.flux:
        _paintFlux(canvas, size);
      case EdgeStyle.bars:
        _paintEdgeBars(canvas, size);
      case EdgeStyle.particles:
        _paintParticles(canvas, size);
      case EdgeStyle.ripples:
        _paintRipples(canvas, size);
    }
  }

  void _paintFlux(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final segments = [
      (Alignment.topCenter, size.width, false),
      (Alignment.bottomCenter, size.width, false),
      (Alignment.centerLeft, size.height, true),
      (Alignment.centerRight, size.height, true),
    ];
    for (var i = 0; i < segments.length; i++) {
      final (alignment, length, vertical) = segments[i];
      final shift = (phase + i * 0.25) % 1;
      final position = shift * length;
      final from = math.max(0.0, position - length * 0.28);
      final to = math.min(length, position + length * 0.18);
      final isHorizontal = !vertical;
      final rect = isHorizontal
          ? Rect.fromLTWH(from, alignment.y < 0 ? 0 : size.height - 2, to - from, 2)
          : Rect.fromLTWH(alignment.x < 0 ? 0 : size.width - 2, from, 2, to - from);
      paint.shader = LinearGradient(
        begin: isHorizontal ? Alignment.centerLeft : Alignment.topCenter,
        end: isHorizontal ? Alignment.centerRight : Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          accent.withValues(alpha: 0.95),
          secondary.withValues(alpha: 0.8),
          Colors.transparent,
        ],
        stops: const [0, 0.35, 0.6, 1],
      ).createShader(rect);
      canvas.drawRect(rect, paint);
    }
  }

  void _paintEdgeBars(Canvas canvas, Size size) {
    const count = 46;
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final t = i / count;
      final wave = 0.5 + 0.5 * math.sin(phase * math.pi * 2 + i * 0.6);
      final height = 3 + wave * 22;
      final x = t * size.width;
      paint.color = Color.lerp(accent, secondary, t)!.withValues(alpha: 0.35 + wave * 0.45);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - height, 2.5, height),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 0, 2.5, height * 0.8),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  void _paintParticles(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < 38; i++) {
      final seedX = (math.sin(i * 12.9898) * 43758.5453).abs() % 1;
      final seedY = (math.sin(i * 78.233) * 12345.6789).abs() % 1;
      final speed = 0.3 + (math.sin(i * 3.7).abs() * 0.7);
      final y = (seedY - phase * speed) % 1;
      final x = (seedX + math.sin(phase * math.pi * 2 + i) * 0.015) % 1;
      final edge = math.min(math.min(x, 1 - x), math.min(y, 1 - y));
      final alpha = (1 - (edge * 14).clamp(0.0, 1.0)) * 0.9;
      if (alpha <= 0.02) continue;
      paint.color = Color.lerp(accent, secondary, seedX)!.withValues(alpha: alpha * 0.75);
      canvas.drawCircle(Offset(x * size.width, y * size.height), 1.4 + seedX * 1.8, paint);
    }
  }

  void _paintRipples(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.sqrt(math.pow(size.width / 2, 2) + math.pow(size.height / 2, 2));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final progress = ((phase + i * 0.25) % 1);
      final radius = maxRadius * progress;
      final alpha = (1 - progress) * 0.3;
      paint.color = Color.lerp(accent, secondary, i / 4)!.withValues(alpha: alpha);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EdgePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.style != style ||
      oldDelegate.accent != accent;
}
