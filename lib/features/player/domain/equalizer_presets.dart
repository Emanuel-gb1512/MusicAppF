import 'dart:math' as math;

enum EqPreset { flat, bass, treble, vocal, rock }

/// Calcula la ganancia en dB de cada banda para un preset.
/// Funciona con cualquier numero de bandas y respeta [minDb] y [maxDb].
List<double> presetGains(
  EqPreset preset,
  int bandCount,
  double minDb,
  double maxDb,
) {
  if (bandCount <= 0) return <double>[];
  return List<double>.generate(bandCount, (i) {
    final t = bandCount == 1 ? 0.5 : i / (bandCount - 1);
    final c = _curve(preset, t);
    final db = c >= 0 ? c * maxDb : -c * minDb;
    return db.clamp(minDb, maxDb).toDouble();
  });
}

// Curva entre -1 y 1; t va de 0 (graves) a 1 (agudos).
double _curve(EqPreset preset, double t) {
  switch (preset) {
    case EqPreset.flat:
      return 0;
    case EqPreset.bass:
      return 0.8 * math.pow(1 - t, 2).toDouble();
    case EqPreset.treble:
      return 0.8 * math.pow(t, 2).toDouble();
    case EqPreset.vocal:
      return 0.6 * math.sin(math.pi * t) - 0.15;
    case EqPreset.rock:
      return 0.6 * (2 * t - 1).abs() - 0.2;
  }
}