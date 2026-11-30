// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/embedded_player.dart';
import '../../domain/embedded_playback_coordinator.dart';

/// Muestra el video de YouTube (siempre visible, como exige YouTube).
/// Pausa al pasar la app a segundo plano o al cerrarse la pantalla.
class EmbeddedVideoView extends StatefulWidget {
  const EmbeddedVideoView({
    super.key,
    required this.player,
    required this.videoId,
    required this.onEnded,
  });

  final EmbeddedVideoPlayer player;
  final String videoId;
  final VoidCallback onEnded;

  @override
  State<EmbeddedVideoView> createState() => _EmbeddedVideoViewState();
}

class _EmbeddedVideoViewState extends State<EmbeddedVideoView>
    with WidgetsBindingObserver {
  late final EmbeddedPlaybackCoordinator _coordinator;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _coordinator = EmbeddedPlaybackCoordinator(
      player: widget.player,
      onEnded: () => widget.onEnded(),
    );
    _coordinator.start(widget.videoId);
  }

  @override
  void didUpdateWidget(covariant EmbeddedVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoId != widget.videoId) {
      _coordinator.start(widget.videoId);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _coordinator.handleLifecycle(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _coordinator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: widget.player.buildView(context),
      ),
    );
  }
}