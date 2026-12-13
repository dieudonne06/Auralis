import 'package:auralis/core/theme/auralis_theme.dart';
import 'package:auralis/data/models/app_settings.dart';
import 'package:auralis/data/models/lyrics.dart';
import 'package:auralis/data/models/track.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppSettings', () {
    test('utilise des valeurs par défaut cohérentes', () {
      const settings = AppSettings();
      expect(settings.themeId, AuralisThemeId.cobalt);
      expect(settings.darkMode, isTrue);
      expect(settings.internetEnabled, isTrue);
      expect(settings.eqBands, hasLength(5));
      expect(AppSettings.eqFrequencies.length, settings.eqBands.length);
    });

    test('sérialisation aller-retour', () {
      const settings = AppSettings(
        themeId: AuralisThemeId.aurora,
        darkMode: false,
        internetEnabled: false,
        visualizerStyle: VisualizerStyle.wave,
        edgeStyle: EdgeStyle.particles,
        eqBands: [-2, 0, 3, 1, 4],
        playbackSpeed: 1.25,
      );

      final restored = AppSettings.fromJson(settings.toJson());

      expect(restored.themeId, AuralisThemeId.aurora);
      expect(restored.darkMode, isFalse);
      expect(restored.internetEnabled, isFalse);
      expect(restored.visualizerStyle, VisualizerStyle.wave);
      expect(restored.edgeStyle, EdgeStyle.particles);
      expect(restored.eqBands, [-2, 0, 3, 1, 4]);
      expect(restored.playbackSpeed, 1.25);
    });

    test('tolère des bandes d’égaliseur invalides', () {
      final restored = AppSettings.fromJson({'eqBands': [1, 2]});
      expect(restored.eqBands, hasLength(5));
    });
  });

  group('Track', () {
    test('sérialisation aller-retour', () {
      final track = Track(
        id: 'demo-1',
        title: 'Nuit Électrique',
        artist: 'Klara Vance',
        album: 'Nocturnes',
        duration: const Duration(seconds: 46),
        uri: 'asset:///assets/audio/nuit_electrique.mp3',
        source: TrackSource.demo,
        quality: 'MP3 320 · Démo',
        artworkAsset: 'assets/images/cover_nuit_electrique.jpg',
        favorite: true,
        addedAt: DateTime(2026, 1, 12),
        lyrics: const SongLyrics(plain: 'Paroles', source: 'Test'),
      );

      final restored = Track.fromJson(track.toJson());

      expect(restored.id, track.id);
      expect(restored.title, track.title);
      expect(restored.duration, track.duration);
      expect(restored.source, TrackSource.demo);
      expect(restored.favorite, isTrue);
      expect(restored.addedAt, track.addedAt);
      expect(restored.lyrics?.plain, 'Paroles');
    });

    test('détecte une source jouable', () {
      const playable = Track(id: 'a', title: 'A', artist: 'B', uri: 'file:///a.mp3');
      const silent = Track(id: 'b', title: 'B', artist: 'C');
      expect(playable.isPlayable, isTrue);
      expect(silent.isPlayable, isFalse);
    });
  });

  test('les quatre ambiances proposent des accents distincts', () {
    final accents = AuralisThemeId.values.map(AuralisTheme.accentOf).toSet();
    expect(accents, hasLength(AuralisThemeId.values.length));
  });
}
