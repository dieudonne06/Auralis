import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Visuels récupérés sur internet pour un morceau.
@immutable
class ArtworkBundle {
  const ArtworkBundle({
    this.trackArtworkUrl,
    this.artistImageUrl,
    this.clipImageUrl,
    this.provider,
  });

  final String? trackArtworkUrl;
  final String? artistImageUrl;
  final String? clipImageUrl;
  final String? provider;

  bool get isEmpty =>
      trackArtworkUrl == null && artistImageUrl == null && clipImageUrl == null;
}

/// Récupère pochettes, portraits d'artistes et vignettes de clips.
///
/// Sources publiques sans clé d'API : Deezer puis iTunes Search.
class ArtworkService {
  ArtworkService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _headers = {
    'User-Agent': 'Auralis/0.1 (lecteur de musique Flutter)',
    'Accept': 'application/json',
  };

  Future<ArtworkBundle?> findArtwork(String title, String artist) async {
    ArtworkBundle? bundle;
    try {
      bundle = await _deezerArtwork(title, artist);
    } catch (error) {
      debugPrint('Deezer artwork indisponible: $error');
    }

    if (bundle == null || bundle.isEmpty) {
      try {
        bundle = await _itunesArtwork(title, artist);
      } catch (error) {
        debugPrint('iTunes artwork indisponible: $error');
      }
    }

    // La vignette de clip complète le portrait d'artiste si nécessaire.
    if (bundle != null && bundle.clipImageUrl == null) {
      try {
        final clip = await _itunesClipArtwork(title, artist);
        if (clip != null) {
          bundle = ArtworkBundle(
            trackArtworkUrl: bundle.trackArtworkUrl,
            artistImageUrl: bundle.artistImageUrl,
            clipImageUrl: clip,
            provider: bundle.provider,
          );
        }
      } catch (error) {
        debugPrint('iTunes clip indisponible: $error');
      }
    }
    return bundle;
  }

  Future<ArtworkBundle?> _deezerArtwork(String title, String artist) async {
    final uri = Uri.https('api.deezer.com', '/search', {
      'q': '$artist $title',
      'limit': '8',
    });
    final response = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) return null;
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final data = (body is Map ? body['data'] : null);
    if (data is! List || data.isEmpty) return null;

    Map? best;
    var bestScore = -1;
    for (final item in data.whereType<Map>()) {
      final itemTitle = (item['title'] as String? ?? '').toLowerCase();
      final itemArtist = ((item['artist'] as Map?)?['name'] as String? ?? '').toLowerCase();
      var score = 0;
      if (itemTitle.contains(title.toLowerCase())) score += 2;
      if (title.toLowerCase().contains(itemTitle) && itemTitle.isNotEmpty) score += 1;
      if (itemArtist.contains(artist.toLowerCase())) score += 3;
      if (score > bestScore) {
        bestScore = score;
        best = item;
      }
    }
    final item = best ?? data.first as Map;

    String? trackArtwork;
    String? artistImage;
    final album = item['album'];
    if (album is Map) trackArtwork = album['cover_xl'] as String? ?? album['cover_big'] as String?;
    final itemArtist = item['artist'];
    if (itemArtist is Map) {
      artistImage = itemArtist['picture_xl'] as String? ?? itemArtist['picture_big'] as String?;
    }

    artistImage ??= await _deezerArtistImage(artist);


    return ArtworkBundle(
      trackArtworkUrl: trackArtwork,
      artistImageUrl: artistImage,
      provider: 'Deezer',
    );
  }

  Future<String?> _deezerArtistImage(String artist) async {
    final uri = Uri.https('api.deezer.com', '/search/artist', {
      'q': artist,
      'limit': '1',
    });
    final response = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) return null;
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final data = (body is Map ? body['data'] : null);
    if (data is! List || data.isEmpty) return null;
    final item = data.first as Map;
    return item['picture_xl'] as String? ?? item['picture_big'] as String?;
  }

  Future<ArtworkBundle?> _itunesArtwork(String title, String artist) async {
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': '$artist $title',
      'entity': 'song',
      'limit': '8',
      'media': 'music',
    });
    final response = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) return null;
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final results = (body is Map ? body['results'] : null);
    if (results is! List || results.isEmpty) return null;

    Map? best;
    var bestScore = -1;
    for (final item in results.whereType<Map>()) {
      final itemTitle = (item['trackName'] as String? ?? '').toLowerCase();
      final itemArtist = (item['artistName'] as String? ?? '').toLowerCase();
      var score = 0;
      if (itemTitle.contains(title.toLowerCase())) score += 2;
      if (itemArtist.contains(artist.toLowerCase())) score += 3;
      if (score > bestScore) {
        bestScore = score;
        best = item;
      }
    }
    final item = best ?? results.first as Map;
    var artwork = item['artworkUrl100'] as String?;
    if (artwork != null) {
      artwork = artwork
          .replaceAll('100x100bb', '1200x1200bb')
          .replaceAll('100x100', '1200x1200');
    }
    return ArtworkBundle(
      trackArtworkUrl: artwork,
      provider: 'iTunes',
    );
  }

  Future<String?> _itunesClipArtwork(String title, String artist) async {
    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': '$artist $title',
      'entity': 'musicVideo',
      'limit': '3',
      'media': 'music',
    });
    final response = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) return null;
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final results = (body is Map ? body['results'] : null);
    if (results is! List || results.isEmpty) return null;
    final item = results.first as Map;
    var artwork = item['artworkUrl100'] as String?;
    if (artwork != null) {
      artwork = artwork
          .replaceAll('100x100bb', '1200x1200bb')
          .replaceAll('100x100', '1200x1200');
    }
    return artwork;
  }

  /// Télécharge une image dans le dossier de support de l'application.
  Future<String?> download(String url, String id, {String folder = 'artwork'}) async {
    try {
      final dir = await _cacheDirectory(folder);
      final safeId = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final extension = _extensionFor(url);
      final file = File('${dir.path}/$safeId$extension');
      if (await file.exists() && await file.length() > 1024) return file.path;

      final response = await _client
          .get(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200 || response.bodyBytes.length < 512) return null;
      await file.writeAsBytes(response.bodyBytes, flush: true);
      return file.path;
    } catch (error) {
      debugPrint('Téléchargement visuel impossible: $error');
      return null;
    }
  }

  Future<String?> saveBytes(List<int> bytes, String id, {String extension = '.jpg'}) async {
    try {
      final dir = await _cacheDirectory('artwork');
      final safeId = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${dir.path}/$safeId$extension');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (error) {
      debugPrint('Écriture visuel impossible: $error');
      return null;
    }
  }

  Future<Directory> _cacheDirectory(String folder) async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/auralis/$folder');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  String _extensionFor(String url) {
    final path = Uri.tryParse(url)?.path ?? '';
    final dot = path.lastIndexOf('.');
    if (dot != -1 && dot > path.lastIndexOf('/')) {
      final ext = path.substring(dot).toLowerCase();
      if (const ['.jpg', '.jpeg', '.png', '.webp'].contains(ext)) return ext;
    }
    return '.jpg';
  }

  Future<void> clearCache() async {
    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory('${support.path}/auralis');
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (error) {
      debugPrint('Nettoyage du cache impossible: $error');
    }
  }

  void dispose() => _client.close();
}
