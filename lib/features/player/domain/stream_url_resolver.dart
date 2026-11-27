import 'playable_track.dart';

/// Averigua la dirección de audio de una canción justo antes de reproducirla.
///
/// Las direcciones de los proveedores pueden caducar, por eso nunca se guardan:
/// se piden en el momento. El motor de audio no sabe de dónde salen.
abstract interface class StreamUrlResolver {
  /// Devuelve la dirección de audio, o null si no hay ninguna.
  Future<Uri?> resolve(PlayableTrack track);
}