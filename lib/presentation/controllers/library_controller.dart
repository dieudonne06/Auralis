import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/lyrics.dart';
import '../../data/models/track.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/services/local_metadata_service.dart';

class LibraryImportResult {
  const LibraryImportResult({
    this.imported = 0,
    this.skipped = 0,
    this.errors = const [],
    this.cancelled = false,
  });

  final int imported;
  final int skipped;
  final List<String> errors;
  final bool cancelled;

  String get message {
    if (cancelled) return 'Import annulé';
    if (imported == 0 && skipped == 0 && errors.isEmpty) return 'Aucun fichier sélectionné';
    final parts = <String>[
      if (imported > 0) '$imported morceau${imported > 1 ? 'x' : ''} importé${imported > 1 ? 's' : ''}',
      if (skipped > 0) '$skipped déjà présent${skipped > 1 ? 's' : ''}',
      if (errors.isNotEmpty) '${errors.length} erreur${errors.length > 1 ? 's' : ''}',
    ];
    return parts.join(' · ');
  }
}

/// Gère la bibliothèque locale, les favoris et l'enrichissement des fiches.
class LibraryController extends ChangeNotifier {
  LibraryController({
    required this.repository,
    required this.metadataService,
    required List<Track> initial,
  }) : _tracks = List<Track>.from(initial);

  final LibraryRepository repository;
  final LocalMetadataService metadataService;

  List<Track> _tracks;
  bool _busy = false;

  List<Track> get tracks => List.unmodifiable(_tracks);
  bool get isBusy => _busy;
  int get count => _tracks.length;
  List<Track> get favorites => _tracks.where((track) => track.favorite).toList();
  List<Track> get localTracks =>
      _tracks.where((track) => track.source == TrackSource.local).toList();
  int get demoCount => _tracks.where((track) => track.isDemo).length;

  List<String> get artists {
    final names = _tracks.map((track) => track.artist).toSet().toList();
    names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names;
  }

  List<Track> forArtist(String artist) =>
      _tracks.where((track) => track.artist.toLowerCase() == artist.toLowerCase()).toList();

  Track? findById(String id) {
    for (final track in _tracks) {
      if (track.id == id) return track;
    }
    return null;
  }

  Track? findByUri(String uri) {
    for (final track in _tracks) {
      if (track.uri == uri) return track;
    }
    return null;
  }

  Future<void> _persist() => repository.save(_tracks);

  void _commit() {
    notifyListeners();
    unawaited(_persist());
  }

  void addTrack(Track track) {
    final existing = _tracks.indexWhere(
      (item) => item.id == track.id || (track.uri != null && item.uri == track.uri),
    );
    if (existing != -1) {
      _tracks[existing] = _tracks[existing].copyWith(
        lyrics: track.lyrics,
        artworkPath: track.artworkPath,
        artworkUrl: track.artworkUrl,
        artistImagePath: track.artistImagePath,
        artistImageUrl: track.artistImageUrl,
        clipImageUrl: track.clipImageUrl,
      );
    } else {
      _tracks.insert(0, track);
    }
    _commit();
  }

  void updateTrack(Track track) {
    final index = _tracks.indexWhere((item) => item.id == track.id);
    if (index == -1) {
      _tracks.insert(0, track);
    } else {
      _tracks[index] = track;
    }
    _commit();
  }

  void removeTrack(String id) {
    _tracks.removeWhere((track) => track.id == id);
    _commit();
  }

  void toggleFavorite(String id) {
    final index = _tracks.indexWhere((track) => track.id == id);
    if (index == -1) return;
    _tracks[index] = _tracks[index].copyWith(favorite: !_tracks[index].favorite);
    _commit();
  }

  void attachLyrics(String id, SongLyrics lyrics) {
    final track = findById(id);
    if (track == null) return;
    updateTrack(track.copyWith(lyrics: lyrics));
  }

  /// Ouvre un sélecteur de fichiers audio puis lit les tags de chaque piste.
  Future<LibraryImportResult> pickAndImport() async {
    if (_busy) return const LibraryImportResult();
    List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const [
          'mp3', 'flac', 'wav', 'm4a', 'aac', 'ogg', 'opus', 'aiff', 'aif', 'wma', 'ape',
        ],
        dialogTitle: 'Importer des fichiers audio',
      );
    } catch (error) {
      debugPrint('Sélecteur audio personnalisé indisponible: $error');
      try {
        files = await FilePicker.pickFiles(
          type: FileType.any,
          dialogTitle: 'Importer des fichiers audio',
        );
      } catch (fallbackError) {
        debugPrint('Sélecteur de fichiers indisponible: $fallbackError');
        return LibraryImportResult(errors: ['Sélecteur indisponible: $fallbackError']);
      }
    }

    if (files.isEmpty) {
      return const LibraryImportResult(cancelled: true);
    }
    final paths = files
        .map((file) => file.path)
        .whereType<String>()
        .where(LocalMetadataService.isSupported)
        .toList();
    return importPaths(paths);
  }

  Future<LibraryImportResult> importPaths(List<String> paths) async {
    if (paths.isEmpty) return const LibraryImportResult();
    _busy = true;
    notifyListeners();
    var imported = 0;
    var skipped = 0;
    final errors = <String>[];
    try {
      for (final path in paths) {
        try {
          final file = File(path);
          if (!await file.exists()) {
            errors.add('Fichier introuvable : $path');
            continue;
          }
          final uri = file.uri.toString();
          if (findByUri(uri) != null) {
            skipped++;
            continue;
          }
          final track = await metadataService.trackFromFile(file);
          _tracks.insert(0, track);
          imported++;
        } catch (error) {
          errors.add('$path : $error');
        }
      }
      if (imported > 0) await _persist();
    } finally {
      _busy = false;
      notifyListeners();
    }
    return LibraryImportResult(imported: imported, skipped: skipped, errors: errors);
  }

  /// Importe un fichier `.lrc` ou `.txt` pour le morceau courant.
  Future<SongLyrics?> pickLyricsFile() async {
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['lrc', 'txt'],
        dialogTitle: 'Importer des paroles',
      );
      final path = result?.path;
      if (path == null) return null;
      final bytes = await File(path).readAsBytes();
      String content;
      try {
        content = utf8.decode(bytes);
      } catch (_) {
        content = latin1.decode(bytes, allowInvalid: true);
      }
      if (content.contains(RegExp(r'\[\d{1,2}:\d{2}'))) {
        return SongLyrics.parseLrc(content, source: 'Fichier LRC');
      }
      return SongLyrics(plain: content.trim(), source: 'Fichier texte');
    } catch (error) {
      debugPrint('Import de paroles impossible: $error');
      return null;
    }
  }

  Future<void> resetLibrary() async {
    await repository.reset();
    _tracks = const [];
    await _persist();
    notifyListeners();
  }

  /// Restaure le catalogue de démonstration livré avec l'application.
  Future<void> restoreDemoCatalog() async {
    _tracks = List<Track>.from(DemoCatalog.tracks);
    await _persist();
    notifyListeners();
  }
}
