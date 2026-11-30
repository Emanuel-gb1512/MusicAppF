
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:music_app/features/player/application/player_providers.dart';
import 'package:music_app/features/player/data/youtube_embedded_player.dart';
import 'package:music_app/features/player/domain/embedded_video_player.dart';
import 'package:music_app/features/player/domain/embedded_playback_controller.dart';


final embeddedPlaybackProvider =
    Provider<EmbeddedPlaybackController>((ref) {
  final handler = ref.watch(audioHandlerProvider);

  final EmbeddedVideoPlayer player =
      YoutubeEmbeddedPlayer();

  final controller = EmbeddedPlaybackController(
    player: player,
    onWillPlay: () {
      handler.pause();
    },
  );

  final sub = handler.playbackState.listen((state) {
    if (state.playing) {
      controller.pause();
    }
  });

  ref.onDispose(() {
    sub.cancel();
    controller.dispose();
  });

  return controller;
});
