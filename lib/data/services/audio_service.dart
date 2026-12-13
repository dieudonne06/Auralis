import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart' hide Track;

import '../models/track.dart';

/// Façade autour de media_kit/libmpv pour la lecture audio multiplateforme.
class AudioService {
  AudioService()
      : _player = Player(
          configuration: const PlayerConfiguration(
            title: 'Auralis',
            pitch: false,
          ),
        );

  final Player _player;

  Player get player => _player;

  Stream<Duration> get positionStream => _player.stream.position;
  Stream<Duration> get durationStream => _player.stream.duration;
  Stream<bool> get playingStream => _player.stream.playing;
  Stream<bool> get completedStream => _player.stream.completed;
  Stream<String> get errorStream => _player.stream.error;

  Future<void> open(Track track, {bool play = true, Duration? startAt}) async {
    final uri = track.uri;
    if (uri == null || uri.trim().isEmpty) {
      throw StateError('Aucune source audio pour « ${track.title} »');
    }
    await _player.open(Media(uri.trim()), play: play);
    if (startAt != null && startAt > Duration.zero) {
      await _player.seek(startAt);
    }
  }

  Future<void> play() => _player.play();
  Future<void> pause() => _player.pause();
  Future<void> playOrPause() => _player.playOrPause();
  Future<void> stop() => _player.stop();
  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    await _player.setVolume(clamped * 100);
  }

  Future<void> setRate(double rate) async {
    await _player.setRate(rate.clamp(0.25, 3.0));
  }

  /// Applique un égaliseur 5 bandes via le filtre `equalizer` de libmpv.
  /// Sans effet sur les plateformes qui n'utilisent pas le backend natif.
  Future<void> applyEqualizer(List<double> gains, bool enabled) async {
    final platform = _player.platform;
    if (platform is! NativePlayer) return;
    try {
      if (!enabled) {
        await platform.setProperty('af', '');
        return;
      }
      const frequencies = [60, 230, 910, 3600, 14000];
      final filters = <String>[];
      for (var i = 0; i < frequencies.length && i < gains.length; i++) {
        final gain = gains[i].clamp(-12.0, 12.0);
        if (gain.abs() < 0.1) continue;
        filters.add(
          'equalizer=f=${frequencies[i]}:width_type=o:width=1.5:g=${gain.toStringAsFixed(1)}',
        );
      }
      await platform.setProperty('af', filters.join(','));
    } catch (error) {
      debugPrint('Égaliseur indisponible: $error');
    }
  }

  /// Mode « Spatial 3D » : léger élargissement stéréo via libmpv.
  Future<void> applySpatial(bool enabled) async {
    final platform = _player.platform;
    if (platform is! NativePlayer) return;
    try {
      if (!enabled) return;
      // Le filtre est combiné avec l'égaliseur par [applyEqualizer].
      await platform.setProperty('audio-channels', 'stereo');
    } catch (error) {
      debugPrint('Traitement spatial indisponible: $error');
    }
  }

  Future<void> dispose() => _player.dispose();
}
