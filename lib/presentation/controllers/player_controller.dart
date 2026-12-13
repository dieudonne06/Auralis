import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/lyrics.dart';
import '../../data/models/track.dart';
import '../../data/services/artwork_service.dart';
import '../../data/services/audio_service.dart';
import '../../data/services/lyrics_service.dart';
import 'library_controller.dart';
import 'settings_controller.dart';

enum RepeatMode { off, all, one }

/// Orchestre la file de lecture, les paroles et les visuels du morceau courant.
class PlayerController extends ChangeNotifier {
  PlayerController({
    required this.audio,
    required this.library,
    required this.settings,
    required this.lyricsService,
    required this.artworkService,
  }) {
    _lastVolume = settings.volume;
    _lastSpeed = settings.playbackSpeed;
    _lastBands = List<double>.from(settings.eqBands);
    _lastEqEnabled = settings.eqEnabled;

    _positionSub = audio.positionStream.listen(_onPosition);
    _durationSub = audio.durationStream.listen(_onDuration);
    _playingSub = audio.playingStream.listen(_onPlaying);
    _completedSub = audio.completedStream.listen((completed) {
      if (completed) _onCompleted();
    });
    _errorSub = audio.errorStream.listen((error) {
      _error = error;
      notifyListeners();
    });

    library.addListener(_onLibraryChanged);
    settings.addListener(_onSettingsChanged);

    if (library.tracks.isNotEmpty) {
      _current = library.tracks.first;
      _duration = _current?.duration ?? Duration.zero;
      _queue = List<Track>.from(library.tracks);
    }
    unawaited(_applyAudioSettings());
  }

  final AudioService audio;
  final LibraryController library;
  final SettingsController settings;
  final LyricsService lyricsService;
  final ArtworkService artworkService;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<bool>? _completedSub;
  StreamSubscription<String>? _errorSub;
  Timer? _sleepTimer;
  final Set<String> _enriching = {};

  Track? _current;
  List<Track> _queue = [];
  int _index = 0;
  bool _opened = false;
  bool _isPlaying = false;
  bool _shuffle = false;
  RepeatMode _repeat = RepeatMode.off;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _lyricsBusy = false;
  bool _artworkBusy = false;
  String? _error;
  int _sleepMinutes = 0;
  bool _queueIsLibrary = true;

  double _lastVolume = 0.8;
  double _lastSpeed = 1.0;
  List<double> _lastBands = const [];
  bool _lastEqEnabled = true;

  Track? get current => _current;
  List<Track> get queue => List.unmodifiable(_queue);
  int get index => _index;
  bool get isPlaying => _isPlaying;
  bool get isOpened => _opened;
  Duration get position => _position;
  Duration get duration =>
      _duration > Duration.zero ? _duration : (_current?.duration ?? Duration.zero);
  double get progress {
    final total = duration.inMilliseconds;
    if (total <= 0) return 0;
    return (_position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  bool get shuffle => _shuffle;
  RepeatMode get repeat => _repeat;
  bool get lyricsBusy => _lyricsBusy;
  bool get artworkBusy => _artworkBusy;
  String? get error => _error;
  int get sleepMinutes => _sleepMinutes;
  String get sleepLabel => _sleepMinutes == 0 ? 'Off' : '$_sleepMinutes min';
  SongLyrics? get lyrics => _current?.lyrics;
  bool get isFavorite => _current?.favorite ?? false;

  String get positionLabel => formatDuration(_position);
  String get durationLabel => formatDuration(duration);

  Future<void> _applyAudioSettings() async {
    await audio.setVolume(settings.volume);
    await audio.setRate(settings.playbackSpeed);
    await audio.applyEqualizer(settings.eqBands, settings.eqEnabled);
    if (settings.spatialEnabled) await audio.applySpatial(true);
  }

  // ---------------------------------------------------------------------------
  // Lecture
  // ---------------------------------------------------------------------------

  Future<void> playTrack(
    Track track, {
    List<Track>? queue,
    bool autoPlay = true,
    bool queueIsLibrary = false,
  }) async {
    final nextQueue = queue == null ? List<Track>.from(library.tracks) : List<Track>.from(queue);
    if (nextQueue.every((item) => item.id != track.id)) nextQueue.insert(0, track);
    _queue = nextQueue;
    _queueIsLibrary = queue == null || queueIsLibrary;
    _current = track;
    _index = _queue.indexWhere((item) => item.id == track.id);
    if (_index < 0) _index = 0;
    _position = Duration.zero;
    _duration = track.duration ?? Duration.zero;
    _opened = true;
    _isPlaying = autoPlay;
    _error = null;
    notifyListeners();

    try {
      await audio.open(track, play: autoPlay);
      if (_current?.id != track.id) return;
      await _applyAudioSettings();
    } catch (error) {
      _isPlaying = false;
      _opened = false;
      _error = 'Lecture impossible : $error';
      notifyListeners();
      return;
    }
    unawaited(_autoEnrich(track));
  }

  Future<void> togglePlay() async {
    if (_current == null) {
      if (library.tracks.isEmpty) return;
      await playTrack(library.tracks.first);
      return;
    }
    if (!_opened) {
      await playTrack(_current!, queue: _queueIsLibrary ? library.tracks : _queue);
      return;
    }
    if (_isPlaying) {
      await audio.pause();
    } else {
      await audio.play();
    }
  }

  Future<void> playPause() => togglePlay();

  Future<void> next({bool auto = false}) async {
    if (_queue.isEmpty) return;
    final currentIndex = _queue.indexWhere((item) => item.id == _current?.id);
    final base = currentIndex == -1 ? _index : currentIndex;
    var nextIndex = base + 1;
    if (_shuffle && _queue.length > 1) {
      do {
        nextIndex = Random().nextInt(_queue.length);
      } while (nextIndex == base);
    }
    if (nextIndex >= _queue.length) {
      if (auto && _repeat == RepeatMode.off) {
        _isPlaying = false;
        notifyListeners();
        await audio.pause();
        return;
      }
      nextIndex = 0;
    }
    await playTrack(
      _queue[nextIndex],
      queue: _queue,
      queueIsLibrary: _queueIsLibrary,
    );
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (_position > const Duration(seconds: 3)) {
      await seek(Duration.zero);
      return;
    }
    final currentIndex = _queue.indexWhere((item) => item.id == _current?.id);
    final base = currentIndex == -1 ? _index : currentIndex;
    var previousIndex = base - 1;
    if (previousIndex < 0) previousIndex = _queue.length - 1;
    await playTrack(
      _queue[previousIndex],
      queue: _queue,
      queueIsLibrary: _queueIsLibrary,
    );
  }

  Future<void> seek(Duration position) async {
    final total = duration;
    var target = position;
    if (target < Duration.zero) target = Duration.zero;
    if (total > Duration.zero && target > total) target = total;
    _position = target;
    notifyListeners();
    await audio.seek(target);
  }

  Future<void> seekFraction(double fraction) async {
    final total = duration;
    if (total <= Duration.zero) return;
    await seek(Duration(milliseconds: (total.inMilliseconds * fraction.clamp(0.0, 1.0)).round()));
  }

  Future<void> rewind10() => seek(_position - const Duration(seconds: 10));

  Future<void> forward10() => seek(_position + const Duration(seconds: 10));

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeat() {
    _repeat = switch (_repeat) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    notifyListeners();
  }

  void cycleSpeed() {
    const speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
    final currentIndex = speeds.indexWhere((speed) => (speed - settings.playbackSpeed).abs() < 0.01);
    final next = speeds[(currentIndex + 1) % speeds.length];
    settings.setPlaybackSpeed(next);
  }

  void toggleSpatial() {
    settings.setSpatialEnabled(!settings.spatialEnabled);
    unawaited(audio.applySpatial(settings.spatialEnabled));
  }

  void cycleSleepTimer() {
    const options = [0, 15, 30, 60];
    final currentIndex = options.indexOf(_sleepMinutes);
    final next = options[(currentIndex + 1) % options.length];
    setSleepTimer(next);
  }

  void setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    _sleepMinutes = minutes;
    if (minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        _sleepMinutes = 0;
        notifyListeners();
        unawaited(audio.pause());
      });
    }
    notifyListeners();
  }

  void toggleFavoriteCurrent() {
    final track = _current;
    if (track == null) return;
    library.toggleFavorite(track.id);
    final updated = library.findById(track.id);
    if (updated != null) {
      _current = updated;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Égaliseur et volume (relayés aux préférences)
  // ---------------------------------------------------------------------------

  void setVolume(double value) => settings.setVolume(value);

  void setEqBand(int index, double value) => settings.setEqBand(index, value);

  void applyEqPreset(String name) => settings.setEqPreset(name);

  void toggleEq() => settings.setEqEnabled(!settings.eqEnabled);

  // ---------------------------------------------------------------------------
  // Paroles & visuels en ligne
  // ---------------------------------------------------------------------------

  Future<String> fetchLyricsForCurrent() async {
    final track = _current;
    if (track == null) return 'Aucun morceau sélectionné';
    return fetchLyricsFor(track);
  }

  Future<String> fetchLyricsFor(Track track) async {
    if (!settings.internetEnabled) return 'Active l’accès internet dans les paramètres';
    if (_lyricsBusy) return 'Recherche de paroles déjà en cours';
    _lyricsBusy = true;
    notifyListeners();
    try {
      final result = await lyricsService.fetch(track.title, track.artist, duration: track.duration);
      if (result == null || result.isEmpty) {
        return 'Paroles introuvables pour « ${track.title} »';
      }
      final latest = library.findById(track.id) ?? track;
      _applyTrackUpdate(latest.copyWith(lyrics: result));
      return result.isSynced
          ? 'Paroles synchronisées importées · ${result.source}'
          : 'Paroles importées · ${result.source}';
    } catch (error) {
      return 'Recherche de paroles impossible : $error';
    } finally {
      _lyricsBusy = false;
      notifyListeners();
    }
  }

  Future<String> fetchArtworkForCurrent() async {
    final track = _current;
    if (track == null) return 'Aucun morceau sélectionné';
    return fetchArtworkFor(track);
  }

  Future<String> fetchArtworkFor(Track track) async {
    if (!settings.internetEnabled) return 'Active l’accès internet dans les paramètres';
    if (_artworkBusy) return 'Recherche de visuel déjà en cours';
    _artworkBusy = true;
    notifyListeners();
    try {
      final latest = library.findById(track.id) ?? track;
      return await _loadArtwork(latest);
    } catch (error) {
      return 'Recherche de visuel impossible : $error';
    } finally {
      _artworkBusy = false;
      notifyListeners();
    }
  }

  Future<String> _loadArtwork(Track track) async {
    final bundle = await artworkService.findArtwork(track.title, track.artist);
    if (bundle == null || bundle.isEmpty) {
      return 'Aucun visuel trouvé pour « ${track.title} »';
    }
    final coverPath = bundle.trackArtworkUrl == null
        ? null
        : await artworkService.download(bundle.trackArtworkUrl!, '${track.id}_cover');
    final artistPath = bundle.artistImageUrl == null
        ? null
        : await artworkService.download(bundle.artistImageUrl!, '${track.id}_artist');

    final updated = track.copyWith(
      artworkPath: coverPath,
      artworkUrl: bundle.trackArtworkUrl,
      artistImagePath: artistPath,
      artistImageUrl: bundle.artistImageUrl,
      clipImageUrl: bundle.clipImageUrl,
    );
    _applyTrackUpdate(updated);
    return 'Visuel importé · ${bundle.provider ?? 'en ligne'}';
  }

  void setLyricsForCurrent(SongLyrics lyrics) {
    final track = _current;
    if (track == null) return;
    _applyTrackUpdate(track.copyWith(lyrics: lyrics));
  }

  void _applyTrackUpdate(Track updated) {
    if (_current?.id == updated.id) {
      _current = updated;
    }
    final existing = library.findById(updated.id);
    if (existing != null) {
      library.updateTrack(updated);
    }
    notifyListeners();
  }

  Future<void> _autoEnrich(Track track) async {
    if (!settings.internetEnabled || !track.isPlayable) return;
    if (_enriching.contains(track.id)) return;
    final needsLyrics = settings.autoFetchLyrics && (track.lyrics == null || track.lyrics!.isEmpty);
    final needsArtwork = settings.autoFetchArtwork &&
        track.artworkAsset == null &&
        track.artworkPath == null &&
        track.artworkUrl == null;
    if (!needsLyrics && !needsArtwork) return;

    _enriching.add(track.id);
    try {
      if (needsLyrics) {
        final result =
            await lyricsService.fetch(track.title, track.artist, duration: track.duration);
        if (result != null && !result.isEmpty) {
          final latest = library.findById(track.id) ?? track;
          _applyTrackUpdate(latest.copyWith(lyrics: result));
        }
      }
      if (needsArtwork) {
        final latest = library.findById(track.id) ?? track;
        await _loadArtwork(latest);
      }
    } catch (error) {
      debugPrint('Enrichissement automatique impossible: $error');
    } finally {
      _enriching.remove(track.id);
    }
  }

  // ---------------------------------------------------------------------------
  // Synchronisation avec la bibliothèque et les préférences
  // ---------------------------------------------------------------------------

  void _onLibraryChanged() {
    if (_queueIsLibrary) {
      _queue = List<Track>.from(library.tracks);
    }
    if (_current != null) {
      final updated = library.findById(_current!.id);
      if (updated != null) _current = updated;
    }
    notifyListeners();
  }

  void _onSettingsChanged() {
    if ((settings.volume - _lastVolume).abs() > 0.001) {
      _lastVolume = settings.volume;
      unawaited(audio.setVolume(settings.volume));
    }
    if ((settings.playbackSpeed - _lastSpeed).abs() > 0.001) {
      _lastSpeed = settings.playbackSpeed;
      unawaited(audio.setRate(settings.playbackSpeed));
    }
    if (!listEquals(settings.eqBands, _lastBands) || settings.eqEnabled != _lastEqEnabled) {
      _lastBands = List<double>.from(settings.eqBands);
      _lastEqEnabled = settings.eqEnabled;
      unawaited(audio.applyEqualizer(settings.eqBands, settings.eqEnabled));
    }
  }

  void _onPosition(Duration value) {
    if ((value - _position).abs() < const Duration(milliseconds: 80)) return;
    _position = value;
    notifyListeners();
  }

  void _onDuration(Duration value) {
    if (value <= Duration.zero) return;
    _duration = value;
    notifyListeners();
  }

  void _onPlaying(bool value) {
    _isPlaying = value;
    if (value) _opened = true;
    notifyListeners();
  }

  void _onCompleted() {
    if (_repeat == RepeatMode.one) {
      unawaited(seek(Duration.zero));
      unawaited(audio.play());
      return;
    }
    unawaited(next(auto: true));
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playingSub?.cancel();
    _completedSub?.cancel();
    _errorSub?.cancel();
    _sleepTimer?.cancel();
    library.removeListener(_onLibraryChanged);
    settings.removeListener(_onSettingsChanged);
    unawaited(audio.dispose());
    super.dispose();
  }
}
