import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/embedded_player.dart';
import 'package:music_app/features/player/domain/embedded_playback_coordinator.dart';

class FakeEmbeddedPlayer implements EmbeddedVideoPlayer {
  final _controller = StreamController<EmbeddedPlayerStatus>.broadcast(sync: true);
  EmbeddedPlayerStatus _status = EmbeddedPlayerStatus.idle;
  String? _videoId;
  final calls = <String>[];

  void emit(EmbeddedPlayerStatus s) {
    _status = s;
    _controller.add(s);
  }

  @override
  Stream<EmbeddedPlayerStatus> get statusStream => _controller.stream;
  @override
  EmbeddedPlayerStatus get status => _status;
  @override
  String? get videoId => _videoId;
  @override
  void load(String videoId, {bool autoPlay = true}) {
    _videoId = videoId;
    calls.add('load:$videoId');
    emit(EmbeddedPlayerStatus.loading);
  }

  @override
  void play() => calls.add('play');
  @override
  void pause() => calls.add('pause');
  @override
  void stop() => calls.add('stop');
  @override
  void dispose() => _controller.close();
  @override
  Widget buildView(BuildContext context) => const SizedBox.shrink();
}

void main() {
  late FakeEmbeddedPlayer player;
  late int endedCount;
  late EmbeddedPlaybackCoordinator coordinator;

  setUp(() {
    player = FakeEmbeddedPlayer();
    endedCount = 0;
    coordinator = EmbeddedPlaybackCoordinator(
      player: player,
      onEnded: () => endedCount++,
    );
  });

  tearDown(() => coordinator.dispose());

  test('start carga el video', () {
    coordinator.start('abc');
    expect(player.calls, ['load:abc']);
  });

  test('avisa una sola vez al terminar', () {
    coordinator.start('abc');
    player.emit(EmbeddedPlayerStatus.playing);
    player.emit(EmbeddedPlayerStatus.ended);
    player.emit(EmbeddedPlayerStatus.ended);
    expect(endedCount, 1);
  });

  test('avisa otra vez tras cargar otro video', () {
    coordinator.start('a');
    player.emit(EmbeddedPlayerStatus.ended);
    coordinator.start('b');
    player.emit(EmbeddedPlayerStatus.playing);
    player.emit(EmbeddedPlayerStatus.ended);
    expect(endedCount, 2);
  });

  test('pausa en segundo plano solo si estaba sonando', () {
    coordinator.start('a');
    coordinator.handleLifecycle(AppLifecycleState.paused);
    expect(player.calls.contains('pause'), isFalse);

    player.emit(EmbeddedPlayerStatus.playing);
    coordinator.handleLifecycle(AppLifecycleState.inactive);
    expect(player.calls.contains('pause'), isTrue);
  });

  test('no pausa al volver a primer plano', () {
    player.emit(EmbeddedPlayerStatus.playing);
    coordinator.handleLifecycle(AppLifecycleState.resumed);
    expect(player.calls.contains('pause'), isFalse);
  });
}