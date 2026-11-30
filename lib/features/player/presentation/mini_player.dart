// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/player_providers.dart';
import '../domain/player_gestures.dart';
import '../domain/time_format.dart';
import 'full_player_screen.dart';
import 'widgets/cover_art.dart';

/// El mini reproductor: una barra con la canción actual que vive sobre la navegación.
/// Se pulsa o se desliza hacia arriba para abrir el reproductor grande, y se desliza hacia
/// los lados para cambiar de canción. Si no hay nada cargado, no ocupa espacio.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(mediaItemProvider).value;

    if (item == null) return const SizedBox.shrink();

    final playing = ref.watch(playbackStateProvider).value?.playing ?? false;
    final position = ref.watch(positionProvider).value ?? Duration.zero;
    final duration = ref.watch(durationProvider).value ?? item.duration;

    void open() => Navigator.of(context).push(FullPlayerScreen.route());

    return Material(
      color: const Color(0xFF121212),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open,
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) < -swipeVelocityThreshold) open();
        },
        onHorizontalDragEnd: (details) {
          final handler = ref.read(audioHandlerProvider);

          switch (swipeActionFor(details.primaryVelocity ?? 0)) {
            case SwipeAction.next:
              handler.skipToNext();
            case SwipeAction.previous:
              handler.skipToPrevious();
            case SwipeAction.none:
              break;
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: progressFraction(position, duration),
              minHeight: 2,
              backgroundColor: Colors.white12,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: CoverArt(
                      url: item.artUri?.toString(),
                      borderRadius: 6,
                      iconSize: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (item.artist != null)
                          Text(
                            item.artist!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: playing ? 'Pausar' : 'Reproducir',
                    onPressed: () {
                      final handler = ref.read(audioHandlerProvider);
                      playing ? handler.pause() : handler.play();
                    },
                    icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                  ),
                  IconButton(
                    tooltip: 'Siguiente',
                    onPressed: () => ref.read(audioHandlerProvider).skipToNext(),
                    icon: const Icon(Icons.skip_next),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}