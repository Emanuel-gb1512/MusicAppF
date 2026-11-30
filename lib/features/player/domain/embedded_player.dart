import 'package:flutter/widgets.dart';
export 'embedded_video_player.dart';

enum EmbeddedPlayerStatus { idle, loading, playing, paused, ended, error }

/// Contrato del reproductor de video incrustado (YouTube).
/// La app solo conoce esta interfaz; el paquete concreto vive en data/.
abstract class EmbeddedVideoPlayer {
  Stream<EmbeddedPlayerStatus> get statusStream;
  EmbeddedPlayerStatus get status;
  String? get videoId;

  void load(String videoId, {bool autoPlay = true});
  void play();
  void pause();
  void stop();
  void dispose();

  /// Widget con el video visible. Vacío si todavía no se cargó nada.
  Widget buildView(BuildContext context);
}
