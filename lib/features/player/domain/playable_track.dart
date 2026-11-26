/// Cómo se reproduce una canción según su proveedor.
enum PlaybackKind {
  /// Hay una dirección de audio: se reproduce con el motor de audio,
  /// también en segundo plano.
  directStream,

  /// Solo se puede con el reproductor oficial incrustado (YouTube):
  /// en primer plano y con el video visible.
  embeddedPlayer,

  /// Solo se puede abrir en la app oficial del servicio.
  externalApp,
}

/// Una canción lista para ponerse en la cola de reproducción.
///
/// No guarda direcciones de audio: esas caducan, así que se piden al servidor
/// justo antes de reproducir.
class PlayableTrack {
  const PlayableTrack({
    required this.catalogId,
    required this.title,
    required this.provider,
    required this.externalId,
    this.artists = const [],
    this.album,
    this.coverUrl,
    this.duration,
  });

  /// Identificador de la canción en el catálogo de TONYX.
  final int catalogId;

  final String title;
  final List<String> artists;
  final String? album;
  final String? coverUrl;
  final Duration? duration;

  /// Código del proveedor de donde se reproduce (jamendo, internet_archive, youtube...).
  final String provider;

  /// Identificador de la canción en ese proveedor (en YouTube, el del video).
  final String externalId;

  /// Los artistas separados por comas, listo para mostrar.
  String get artistLabel => artists.join(', ');

  /// Cómo hay que reproducirla.
  PlaybackKind get kind => switch (provider) {
        'youtube' => PlaybackKind.embeddedPlayer,
        'youtube_music' || 'spotify' => PlaybackKind.externalApp,
        _ => PlaybackKind.directStream,
      };
}