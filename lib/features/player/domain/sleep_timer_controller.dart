import 'dart:async';

import 'package:flutter/foundation.dart';

enum SleepKind { off, afterDuration, endOfTrack }

/// Temporizador de apagado. Logica pura: el reloj se inyecta y [tick] se
/// puede llamar a mano en las pruebas (autoTick: false).
class SleepTimerController extends ChangeNotifier {
  SleepTimerController({
    required VoidCallback onExpire,
    DateTime Function()? now,
    bool autoTick = true,
    this.endGuard = const Duration(milliseconds: 500),
  })  : _onExpire = onExpire,
        _now = now ?? DateTime.now,
        _autoTick = autoTick;

  final VoidCallback _onExpire;
  final DateTime Function() _now;
  final bool _autoTick;

  /// En modo "fin de la cancion", se dispara cuando falta esto o menos.
  final Duration endGuard;

  SleepKind _kind = SleepKind.off;
  DateTime? _endsAt;
  Timer? _ticker;

  SleepKind get kind => _kind;

  Duration? get remaining {
    final end = _endsAt;
    if (_kind != SleepKind.afterDuration || end == null) return null;
    final r = end.difference(_now());
    return r.isNegative ? Duration.zero : r;
  }

  void startAfter(Duration duration) {
    if (duration <= Duration.zero) return;
    _stopTicker();
    _kind = SleepKind.afterDuration;
    _endsAt = _now().add(duration);
    if (_autoTick) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
    notifyListeners();
  }

  void startEndOfTrack() {
    _stopTicker();
    _kind = SleepKind.endOfTrack;
    _endsAt = null;
    notifyListeners();
  }

  void cancel() {
    _reset();
    notifyListeners();
  }

  void tick() {
    if (_kind != SleepKind.afterDuration) return;
    final end = _endsAt;
    if (end != null && !_now().isBefore(end)) {
      _expire();
    } else {
      notifyListeners();
    }
  }

  /// Llamar con cada posicion de reproduccion.
  void onPosition(Duration position, Duration? duration) {
    if (_kind != SleepKind.endOfTrack) return;
    if (duration == null || duration <= Duration.zero) return;
    if (position <= Duration.zero) return;
    if (duration - position <= endGuard) _expire();
  }

  void _expire() {
    _reset();
    _onExpire();
    notifyListeners();
  }

  void _reset() {
    _stopTicker();
    _kind = SleepKind.off;
    _endsAt = null;
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}