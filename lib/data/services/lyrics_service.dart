import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/lyrics.dart';

/// Récupération de paroles synchronisées via l'API publique LRCLIB.
class LyricsService {
  LyricsService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _headers = {
    'User-Agent': 'Auralis/0.1 (lecteur de musique Flutter)',
    'Accept': 'application/json',
  };

  /// Recherche les paroles d'un morceau. Retourne `null` si introuvable.
  Future<SongLyrics?> fetch(String title, String artist, {Duration? duration}) async {
    final exact = await _exactLookup(title, artist, duration);
    if (exact != null) return exact;
    return _searchLookup(title, artist);
  }

  Future<SongLyrics?> _exactLookup(String title, String artist, Duration? duration) async {
    try {
      final query = <String, String>{
        'track_name': title,
        'artist_name': artist,
      };
      if (duration != null && duration.inSeconds > 0) {
        query['duration'] = duration.inSeconds.toString();
      }
      final uri = Uri.https('lrclib.net', '/api/get', query);
      final response =
          await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map) return null;
      return _fromRecord(Map<String, dynamic>.from(body));
    } catch (error) {
      debugPrint('Recherche LRCLIB exacte échouée: $error');
      return null;
    }
  }

  Future<SongLyrics?> _searchLookup(String title, String artist) async {
    try {
      final uri = Uri.https('lrclib.net', '/api/search', {
        'q': '$artist $title',
      });
      final response =
          await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! List || body.isEmpty) return null;

      Map<String, dynamic>? best;
      var bestScore = -1;
      for (final raw in body.whereType<Map>()) {
        final record = Map<String, dynamic>.from(raw);
        final candidateTitle = (record['trackName'] as String? ?? '').toLowerCase();
        final candidateArtist = (record['artistName'] as String? ?? '').toLowerCase();
        var score = 0;
        if (candidateTitle == title.toLowerCase()) score += 4;
        if (candidateTitle.contains(title.toLowerCase())) score += 2;
        if (candidateArtist == artist.toLowerCase()) score += 4;
        if (candidateArtist.contains(artist.toLowerCase())) score += 2;
        if ((record['syncedLyrics'] as String?)?.trim().isNotEmpty ?? false) score += 3;
        if (score > bestScore) {
          bestScore = score;
          best = record;
        }
      }
      if (best == null) return null;
      return _fromRecord(best);
    } catch (error) {
      debugPrint('Recherche LRCLIB échouée: $error');
      return null;
    }
  }

  SongLyrics? _fromRecord(Map<String, dynamic> record) {
    final synced = record['syncedLyrics'] as String?;
    final plain = record['plainLyrics'] as String?;
    final instrumental = record['instrumental'] as bool? ?? false;

    if (synced != null && synced.trim().isNotEmpty) {
      final parsed = SongLyrics.parseLrc(synced, source: 'LRCLIB');
      if (!parsed.isEmpty) return parsed;
    }
    if (plain != null && plain.trim().isNotEmpty) {
      return SongLyrics(plain: plain.trim(), source: 'LRCLIB');
    }
    if (instrumental) {
      return const SongLyrics(plain: 'Morceau instrumental', source: 'LRCLIB');
    }
    return null;
  }

  void dispose() => _client.close();
}
