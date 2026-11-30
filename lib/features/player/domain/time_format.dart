import 'dart:math';

/// Da formato a una duración: "03:25", o "1:02:03" si pasa de una hora.
/// Una duración negativa se muestra como "00:00".
String formatDuration(Duration duration) {
  final total = duration.isNegative ? Duration.zero : duration;

  final hours = total.inHours;
  final minutes = total.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = total.inSeconds.remainder(60).toString().padLeft(2, '0');

  return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
}

/// Cuánto de la canción ha sonado, de 0.0 a 1.0.
/// Si no se conoce la duración (o es cero), devuelve 0.
double progressFraction(Duration position, Duration? duration) {
  if (duration == null || duration <= Duration.zero) return 0;

  final fraction = position.inMilliseconds / duration.inMilliseconds;

  return min(1.0, max(0.0, fraction));
}