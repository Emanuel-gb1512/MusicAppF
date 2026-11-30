import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/youtube_ids.dart';

void main() {
  const id = 'dQw4w9WgXcQ';

  test('acepta un ID suelto', () {
    expect(parseVideoId(id), id);
  });

  test('recorta espacios', () {
    expect(parseVideoId('  $id  '), id);
  });

  test('watch con parametros extra', () {
    expect(parseVideoId('https://www.youtube.com/watch?v=$id&t=30s'), id);
  });

  test('youtu.be', () {
    expect(parseVideoId('https://youtu.be/$id?si=abc'), id);
  });

  test('shorts y embed', () {
    expect(parseVideoId('https://www.youtube.com/shorts/$id'), id);
    expect(parseVideoId('https://www.youtube.com/embed/$id'), id);
  });

  test('music.youtube.com', () {
    expect(parseVideoId('https://music.youtube.com/watch?v=$id'), id);
  });

  test('texto invalido devuelve null', () {
    expect(parseVideoId('hola mundo'), isNull);
    expect(parseVideoId('https://www.youtube.com/watch?v=corto'), isNull);
  });

  test('otro dominio devuelve null', () {
    expect(parseVideoId('https://example.com/watch?v=$id'), isNull);
  });

  test('vacio devuelve null', () {
    expect(parseVideoId('   '), isNull);
  });
}