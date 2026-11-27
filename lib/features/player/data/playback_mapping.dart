import 'package:audio_service/audio_service.dart';

import '../domain/playback_queue.dart';

/// Pasado este tiempo, el botón "anterior" reinicia la canción en vez de ir a la anterior.
const Duration restartThreshold = Duration(seconds: 3);

/// ¿Qué hace "anterior"? Después de unos segundos reinicia la canción actual.
bool previousShouldRestart(Duration position) => position > restartThreshold;

/// Convierte el modo de repetición del sistema (notificación, auriculares) al de la cola.
RepeatMode repeatModeFromService(AudioServiceRepeatMode mode) => switch (mode) {
      AudioServiceRepeatMode.none => RepeatMode.off,
      AudioServiceRepeatMode.one => RepeatMode.one,
      _ => RepeatMode.all,
    };

/// Convierte el modo de repetición de la cola al del sistema.
AudioServiceRepeatMode repeatModeToService(RepeatMode mode) => switch (mode) {
      RepeatMode.off => AudioServiceRepeatMode.none,
      RepeatMode.one => AudioServiceRepeatMode.one,
      RepeatMode.all => AudioServiceRepeatMode.all,
    };

/// El siguiente modo al pulsar el botón de repetición: apagado, todas, una y vuelta a apagado.
RepeatMode cycleRepeatMode(RepeatMode mode) => switch (mode) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };