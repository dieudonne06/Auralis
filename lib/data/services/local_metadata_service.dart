import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/foundation.dart';

import '../models/lyrics.dart';
import '../models/track.dart';
import 'artwork_service.dart';

/// Lit les tags audio d'un fichier local pour construire un [Track].
class LocalMetadataService {
  LocalMetadataService(this._artworkService);

  final ArtworkService _artworkService;

  static const _supportedExtensions = {
    'mp3', 'flac', 'wav', 'm4a', 'mp4', 'aac', 'ogg', 'opus', 'aiff', 'aif', 'wma', 'ape',
  };

  static bool isSupported(String path) {
    final ext = _extension(path);
    return _supportedExtensions.contains(ext);
  }

  Future<Track> trackFromFile(File file) async {
    final ext = _extension(file.path);
    final format = _formatLabel(ext);
    AudioMetadata? metadata;
    try {
      metadata = readMetadata(file, getImage: true);
    } catch (error) {
      debugPrint('Tags illisibles pour ${file.path}: $error');
    }

    final parsed = _parseFileName(file.path);
    final pictures = metadata?.pictures ?? const <Picture>[];
    final artworkPath = pictures.isNotEmpty ? await _saveCover(pictures, file.path) : null;

    final sampleRate = metadata?.sampleRate;
    final parts = <String>[format];
    if (sampleRate != null && sampleRate > 0) {
      final khz = sampleRate / 1000;
      parts.add('${khz == khz.roundToDouble() ? khz.toStringAsFixed(0) : khz.toStringAsFixed(1)} kHz');
    }
    final quality = parts.join(' · ');

    SongLyrics? lyrics;
    final rawLyrics = metadata?.lyrics;
    if (rawLyrics != null && rawLyrics.trim().isNotEmpty) {
      lyrics = rawLyrics.contains(RegExp(r'\[\d{1,2}:\d{2}'))
          ? SongLyrics.parseLrc(rawLyrics, source: 'Tags ID3')
          : SongLyrics(plain: rawLyrics.trim(), source: 'Tags ID3');
    }

    return Track(
      id: 'local:${file.path}',
      title: _cleanTitle(metadata?.title) ?? parsed.title,
      artist: _cleanTitle(metadata?.artist) ?? parsed.artist,
      album: _cleanTitle(metadata?.album) ?? '',
      duration: metadata?.duration,
      uri: file.uri.toString(),
      source: TrackSource.local,
      format: format,
      quality: quality,
      artworkPath: artworkPath,
      lyrics: lyrics,
      addedAt: DateTime.now(),
    );
  }

  Future<String?> _saveCover(List<Picture> pictures, String path) async {
    if (pictures.isEmpty) return null;
    final picture = pictures.firstWhere(
      (picture) => picture.pictureType == PictureType.coverFront,
      orElse: () => pictures.first,
    );
    final extension = switch (picture.mimetype.toLowerCase()) {
      'image/png' => '.png',
      'image/webp' => '.webp',
      _ => '.jpg',
    };
    return _artworkService.saveBytes(
      picture.bytes,
      'embedded_${path.hashCode}',
      extension: extension,
    );
  }

  static String _extension(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    return dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
  }

  static String _formatLabel(String extension) {
    return switch (extension) {
      'mp3' => 'MP3',
      'flac' => 'FLAC',
      'wav' => 'WAV',
      'm4a' || 'mp4' => 'AAC',
      'aac' => 'AAC',
      'ogg' => 'OGG',
      'opus' => 'OPUS',
      'aiff' || 'aif' => 'AIFF',
      'wma' => 'WMA',
      'ape' => 'APE',
      _ => extension.isEmpty ? 'AUDIO' : extension.toUpperCase(),
    };
  }

  static String? _cleanTitle(String? value) {
    final cleaned = value?.trim();
    return cleaned == null || cleaned.isEmpty ? null : cleaned;
  }

  ({String title, String artist}) _parseFileName(String path) {
    var name = path.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    if (dot != -1) name = name.substring(0, dot);
    name = name.replaceFirst(RegExp(r'^\d{1,3}[\s._-]+'), '').trim();
    final separator = name.contains(' - ') ? ' - ' : (name.contains(' – ') ? ' – ' : null);
    if (separator != null) {
      final pieces = name.split(separator);
      final artist = pieces.first.trim();
      final title = pieces.sublist(1).join(separator).trim();
      if (artist.isNotEmpty && title.isNotEmpty) {
        return (title: title, artist: artist);
      }
    }
    return (title: name.isEmpty ? 'Sans titre' : name, artist: 'Artiste inconnu');
  }
}
