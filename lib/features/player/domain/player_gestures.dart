/// Qué hacer ante un deslizamiento horizontal sobre la portada o el mini reproductor.
enum SwipeAction { none, next, previous }

/// Velocidad mínima, en píxeles por segundo, para que un deslizamiento cuente.
const double swipeVelocityThreshold = 300;

/// Velocidad mínima hacia abajo para cerrar la pantalla del reproductor.
const double closeSwipeVelocityThreshold = 700;

/// Cuánto salta un doble toque sobre la portada.
const Duration skipInterval = Duration(seconds: 10);

/// Deslizar a la izquierda pasa a la siguiente canción y a la derecha, a la anterior,
/// como pasar las páginas de un libro. Los movimientos lentos no cuentan.
SwipeAction swipeActionFor(double horizontalVelocity) {
  if (horizontalVelocity <= -swipeVelocityThreshold) return SwipeAction.next;
  if (horizontalVelocity >= swipeVelocityThreshold) return SwipeAction.previous;
  return SwipeAction.none;
}

/// A dónde ir tras un doble toque: la mitad izquierda retrocede y la derecha adelanta
/// [skipInterval]. Nunca sale del rango de la canción.
Duration doubleTapSeekTarget({
  required bool leftSide,
  required Duration position,
  Duration? duration,
}) {
  final target = leftSide ? position - skipInterval : position + skipInterval;

  if (target < Duration.zero) return Duration.zero;
  if (duration != null && target > duration) return duration;

  return target;
}

/// ¿Un deslizamiento vertical hacia abajo cierra el reproductor?
bool isCloseSwipe(double verticalVelocity) =>
    verticalVelocity >= closeSwipeVelocityThreshold;