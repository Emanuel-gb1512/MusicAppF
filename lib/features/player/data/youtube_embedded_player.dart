
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:youtube_player/youtube_player.dart';

import '../domain/embedded_player.dart';

/// Adaptador delgado al paquete youtube_player.
class YoutubeEmbeddedPlayer implements EmbeddedVideoPlayer {
  YoutubePlayerController? _controller;

  final _statusController =
      StreamController<EmbeddedPlayerStatus>.broadcast();

  EmbeddedPlayerStatus _current = EmbeddedPlayerStatus.idle;

  Timer? _poll;
  String? _videoId;
  bool _armed = false;

  @override
  Stream<EmbeddedPlayerStatus> get statusStream =>
      _statusController.stream;

  @override
  EmbeddedPlayerStatus get status => _current;

  @override
  String? get videoId => _videoId;

  @override
  void load(String videoId, {bool autoPlay = true}) {
    _videoId = videoId;
    _armed = false;

    final c = _controller;

    if (c == null) {
  _controller = YoutubePlayerController(
    params: const YoutubePlayerParams(),
  );

  if (autoPlay) {
    _controller!.loadVideoById(videoId: videoId);
  } else {
    _controller!.cueVideoById(videoId: videoId);
  }
  } else if (autoPlay) {
    c.loadVideoById(videoId: videoId);
  } else {
    c.cueVideoById(videoId: videoId);
  }

    _emit(EmbeddedPlayerStatus.loading);

    _poll ??= Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _tick(),
    );
  }

  void _tick() {
    final c = _controller;
    if (c == null) return;

    final s = c.playerState;

    if (s != PlayerState.ended) {
      _armed = true;
    }

    EmbeddedPlayerStatus? mapped;

    if (s == PlayerState.ended) {
      mapped = EmbeddedPlayerStatus.ended;
    } else if (s == PlayerState.playing) {
      mapped = EmbeddedPlayerStatus.playing;
    } else if (s == PlayerState.paused) {
      mapped = EmbeddedPlayerStatus.paused;
    }

    if (mapped == null) return;

    if (mapped == EmbeddedPlayerStatus.ended && !_armed) {
      return;
    }

    _emit(mapped);
  }

  void _emit(EmbeddedPlayerStatus s) {
    if (s == _current) return;

    _current = s;

    if (!_statusController.isClosed) {
      _statusController.add(s);
    }
  }

  @override
  void play() {
    _controller?.playVideo();
  }

  @override
  void pause() {
    _controller?.pauseVideo();
  }

  @override
  void stop() {
    _controller?.stopVideo();
    _emit(EmbeddedPlayerStatus.idle);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _poll = null;

    _controller?.close();
    _controller = null;

    _statusController.close();
  }

  @override
  Widget buildView(BuildContext context) {
    final c = _controller;

    if (c == null) {
      return const SizedBox.shrink();
    }

    return YoutubePlayer(controller: c);
  }
}

