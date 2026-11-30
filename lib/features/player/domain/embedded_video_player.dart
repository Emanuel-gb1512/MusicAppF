import 'package:flutter/widgets.dart';

/// Fase del video incrustado, independiente del paquete que lo reproduce.
enum EmbeddedPhase { idle, loading, playing, paused, ended }

/// Un video de YouTube en la cola incrustada.
class EmbeddedItem {
  const EmbeddedItem({required this.videoId, required this.title});

  final String videoId;
  final String title;

  String get watchUrl => 'https://www.youtube.com/watch?v=$videoId';
}

/// Abstraccion del reproductor incrustado. La implementacion real
/// (youtube_embedded_player.dart) es un adaptador delgado al paquete.
abstract class EmbeddedVideoPlayer {
  Stream<EmbeddedPhase> get phases;
  Future<void> load(String videoId);
  void play();
  void pause();
  Widget buildView(BuildContext context);
  void dispose();
}