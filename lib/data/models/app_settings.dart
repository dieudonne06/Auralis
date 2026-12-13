import 'package:flutter/foundation.dart';

import '../../core/theme/auralis_theme.dart';

/// Styles d'animation des bords de l'écran.
enum EdgeStyle {
  flux('Flux'),
  bars('Barres'),
  particles('Particules'),
  ripples('Ondes');

  const EdgeStyle(this.label);
  final String label;

  static EdgeStyle fromKey(String? key) =>
      EdgeStyle.values.firstWhere((style) => style.name == key, orElse: () => EdgeStyle.flux);
}

/// Styles du visualiseur audio central.
enum VisualizerStyle {
  bars('Spectre'),
  wave('Onde'),
  orbit('Orbite');

  const VisualizerStyle(this.label);
  final String label;

  static VisualizerStyle fromKey(String? key) => VisualizerStyle.values
      .firstWhere((style) => style.name == key, orElse: () => VisualizerStyle.bars);
}

@immutable
class AppSettings {
  const AppSettings({
    this.themeId = AuralisThemeId.cobalt,
    this.darkMode = true,
    this.internetEnabled = true,
    this.autoFetchLyrics = true,
    this.autoFetchArtwork = true,
    this.edgeStyle = EdgeStyle.flux,
    this.visualizerStyle = VisualizerStyle.bars,
    this.reduceMotion = false,
    this.volume = 0.8,
    this.eqEnabled = true,
    this.eqPreset = 'Studio',
    this.eqBands = const [4, 2, 0, 3, 5],
    this.spatialEnabled = true,
    this.playbackSpeed = 1.0,
  });

  final AuralisThemeId themeId;
  final bool darkMode;
  final bool internetEnabled;
  final bool autoFetchLyrics;
  final bool autoFetchArtwork;
  final EdgeStyle edgeStyle;
  final VisualizerStyle visualizerStyle;
  final bool reduceMotion;
  final double volume;
  final bool eqEnabled;
  final String eqPreset;
  final List<double> eqBands;
  final bool spatialEnabled;
  final double playbackSpeed;

  static const List<double> eqFrequencies = [60, 230, 910, 3600, 14000];

  AppSettings copyWith({
    AuralisThemeId? themeId,
    bool? darkMode,
    bool? internetEnabled,
    bool? autoFetchLyrics,
    bool? autoFetchArtwork,
    EdgeStyle? edgeStyle,
    VisualizerStyle? visualizerStyle,
    bool? reduceMotion,
    double? volume,
    bool? eqEnabled,
    String? eqPreset,
    List<double>? eqBands,
    bool? spatialEnabled,
    double? playbackSpeed,
  }) {
    return AppSettings(
      themeId: themeId ?? this.themeId,
      darkMode: darkMode ?? this.darkMode,
      internetEnabled: internetEnabled ?? this.internetEnabled,
      autoFetchLyrics: autoFetchLyrics ?? this.autoFetchLyrics,
      autoFetchArtwork: autoFetchArtwork ?? this.autoFetchArtwork,
      edgeStyle: edgeStyle ?? this.edgeStyle,
      visualizerStyle: visualizerStyle ?? this.visualizerStyle,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      volume: volume ?? this.volume,
      eqEnabled: eqEnabled ?? this.eqEnabled,
      eqPreset: eqPreset ?? this.eqPreset,
      eqBands: eqBands ?? this.eqBands,
      spatialEnabled: spatialEnabled ?? this.spatialEnabled,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeId': themeId.name,
        'darkMode': darkMode,
        'internetEnabled': internetEnabled,
        'autoFetchLyrics': autoFetchLyrics,
        'autoFetchArtwork': autoFetchArtwork,
        'edgeStyle': edgeStyle.name,
        'visualizerStyle': visualizerStyle.name,
        'reduceMotion': reduceMotion,
        'volume': volume,
        'eqEnabled': eqEnabled,
        'eqPreset': eqPreset,
        'eqBands': eqBands,
        'spatialEnabled': spatialEnabled,
        'playbackSpeed': playbackSpeed,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawBands = (json['eqBands'] as List?)?.whereType<num>().map((v) => v.toDouble()).toList();
    return AppSettings(
      themeId: AuralisThemeIdX.fromKey(json['themeId'] as String?),
      darkMode: json['darkMode'] as bool? ?? true,
      internetEnabled: json['internetEnabled'] as bool? ?? true,
      autoFetchLyrics: json['autoFetchLyrics'] as bool? ?? true,
      autoFetchArtwork: json['autoFetchArtwork'] as bool? ?? true,
      edgeStyle: EdgeStyle.fromKey(json['edgeStyle'] as String?),
      visualizerStyle: VisualizerStyle.fromKey(json['visualizerStyle'] as String?),
      reduceMotion: json['reduceMotion'] as bool? ?? false,
      volume: (json['volume'] as num?)?.toDouble().clamp(0, 1) ?? 0.8,
      eqEnabled: json['eqEnabled'] as bool? ?? true,
      eqPreset: json['eqPreset'] as String? ?? 'Studio',
      eqBands: rawBands != null && rawBands.length == 5 ? rawBands : const [4, 2, 0, 3, 5],
      spatialEnabled: json['spatialEnabled'] as bool? ?? true,
      playbackSpeed: (json['playbackSpeed'] as num?)?.toDouble() ?? 1.0,
    );
  }
}
