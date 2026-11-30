import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/equalizer_presets.dart';

void main() {
  test('plano deja todas las bandas en 0', () {
    final g = presetGains(EqPreset.flat, 5, -15, 15);
    expect(g.length, 5);
    expect(g.every((x) => x == 0), isTrue);
  });

  test('graves sube la primera banda mas que la ultima', () {
    final g = presetGains(EqPreset.bass, 5, -15, 15);
    expect(g.first, greaterThan(0));
    expect(g.first, greaterThan(g.last));
  });

  test('agudos sube la ultima banda mas que la primera', () {
    final g = presetGains(EqPreset.treble, 5, -15, 15);
    expect(g.last, greaterThan(0));
    expect(g.last, greaterThan(g.first));
  });

  test('voz destaca el centro sobre los extremos', () {
    final g = presetGains(EqPreset.vocal, 5, -15, 15);
    expect(g[2], greaterThan(g[0]));
    expect(g[2], greaterThan(g[4]));
  });

  test('todos los presets respetan el rango', () {
    for (final p in EqPreset.values) {
      for (final n in [1, 3, 5, 10]) {
        final g = presetGains(p, n, -12, 12);
        expect(g.length, n);
        expect(g.every((x) => x >= -12 && x <= 12), isTrue);
      }
    }
  });

  test('con una sola banda no hay valores invalidos', () {
    final g = presetGains(EqPreset.rock, 1, -10, 10);
    expect(g.length, 1);
    expect(g.first.isFinite, isTrue);
  });
}