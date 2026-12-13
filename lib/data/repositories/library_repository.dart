import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/lyrics.dart';
import '../models/track.dart';

/// Catalogue de démonstration livré avec l'application.
/// Les morceaux sont générés pour Auralis (pistes audio libres de droits).
class DemoCatalog {
  const DemoCatalog._();

  static const _nuitLrc = '''[00:00.00]Auralis · Démo Hi-Res
[00:04.00]Les néons s'allument sur le bitume froid,
[00:09.50]Le synthé respire au creux de nos voix.
[00:15.00]Sous l'onde électrique, le temps s'arrête ici,
[00:20.50]Chaque battement trace un horizon infini.
[00:26.00]Laisse la basse guider nos pas dans la nuit,
[00:31.50]Jusqu'au premier éclat du matin qui luit.
[00:37.00]Nuit électrique, garde-nous éveillés,
[00:42.00]Dans le cobalt du ciel, nos rêves alignés.''';

  static const _horizonsLrc = '''[00:00.00]Horizons Solaires
[00:05.00]Le jour se lève sur les toits de verre,
[00:11.00]On court après la lumière, on espère.
[00:17.00]Chaque ombre devient un chemin doré,
[00:23.00]Nos pas résonnent sur le monde éveillé.
[00:29.00]Horizons solaires, emporte-nous plus loin,
[00:35.00]Là où la chaleur efface les matins.
[00:41.00]On garde en nous cette flamme légère,
[00:46.00]Comme un refrain gravé dans la poussière.''';

  static final List<Track> tracks = [
    Track(
      id: 'demo-nuit-electrique',
      title: 'Nuit Électrique',
      artist: 'Klara Vance',
      album: 'Nocturnes Synthétiques',
      duration: const Duration(seconds: 46),
      uri: 'asset:///assets/audio/nuit_electrique.mp3',
      source: TrackSource.demo,
      format: 'MP3',
      quality: 'MP3 320 · Démo',
      artworkAsset: 'assets/images/cover_nuit_electrique.jpg',
      artistImageAsset: 'assets/images/artist_nuit_electrique.jpg',
      clipImageUrl: null,
      lyrics: SongLyrics.parseLrc(_nuitLrc, source: 'Démo · LRC'),
      favorite: true,
      addedAt: DateTime(2026, 1, 12),
    ),
    Track(
      id: 'demo-horizons-solaires',
      title: 'Horizons Solaires',
      artist: 'Léo Moreau',
      album: 'Lumière Diffuse',
      duration: const Duration(seconds: 48),
      uri: 'asset:///assets/audio/horizons_solaires.mp3',
      source: TrackSource.demo,
      format: 'MP3',
      quality: 'MP3 320 · Démo',
      artworkAsset: 'assets/images/cover_horizons_solaires.jpg',
      artistImageAsset: 'assets/images/artist_horizons_solaires.jpg',
      lyrics: SongLyrics.parseLrc(_horizonsLrc, source: 'Démo · LRC'),
      addedAt: DateTime(2026, 1, 13),
    ),
    Track(
      id: 'demo-onde-boreale',
      title: 'Onde Boréale',
      artist: 'Solène',
      album: 'Aurores',
      duration: const Duration(seconds: 44),
      uri: 'asset:///assets/audio/onde_boreale.mp3',
      source: TrackSource.demo,
      format: 'MP3',
      quality: 'MP3 320 · Démo',
      artworkAsset: 'assets/images/cover_onde_boreale.jpg',
      artistImageAsset: 'assets/images/artist_onde_boreale.jpg',
      favorite: true,
      addedAt: DateTime(2026, 1, 14),
    ),
    Track(
      id: 'demo-echo-cobalt',
      title: 'Écho Cobalt',
      artist: 'Yanis K.',
      album: 'Réverbérations',
      duration: const Duration(seconds: 50),
      uri: 'asset:///assets/audio/echo_cobalt.mp3',
      source: TrackSource.demo,
      format: 'MP3',
      quality: 'MP3 320 · Démo',
      artworkAsset: 'assets/images/cover_echo_cobalt.jpg',
      artistImageAsset: 'assets/images/artist_echo_cobalt.jpg',
      addedAt: DateTime(2026, 1, 15),
    ),
  ];
}

class LibraryRepository {
  static const _key = 'auralis.library.v1';
  static const _seededKey = 'auralis.library.seeded.v1';

  Future<List<Track>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final seeded = prefs.getBool(_seededKey) ?? false;
    final raw = prefs.getString(_key);

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((item) => Track.fromJson(Map<String, dynamic>.from(item)))
              .toList();
        }
      } catch (_) {
        // Bibliothèque corrompue : on retombe sur le catalogue de démonstration.
      }
    }

    if (!seeded) {
      final demos = List<Track>.from(DemoCatalog.tracks);
      await save(demos);
      await prefs.setBool(_seededKey, true);
      return demos;
    }
    return [];
  }

  Future<void> save(List<Track> tracks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(tracks.map((track) => track.toJson()).toList()));
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.setBool(_seededKey, true);
  }
}
