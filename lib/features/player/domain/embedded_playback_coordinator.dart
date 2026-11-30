import 'dart:async';

import 'package:flutter/widgets.dart';

import 'embedded_player.dart';

/// Reglas del video incrustado:
/// - Al terminar, avisa UNA sola vez (para pasar a la siguiente de la cola).
/// - Si la app deja de estar en primer plano, pausa el video.
class EmbeddedPlaybackCoordinator {
  EmbeddedPlaybackCoordinator({required this.player, required this.onEnded}) {
    _sub = player.statusStream.listen(_onStatus);
  }

  final EmbeddedVideoPlayer player;
  final void Function() onEnded;
  late final StreamSubscription<EmbeddedPlayerStatus> _sub;
  bool _endedNotified = false;

  void start(String videoId) {
    _endedNotified = false;
    player.load(videoId);
  }

  void pauseForBackground() {
    if (player.status == EmbeddedPlayerStatus.playing) {
      player.pause();
    }
  }

  void handleLifecycle(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      pauseForBackground();
    }
  }

  void _onStatus(EmbeddedPlayerStatus status) {
    if (status == EmbeddedPlayerStatus.ended) {
      if (!_endedNotified) {
        _endedNotified = true;
        onEnded();
      }
    } else if (status == EmbeddedPlayerStatus.loading ||
        status == EmbeddedPlayerStatus.playing) {
      _endedNotified = false;
    }
  }

  void dispose() {
    _sub.cancel();
    player.stop();
  }
}