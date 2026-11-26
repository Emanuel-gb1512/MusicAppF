/// Qué tipo de temporizador de apagado está activo.
enum SleepTimerMode {
  off,

  /// Se detiene pasado un tiempo.
  afterDuration,

  /// Se detiene al terminar la canción que está sonando.
  endOfTrack,
}

/// Temporizador de apagado. Es lógica pura: no tiene un reloj propio, así que
/// el reproductor le pregunta cuándo debe parar. El reloj se puede sustituir
/// en las pruebas.
class SleepTimer {
  SleepTimer({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  SleepTimerMode _mode = SleepTimerMode.off;
  DateTime? _endsAt;

  SleepTimerMode get mode => _mode;
  bool get isActive => _mode != SleepTimerMode.off;

  /// Cuándo termina, si es un temporizador por tiempo.
  DateTime? get endsAt => _endsAt;

  /// Cuánto falta, si es un temporizador por tiempo. Nunca es negativo.
  Duration? get remaining {
    final end = _endsAt;
    if (end == null) return null;

    final left = end.difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Se detendrá cuando pase [duration].
  void startAfter(Duration duration) {
    if (duration <= Duration.zero) {
      throw ArgumentError.value(duration, 'duration', 'Debe ser mayor que cero.');
    }

    _mode = SleepTimerMode.afterDuration;
    _endsAt = _now().add(duration);
  }

  /// Se detendrá al terminar la canción que está sonando.
  void startAtEndOfTrack() {
    _mode = SleepTimerMode.endOfTrack;
    _endsAt = null;
  }

  void cancel() {
    _mode = SleepTimerMode.off;
    _endsAt = null;
  }

  /// ¿Ya se cumplió el tiempo de un temporizador por tiempo?
  bool get hasExpired {
    if (_mode != SleepTimerMode.afterDuration) return false;

    final end = _endsAt;
    return end != null && !_now().isBefore(end);
  }

  /// Hay que llamarlo cuando una canción termina: dice si hay que detenerse
  /// en lugar de pasar a la siguiente.
  bool shouldStopAfterTrack() =>
      _mode == SleepTimerMode.endOfTrack || hasExpired;
}