import 'package:auralis/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatDuration', () {
    test('retourne un placeholder sans durée', () {
      expect(formatDuration(null), '--:--');
    });

    test('formate les minutes et secondes', () {
      expect(formatDuration(const Duration(seconds: 0)), '00:00');
      expect(formatDuration(const Duration(minutes: 3, seconds: 7)), '03:07');
      expect(formatDuration(const Duration(minutes: 59, seconds: 59)), '59:59');
    });

    test('ajoute les heures au-delà de 60 minutes', () {
      expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    });
  });

  group('formatGain', () {
    test('omet les décimales inutiles', () {
      expect(formatGain(0), '0 dB');
      expect(formatGain(3), '+3 dB');
      expect(formatGain(-3), '-3 dB');
    });

    test('conserve une décimale significative', () {
      expect(formatGain(3.5), '+3.5 dB');
      expect(formatGain(-2.4), '-2.4 dB');
    });
  });

  group('formatFrequency', () {
    test('affiche les hertz', () {
      expect(formatFrequency(60), '60 Hz');
      expect(formatFrequency(230), '230 Hz');
    });

    test('passe en kilohertz', () {
      expect(formatFrequency(1000), '1 kHz');
      expect(formatFrequency(3600), '3.6 kHz');
    });
  });

  test('formatSpeed', () {
    expect(formatSpeed(1), '1.0x');
    expect(formatSpeed(1.25), '1.3x');
  });

  test('pluralize', () {
    expect(pluralize(0, 'morceau', 'morceaux'), '0 morceau');
    expect(pluralize(1, 'morceau', 'morceaux'), '1 morceau');
    expect(pluralize(3, 'morceau', 'morceaux'), '3 morceaux');
  });

  test('normalize retire les accents et met en minuscules', () {
    expect(normalize('  Nuit Électrique '), 'nuit electrique');
    expect(normalize('Écho Cobalt'), 'echo cobalt');
  });
}
