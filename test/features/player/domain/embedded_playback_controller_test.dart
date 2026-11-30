import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/embedded_playback_controller.dart';
import 'package:music_app/features/player/domain/embedded_video_player.dart';

class FakeEmbeddedPlayer extends EmbeddedVideoPlayer {
  final StreamController<EmbeddedPhase> _controller =
      StreamController<EmbeddedPhase>.broadcast(sync: true);
  final List<String> loaded = [];
  int plays = 0;
  int pauses = 0;
  bool disposed = false;

  @override
  Stream<EmbeddedPhase> get phases => _controller.stream;

  @override
  Future<void> load(String videoId) async => loaded.add(videoId);

  @override
  void play() => plays++;

  @override
  void pause() => pauses++;

  @override
  Widget buildView(BuildContext context) => const SizedBox();

  @override
  void dispose() {
    disposed = true;
    _controller.close();
  }

  void emit(EmbeddedPhase phase) => _controller.add(phase);
}

const _a = EmbeddedItem(videoId: 'aaaaaaaaaaa', title: 'A');
const _b = EmbeddedItem(videoId: 'bbbbbbbbbbb', title: 'B');

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeEmbeddedPlayer fake;
  late int willPlay;
  late EmbeddedPlaybackController c;

  setUp(() {
    fake = FakeEmbeddedPlayer();
    willPlay = 0;
    c = EmbeddedPlaybackController(player: fake, onWillPlay: () => willPlay++);
  });

  test('sin reproductor no hay soporte y no falla', () async {
    final sin = EmbeddedPlaybackController();
    sin.add(_a);
    await sin.playAt(0);
    sin.togglePlayPause();
    sin.pause();
    expect(sin.supported, isFalse);
    expect(sin.items.length, 1);
    expect(sin.current, isNull);
  });

  test('playAt carga el video y marca el actual', () async {
    c.add(_a);
    c.add(_b);
    await c.playAt(1);
    expect(fake.loaded, ['bbbbbbbbbbb']);
    expect(c.current, _b);
    expect(c.currentIndex, 1);
    expect(c.phase, EmbeddedPhase.loading);
  });

  test('playAt avisa con onWillPlay', () async {
    c.add(_a);
    await c.playAt(0);
    expect(willPlay, 1);
  });

  test('al terminar un video pasa al siguiente', () async {
    c.add(_a);
    c.add(_b);
    await c.playAt(0);
    fake.emit(EmbeddedPhase.ended);
    await _settle();
    expect(fake.loaded, ['aaaaaaaaaaa', 'bbbbbbbbbbb']);
    expect(c.currentIndex, 1);
  });

  test('al terminar el ultimo no carga mas', () async {
    c.add(_a);
    await c.playAt(0);
    fake.emit(EmbeddedPhase.ended);
    await _settle();
    expect(fake.loaded.length, 1);
    expect(c.phase, EmbeddedPhase.ended);
  });

  test('anterior en el primero y siguiente en el ultimo no hacen nada',
      () async {
    c.add(_a);
    c.add(_b);
    await c.playAt(0);
    await c.previous();
    expect(fake.loaded.length, 1);
    await c.playAt(1);
    await c.next();
    expect(fake.loaded.length, 2);
  });

  test('alternar mientras suena pausa', () async {
    c.add(_a);
    await c.playAt(0);
    fake.emit(EmbeddedPhase.playing);
    c.togglePlayPause();
    expect(fake.pauses, 1);
  });

  test('alternar en pausa reanuda y avisa', () async {
    c.add(_a);
    await c.playAt(0);
    fake.emit(EmbeddedPhase.paused);
    c.togglePlayPause();
    expect(fake.plays, 1);
    expect(willPlay, 2);
  });

  test('alternar al terminar el ultimo reinicia el video', () async {
    c.add(_a);
    await c.playAt(0);
    fake.emit(EmbeddedPhase.ended);
    c.togglePlayPause();
    await _settle();
    expect(fake.loaded, ['aaaaaaaaaaa', 'aaaaaaaaaaa']);
  });

  test('pause solo actua si hay un video actual', () async {
    c.pause();
    expect(fake.pauses, 0);
    c.add(_a);
    await c.playAt(0);
    c.pause();
    expect(fake.pauses, 1);
  });

  test('dispose libera el reproductor', () {
    c.dispose();
    expect(fake.disposed, isTrue);
  });
}