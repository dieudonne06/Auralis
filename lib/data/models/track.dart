import 'package:flutter/foundation.dart';

import 'lyrics.dart';

enum TrackSource { demo, local, stream }

extension TrackSourceX on TrackSource {
  String get label => switch (this) {
        TrackSource.demo => 'Démo',
        TrackSource.local => 'Local',
        TrackSource.stream => 'En ligne',
      };
}

/// Modèle central d'un morceau, qu'il soit local, de démonstration ou distant.
@immutable
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    this.album = '',
    this.duration,
    this.uri,
    this.source = TrackSource.local,
    this.format = 'MP3',
    this.quality,
    this.artworkAsset,
    this.artworkPath,
    this.artworkUrl,
    this.artistImageAsset,
    this.artistImagePath,
    this.artistImageUrl,
    this.clipImageUrl,
    this.lyrics,
    this.favorite = false,
    this.addedAt,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final Duration? duration;

  /// Chemin de fichier local, URL distante ou asset média (`asset:///...`).
  final String? uri;
  final TrackSource source;
  final String format;
  final String? quality;

  final String? artworkAsset;
  final String? artworkPath;
  final String? artworkUrl;

  final String? artistImageAsset;
  final String? artistImagePath;
  final String? artistImageUrl;
  final String? clipImageUrl;

  final SongLyrics? lyrics;
  final bool favorite;
  final DateTime? addedAt;

  bool get isPlayable => uri != null && uri!.trim().isNotEmpty;
  bool get isDemo => source == TrackSource.demo;
  bool get isStream => source == TrackSource.stream;

  /// Libellé de qualité affiché dans l'interface.
  String get qualityLabel {
    if (quality != null && quality!.trim().isNotEmpty) return quality!;
    return format.toUpperCase();
  }

  /// Sous-titre façon maquette : « Klara Vance · FLAC 24-bit ».
  String get subtitle => '$artist · $qualityLabel';

  Track copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    String? uri,
    TrackSource? source,
    String? format,
    String? quality,
    String? artworkAsset,
    String? artworkPath,
    String? artworkUrl,
    String? artistImageAsset,
    String? artistImagePath,
    String? artistImageUrl,
    String? clipImageUrl,
    SongLyrics? lyrics,
    bool? favorite,
    DateTime? addedAt,
  }) {
    return Track(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      uri: uri ?? this.uri,
      source: source ?? this.source,
      format: format ?? this.format,
      quality: quality ?? this.quality,
      artworkAsset: artworkAsset ?? this.artworkAsset,
      artworkPath: artworkPath ?? this.artworkPath,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      artistImageAsset: artistImageAsset ?? this.artistImageAsset,
      artistImagePath: artistImagePath ?? this.artistImagePath,
      artistImageUrl: artistImageUrl ?? this.artistImageUrl,
      clipImageUrl: clipImageUrl ?? this.clipImageUrl,
      lyrics: lyrics ?? this.lyrics,
      favorite: favorite ?? this.favorite,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'duration': duration?.inMilliseconds,
        'uri': uri,
        'source': source.name,
        'format': format,
        'quality': quality,
        'artworkAsset': artworkAsset,
        'artworkPath': artworkPath,
        'artworkUrl': artworkUrl,
        'artistImageAsset': artistImageAsset,
        'artistImagePath': artistImagePath,
        'artistImageUrl': artistImageUrl,
        'clipImageUrl': clipImageUrl,
        'lyrics': lyrics?.toJson(),
        'favorite': favorite,
        'addedAt': addedAt?.toIso8601String(),
      };

  factory Track.fromJson(Map<String, dynamic> json) {
    final lyricsJson = json['lyrics'];
    return Track(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: json['title'] as String? ?? 'Sans titre',
      artist: json['artist'] as String? ?? 'Artiste inconnu',
      album: json['album'] as String? ?? '',
      duration: json['duration'] == null
          ? null
          : Duration(milliseconds: (json['duration'] as num).toInt()),
      uri: json['uri'] as String?,
      source: TrackSource.values.firstWhere(
        (source) => source.name == json['source'],
        orElse: () => TrackSource.local,
      ),
      format: json['format'] as String? ?? 'MP3',
      quality: json['quality'] as String?,
      artworkAsset: json['artworkAsset'] as String?,
      artworkPath: json['artworkPath'] as String?,
      artworkUrl: json['artworkUrl'] as String?,
      artistImageAsset: json['artistImageAsset'] as String?,
      artistImagePath: json['artistImagePath'] as String?,
      artistImageUrl: json['artistImageUrl'] as String?,
      clipImageUrl: json['clipImageUrl'] as String?,
      lyrics: lyricsJson is Map
          ? SongLyrics.fromJson(Map<String, dynamic>.from(lyricsJson))
          : null,
      favorite: json['favorite'] as bool? ?? false,
      addedAt: json['addedAt'] != null ? DateTime.tryParse(json['addedAt'] as String) : null,
    );
  }
}
