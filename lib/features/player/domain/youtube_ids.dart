final RegExp _idPattern = RegExp(r'^[A-Za-z0-9_-]{11}$');

String _withoutPrefix(String host, String prefix) =>
    host.startsWith(prefix) ? host.substring(prefix.length) : host;

/// Extrae el ID de 11 caracteres de un enlace de YouTube o de un ID suelto.
/// Devuelve null si no lo reconoce.
String? parseVideoId(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  if (_idPattern.hasMatch(text)) return text;

  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (uri == null) return null;

  var host = uri.host.toLowerCase();
  host = _withoutPrefix(host, 'www.');
  host = _withoutPrefix(host, 'm.');

  String? candidate;
  if (host == 'youtu.be') {
    candidate = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
  } else if (host == 'youtube.com' ||
      host == 'music.youtube.com' ||
      host == 'youtube-nocookie.com') {
    if (uri.path == '/watch') {
      candidate = uri.queryParameters['v'];
    } else if (uri.pathSegments.length >= 2 &&
        const {'shorts', 'embed', 'live', 'v'}
            .contains(uri.pathSegments.first)) {
      candidate = uri.pathSegments[1];
    }
  }

  if (candidate != null && _idPattern.hasMatch(candidate)) return candidate;
  return null;
}