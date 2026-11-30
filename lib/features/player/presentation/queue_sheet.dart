import 'package:audio_service/audio_service.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/player_providers.dart';
import '../domain/queue_keys.dart';
import 'widgets/cover_art.dart';

/// La cola de reproducción en una hoja inferior: tocar salta a esa canción,
/// arrastrar el asa reordena y la X la quita.
class QueueSheet extends ConsumerWidget {
  const QueueSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: const Color(0xFF121212),
        builder: (context) => const QueueSheet(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(queueProvider).value ?? const <MediaItem>[];
    final currentIndex = ref.watch(playbackStateProvider).value?.queueIndex;
    final keys = queueItemKeys(items.map((item) => item.id).toList());

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Text(
                  'Cola (${items.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('La cola está vacía.'))
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: items.length,
                    onReorderItem: (oldIndex, newIndex) {
                      // Flutter entrega la posición ANTES de quitar el elemento: se ajusta.
                      final target = newIndex > oldIndex ? newIndex - 1 : newIndex;
                      ref.read(audioHandlerProvider).moveInQueue(oldIndex, target);
                    },
                    itemBuilder: (context, index) {
                      final item = items[index];

                      return ListTile(
                        key: ValueKey(keys[index]),
                        selected: index == currentIndex,
                        leading: SizedBox(
                          width: 44,
                          height: 44,
                          child: CoverArt(
                            url: item.artUri?.toString(),
                            borderRadius: 6,
                            iconSize: 20,
                          ),
                        ),
                        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: item.artist == null
                            ? null
                            : Text(item.artist!, maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () => ref.read(audioHandlerProvider).skipToQueueItem(index),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Quitar de la cola',
                              icon: const Icon(Icons.close),
                              onPressed: () =>
                                  ref.read(audioHandlerProvider).removeFromQueue(index),
                            ),
                            ReorderableDragStartListener(
                              index: index,
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(Icons.drag_handle),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}