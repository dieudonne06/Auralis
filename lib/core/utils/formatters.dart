/// Formatte une durée en `MM:SS` (ou `HH:MM:SS` au-delà d'une heure).
String formatDuration(Duration? duration) {
  if (duration == null) return '--:--';
  final total = duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

/// Formatte un gain d'égaliseur : `+3.5 dB`, `0 dB`.
String formatGain(double value) {
  if (value == 0) return '0 dB';
  final rounded = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return '${value > 0 ? '+' : ''}$rounded dB';
}

/// Formatte une fréquence d'égaliseur : `60 Hz`, `3.6 kHz`.
String formatFrequency(double hz) {
  if (hz >= 1000) {
    final khz = hz / 1000;
    final text = khz == khz.roundToDouble() ? khz.toStringAsFixed(0) : khz.toStringAsFixed(1);
    return '$text kHz';
  }
  return '${hz.toStringAsFixed(0)} Hz';
}

String formatSpeed(double speed) => '${speed.toStringAsFixed(1)}x';

String pluralize(int count, String singular, String plural) =>
    '$count ${count > 1 ? plural : singular}';

/// Normalise une chaîne pour les recherches et la déduplication.
String normalize(String value) {
  const replacements = {
    'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a',
    'ç': 'c',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'î': 'i', 'ï': 'i', 'í': 'i',
    'ô': 'o', 'ö': 'o', 'ó': 'o',
    'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u',
    'ÿ': 'y', 'ñ': 'n',
  };
  var result = value.toLowerCase().trim();
  replacements.forEach((from, to) => result = result.replaceAll(from, to));
  return result;
}
