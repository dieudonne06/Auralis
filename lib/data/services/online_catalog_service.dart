import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/track.dart';

/// Résultat de recherche en ligne (extrait audio de 30 s + visuel).
@immutable
class OnlineTrack {
  const OnlineTrack({
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.previewUrl,
    required this.artworkUrl,
    required this.artistImageUrl,
    required this.provider,
  });

  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final String? previewUrl;
  final String? artworkUrl;
  final String? artistImageUrl;
  final String provider;

  Track toTrack() => Track(
        id: 'online:${provider.toLowerCase()}:${artist}_$title'.replaceAll(RegExp(r'\s+'), '_'),
        title: title,
        artist: artist,
        album: album,
        duration: duration,
        uri: previewUrl,
        source: TrackSource.stream,
        format: 'MP3',
        quality: previewUrl == null ? 'Extrait indisponible' : 'Extrait 30 s · $provider',
        artworkUrl: artworkUrl,
        artistImageUrl: artistImageUrl,
        addedAt: DateTime.now(),
      );
}

@immutable
class OnlineArtist {
  const OnlineArtist({
    required this.name,
    required this.imageUrl,
    required this.fans,
    required this.provider,
  });

  final String name;
  final String? imageUrl;
  final int? fans;
  final String provider;
}

/// Recherche de morceaux et d'artistes via Deezer, avec repli sur iTunes.
class OnlineCatalogService {
  OnlineCatalogService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _headers = {
    'User-Agent': 'Auralis/0.1 (lecteur de musique Flutter)',
    'Accept': 'application/json',
  };

  Future<List<OnlineTrack>> searchTracks(String query, {int limit = 24}) async {
    if (query.trim().isEmpty) return [];
    try {
      final results = await _deezerTracks(query, limit);
      if (results.isNotEmpty) return results;
    } catch (error) {
      debugPrint('Recherche Deezer indisponible: $error');
    }
    try {
      return await _itunesTracks(query, limit);
    } catch (error) {
      debugPrint('Recherche iTunes indisponible: $error');
      return [];
    }
  }

  Future<List<OnlineTrack>> _deezerTracks(String query, int limit) async {
    final uri = Uri.https('api.deezer.com', '/search', {
      'q': query,
      'limit': limit.toString(),
    });
    final response = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return [];
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final data = body is Map ? body['data'] : null;
    if (data is! List) return [];
    return data.whereType<Map>().map((item) {
      final artist = item['artist'] as Map?;
      final album = item['album'] as Map?;
      return OnlineTrack(
        title: item['title'] as String? ?? 'Sans titre',
        artist: artist?['name'] as String? ?? 'Artiste inconnu',
        album: album?['title'] as String? ?? '',
        duration: Duration(seconds: (item['duration'] as num?)?.toInt() ?? 0),
        previewUrl: item['preview'] as String?,
        artworkUrl: album?['cover_xl'] as String? ?? album?['cover_big'] as String?,
        artistImageUrl: artist?['picture_xl'] as String? ?? artist?['picture_big'] as String?,
        provider: 'Deezer',
      );
    }).toList();
  }

  Future<List<OnlineTrack>> _itunesTracks(String query, int limit) async {
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': query,
      'entity': 'song',
      'limit': limit.toString(),
      'media': 'music',
    });
    final response = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return [];
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final data = body is Map ? body['results'] : null;
    if (data is! List) return [];
    return data.whereType<Map>().map((item) {
      var artwork = item['artworkUrl100'] as String?;
      if (artwork != null) {
        artwork = artwork
            .replaceAll('100x100bb', '1200x1200bb')
            .replaceAll('100x100', '1200x1200');
      }
      return OnlineTrack(
        title: item['trackName'] as String? ?? 'Sans titre',
        artist: item['artistName'] as String? ?? 'Artiste inconnu',
        album: item['collectionName'] as String? ?? '',
        duration: Duration(milliseconds: (item['trackTimeMillis'] as num?)?.toInt() ?? 0),
        previewUrl: item['previewUrl'] as String?,
        artworkUrl: artwork,
        artistImageUrl: null,
        provider: 'iTunes',
      );
    }).toList();
  }

  Future<List<OnlineArtist>> searchArtists(String query, {int limit = 12}) async {
    if (query.trim().isEmpty) return [];
    try {
      final uri = Uri.https('api.deezer.com', '/search/artist', {
        'q': query,
        'limit': limit.toString(),
      });
      final response =
          await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        final data = body is Map ? body['data'] : null;
        if (data is List) {
          return data.whereType<Map>().map((item) {
            return OnlineArtist(
              name: item['name'] as String? ?? 'Artiste inconnu',
              imageUrl: item['picture_xl'] as String? ?? item['picture_big'] as String?,
              fans: (item['nb_fan'] as num?)?.toInt(),
              provider: 'Deezer',
            );
          }).toList();
        }
      }
    } catch (error) {
      debugPrint('Recherche artistes indisponible: $error');
    }
    return [];
  }

  Future<List<OnlineTrack>> tracksByArtist(String artist, {int limit = 20}) async {
    try {
      final uri = Uri.https('api.deezer.com', '/search', {
        'q': 'artist:"$artist"',
        'limit': limit.toString(),
      });
      final response =
          await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return [];
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final data = body is Map ? body['data'] : null;
      if (data is! List) return [];
      return data.whereType<Map>().map((item) {
        final itemArtist = item['artist'] as Map?;
        final album = item['album'] as Map?;
        return OnlineTrack(
          title: item['title'] as String? ?? 'Sans titre',
          artist: itemArtist?['name'] as String? ?? artist,
          album: album?['title'] as String? ?? '',
          duration: Duration(seconds: (item['duration'] as num?)?.toInt() ?? 0),
          previewUrl: item['preview'] as String?,
          artworkUrl: album?['cover_xl'] as String?,
          artistImageUrl: itemArtist?['picture_xl'] as String?,
          provider: 'Deezer',
        );
      }).toList();
    } catch (error) {
      debugPrint('Recherche du catalogue artiste échouée: $error');
      return [];
    }
  }

  void dispose() => _client.close();
}
