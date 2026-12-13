import 'package:flutter/foundation.dart';

/// Une ligne de paroles horodatée (format LRC).
@immutable
class LyricLine {
  const LyricLine({required this.time, required this.text});

  final Duration time;
  final String text;

  Map<String, dynamic> toJson() => {'t': time.inMilliseconds, 'x': text};

  factory LyricLine.fromJson(Map<String, dynamic> json) => LyricLine(
        time: Duration(milliseconds: (json['t'] as num?)?.toInt() ?? 0),
        text: json['x'] as String? ?? '',
      );
}

/// Paroles d'un morceau, synchronisées ou non.
@immutable
class SongLyrics {
  const SongLyrics({
    required this.plain,
    this.synced,
    this.lines = const [],
    this.source = 'Manuel',
  });

  final String? plain;
  final String? synced;
  final List<LyricLine> lines;
  final String source;

  bool get isSynced => lines.isNotEmpty && synced != null && synced!.trim().isNotEmpty;
  bool get isEmpty => (plain == null || plain!.trim().isEmpty) && lines.isEmpty;

  /// Analyse un contenu LRC. Les lignes sans timestamp sont conservées
  /// comme paroles non synchronisées.
  static SongLyrics parseLrc(String raw, {String source = 'Fichier LRC'}) {
    final lines = <LyricLine>[];
    final plainLines = <String>[];
    final timePattern = RegExp(r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]');
    final offsetPattern = RegExp(r'\[offset:([+-]?\d+)\]', caseSensitive: false);
    var offsetMs = 0;
    final offsetMatch = offsetPattern.firstMatch(raw);
    if (offsetMatch != null) {
      offsetMs = int.tryParse(offsetMatch.group(1) ?? '0') ?? 0;
    }

    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final matches = timePattern.allMatches(rawLine).toList();
      var text = rawLine.replaceAll(timePattern, '').trim();
      text = text.replaceAll(offsetPattern, '').trim();
      if (matches.isEmpty) {
        if (text.isNotEmpty) plainLines.add(text);
        continue;
      }
      // Un fichier LRC peut contenir plusieurs timestamps pour une même ligne.
      for (final match in matches) {
        final minutes = int.parse(match.group(1)!);
        final seconds = int.parse(match.group(2)!);
        final fractionRaw = match.group(3);
        var fractionMs = 0;
        if (fractionRaw != null) {
          fractionMs = fractionRaw.length == 1
              ? int.parse(fractionRaw) * 100
              : fractionRaw.length == 2
                  ? int.parse(fractionRaw) * 10
                  : int.parse(fractionRaw);
        }
        final time = Duration(
          minutes: minutes,
          seconds: seconds,
          milliseconds: fractionMs + offsetMs,
        );
        if (text.isNotEmpty) lines.add(LyricLine(time: time, text: text));
      }
      if (text.isNotEmpty) plainLines.add(text);
    }

    if (lines.isNotEmpty) {
      lines.sort((a, b) => a.time.compareTo(b.time));
    }
    final plain = plainLines.isEmpty ? null : plainLines.join('\n');
    return SongLyrics(
      plain: plain,
      synced: lines.isEmpty ? null : raw,
      lines: lines,
      source: source,
    );
  }

  Map<String, dynamic> toJson() => {
        'plain': plain,
        'synced': synced,
        'lines': lines.map((line) => line.toJson()).toList(),
        'source': source,
      };

  factory SongLyrics.fromJson(Map<String, dynamic> json) {
    final rawLines = (json['lines'] as List?) ?? const [];
    return SongLyrics(
      plain: json['plain'] as String?,
      synced: json['synced'] as String?,
      lines: rawLines
          .whereType<Map>()
          .map((line) => LyricLine.fromJson(Map<String, dynamic>.from(line)))
          .toList(),
      source: json['source'] as String? ?? 'Manuel',
    );
  }
}
