import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/data/manual_url_resolver.dart';
import 'package:music_app/features/player/domain/playable_track.dart';

Future<Uri?> resolve(String externalId) => const ManualUrlResolver().resolve(
      PlayableTrack(
        catalogId: 1,
        title: 'Prueba',
        provider: 'manual',
        externalId: externalId,
      ),
    );

void main() {
  group('ManualUrlResolver', () {
    test('accepts https addresses', () async {
      expect(
        await resolve('https://example.com/audio.mp3'),
        Uri.parse('https://example.com/audio.mp3'),
      );
    });

    test('accepts http addresses', () async {
      expect(await resolve('http://example.com/audio.mp3'), isNotNull);
    });

    test('ignores spaces around the address', () async {
      expect(
        await resolve('  https://example.com/a.mp3  '),
        Uri.parse('https://example.com/a.mp3'),
      );
    });

    test('rejects other schemes', () async {
      expect(await resolve('ftp://example.com/a.mp3'), isNull);
      expect(await resolve('file:///c:/musica/a.mp3'), isNull);
      expect(await resolve('javascript:alert(1)'), isNull);
    });

    test('rejects text that is not an address', () async {
      expect(await resolve(''), isNull);
      expect(await resolve('esto no es una direccion'), isNull);
      expect(await resolve('https:///sin-servidor'), isNull);
    });
  });
}