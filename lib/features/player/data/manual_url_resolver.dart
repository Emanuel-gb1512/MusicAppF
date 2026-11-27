import '../domain/playable_track.dart';
import '../domain/stream_url_resolver.dart';

/// Solo para la pantalla de pruebas: la dirección de audio viaja en el propio
/// `externalId` de la canción. Solo acepta direcciones http o https.
/// En la Fase 9 se reemplaza por uno que pide la dirección al servidor.
class ManualUrlResolver implements StreamUrlResolver {
  const ManualUrlResolver();

  @override
  Future<Uri?> resolve(PlayableTrack track) async {
    final uri = Uri.tryParse(track.externalId.trim());

    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;

    return uri;
  }
}