import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/youtube_embedded_player.dart';
import '../domain/embedded_player.dart';

final embeddedPlayerProvider = Provider<EmbeddedVideoPlayer>((ref) {
  final player = YoutubeEmbeddedPlayer();
  ref.onDispose(player.dispose);
  return player;
});