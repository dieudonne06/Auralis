import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/theme/auralis_theme.dart';
import '../../data/models/app_settings.dart';
import '../../data/repositories/settings_repository.dart';

/// Source de vérité des préférences (thème, réseau, audio, visuels).
class SettingsController extends ChangeNotifier {
  SettingsController({required this.repository, required AppSettings initial})
      : _settings = initial;

  final SettingsRepository repository;
  AppSettings _settings;

  AppSettings get settings => _settings;
  AuralisThemeId get themeId => _settings.themeId;
  bool get darkMode => _settings.darkMode;
  bool get internetEnabled => _settings.internetEnabled;
  bool get autoFetchLyrics => _settings.autoFetchLyrics;
  bool get autoFetchArtwork => _settings.autoFetchArtwork;
  EdgeStyle get edgeStyle => _settings.edgeStyle;
  VisualizerStyle get visualizerStyle => _settings.visualizerStyle;
  bool get reduceMotion => _settings.reduceMotion;
  double get volume => _settings.volume;
  bool get eqEnabled => _settings.eqEnabled;
  String get eqPreset => _settings.eqPreset;
  List<double> get eqBands => _settings.eqBands;
  bool get spatialEnabled => _settings.spatialEnabled;
  double get playbackSpeed => _settings.playbackSpeed;

  static const Map<String, List<double>> eqPresets = {
    'Studio': [4, 2, 0, 3, 5],
    'Basses': [8, 5, 1, 0, 0],
    'Vocal': [-2, -1, 3, 5, 2],
    'Plat': [0, 0, 0, 0, 0],
  };

  void _update(AppSettings next) {
    _settings = next;
    notifyListeners();
    unawaited(repository.save(next));
  }

  void setTheme(AuralisThemeId id) => _update(_settings.copyWith(themeId: id));

  void setDarkMode(bool value) => _update(_settings.copyWith(darkMode: value));

  void toggleDarkMode() => setDarkMode(!_settings.darkMode);

  void setInternetEnabled(bool value) =>
      _update(_settings.copyWith(internetEnabled: value));

  void setAutoFetchLyrics(bool value) =>
      _update(_settings.copyWith(autoFetchLyrics: value));

  void setAutoFetchArtwork(bool value) =>
      _update(_settings.copyWith(autoFetchArtwork: value));

  void setEdgeStyle(EdgeStyle style) => _update(_settings.copyWith(edgeStyle: style));

  void setVisualizerStyle(VisualizerStyle style) =>
      _update(_settings.copyWith(visualizerStyle: style));

  void setReduceMotion(bool value) => _update(_settings.copyWith(reduceMotion: value));

  void setVolume(double value) =>
      _update(_settings.copyWith(volume: value.clamp(0.0, 1.0)));

  void setEqEnabled(bool value) => _update(_settings.copyWith(eqEnabled: value));

  void setSpatialEnabled(bool value) =>
      _update(_settings.copyWith(spatialEnabled: value));

  void setPlaybackSpeed(double value) => _update(
        _settings.copyWith(playbackSpeed: value.clamp(0.25, 3.0)),
      );

  void setEqPreset(String name) {
    final preset = eqPresets[name];
    if (preset == null) return;
    _update(_settings.copyWith(eqPreset: name, eqBands: List<double>.from(preset)));
  }

  void setEqBand(int index, double value) {
    if (index < 0 || index >= _settings.eqBands.length) return;
    final bands = List<double>.from(_settings.eqBands);
    bands[index] = value.clamp(-12.0, 12.0);
    _update(_settings.copyWith(eqBands: bands, eqPreset: 'Personnalisé'));
  }

  void resetEqualizer() => setEqPreset('Studio');
}
