import 'package:auralis/data/models/lyrics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SongLyrics.parseLrc', () {
    test('analyse les timestamps et trie les lignes', () {
      final lyrics = SongLyrics.parseLrc('''
[00:10.00]Deuxième ligne
[00:02.50]Première ligne
[00:20.00]Troisième ligne
''');

      expect(lyrics.isSynced, isTrue);
      expect(lyrics.lines, hasLength(3));
      expect(lyrics.lines.first.text, 'Première ligne');
      expect(lyrics.lines.first.time, const Duration(milliseconds: 2500));
      expect(lyrics.lines.last.time, const Duration(seconds: 20));
      expect(lyrics.source, 'Fichier LRC');
    });

    test('gère plusieurs timestamps pour une même ligne', () {
      final lyrics = SongLyrics.parseLrc('''
[00:01.00][00:05.00]Refrain
''');

      expect(lyrics.lines, hasLength(2));
      expect(lyrics.lines[0].time, const Duration(seconds: 1));
      expect(lyrics.lines[1].time, const Duration(seconds: 5));
    });

    test('applique un offset global', () {
      final lyrics = SongLyrics.parseLrc('''
[offset:-500]
[00:02.000]Avec offset
''');

      expect(lyrics.lines.single.time, const Duration(milliseconds: 1500));
    });

    test('conserve les paroles non synchronisées', () {
      final lyrics = SongLyrics.parseLrc('''
Une ligne sans timestamp
Une autre ligne
''');

      expect(lyrics.isSynced, isFalse);
      expect(lyrics.lines, isEmpty);
      expect(lyrics.plain, 'Une ligne sans timestamp\nUne autre ligne');
    });

    test('retourne des paroles vides pour un contenu vide', () {
      final lyrics = SongLyrics.parseLrc('   \n  ');
      expect(lyrics.isEmpty, isTrue);
    });
  });

  test('sérialisation aller-retour', () {
    final lyrics = SongLyrics.parseLrc('[00:03.00]Bonjour\n[00:06.00]Monde');
    final restored = SongLyrics.fromJson(lyrics.toJson());

    expect(restored.lines, hasLength(2));
    expect(restored.lines.first.text, 'Bonjour');
    expect(restored.isSynced, isTrue);
    expect(restored.source, lyrics.source);
  });
}
