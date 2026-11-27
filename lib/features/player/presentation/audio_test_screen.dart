import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/playback_queue.dart' as playback;
import '../data/playback_mapping.dart';
import '../data/tonyx_audio_handler.dart';
import '../domain/playable_track.dart';

/// Pantalla PROVISIONAL para probar el motor de audio en un dispositivo.
/// Se pegan direcciones de audio, se arma una cola y se comprueban el segundo plano,
/// la notificación y los botones. La pantalla del reproductor real llega en la 6.3.
class AudioTestScreen extends StatefulWidget {
  const AudioTestScreen({super.key, required this.handler});

  final TonyxAudioHandler handler;

  @override
  State<AudioTestScreen> createState() => _AudioTestScreenState();
}

class _AudioTestScreenState extends State<AudioTestScreen> {
  final _urlController = TextEditingController();
  final _titleController = TextEditingController();
  StreamSubscription<String>? _errorSubscription;
  int _counter = 0;
  double? _dragValue;

  TonyxAudioHandler get handler => widget.handler;

  @override
  void initState() {
    super.initState();

    _errorSubscription = handler.errors.listen((message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    });

    _askForNotificationPermission();
  }

  @override
  void dispose() {
    _errorSubscription?.cancel();
    _urlController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  /// En Android 13 o superior, la notificación necesita este permiso.
  Future<void> _askForNotificationPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await Permission.notification.request();
  }

  Future<void> _addToQueue() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    _counter++;
    final title = _titleController.text.trim();

    _urlController.clear();
    _titleController.clear();

    await handler.addToQueue(
      PlayableTrack(
        catalogId: _counter,
        title: title.isEmpty ? 'Pista $_counter' : title,
        provider: 'manual',
        externalId: url,
      ),
    );
  }

  String _format(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Probador de audio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Dirección del audio (https://...)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Título (opcional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _addToQueue,
            icon: const Icon(Icons.playlist_add),
            label: const Text('Añadir a la cola'),
          ),
          const SizedBox(height: 24),
          _buildTitle(),
          _buildSeekBar(),
          _buildTransport(),
          _buildModes(),
          const Divider(height: 32),
          const Text('Cola', style: TextStyle(fontWeight: FontWeight.bold)),
          _buildQueue(),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return StreamBuilder<MediaItem?>(
      stream: handler.mediaItem,
      builder: (context, snapshot) {
        final item = snapshot.data;

        return Column(
          children: [
            Text(
              item?.title ?? 'Nada sonando',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (item?.artist != null) Text(item!.artist!),
          ],
        );
      },
    );
  }

  Widget _buildSeekBar() {
    return StreamBuilder<Duration?>(
      stream: handler.durationStream,
      builder: (context, durationSnapshot) {
        final duration = durationSnapshot.data;

        return StreamBuilder<Duration>(
          stream: handler.positionStream,
          builder: (context, positionSnapshot) {
            final position = positionSnapshot.data ?? Duration.zero;
            final max = (duration?.inMilliseconds ?? 0).toDouble();
            final value = (_dragValue ?? position.inMilliseconds.toDouble())
                .clamp(0.0, max > 0 ? max : 1.0);

            return Column(
              children: [
                Slider(
                  value: value,
                  max: max > 0 ? max : 1.0,
                  onChanged: max > 0
                      ? (v) => setState(() => _dragValue = v)
                      : null,
                  onChangeEnd: (v) {
                    setState(() => _dragValue = null);
                    handler.seek(Duration(milliseconds: v.round()));
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_format(Duration(milliseconds: value.round()))),
                    Text(duration == null ? '--:--' : _format(duration)),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTransport() {
    return StreamBuilder<PlaybackState>(
      stream: handler.playbackState,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final playing = state?.playing ?? false;
        final processing = state?.processingState;
        final loading =
            processing == AudioProcessingState.loading ||
            processing == AudioProcessingState.buffering;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              iconSize: 40,
              onPressed: handler.skipToPrevious,
              icon: const Icon(Icons.skip_previous),
            ),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(),
                ),
              )
            else
              IconButton(
                iconSize: 56,
                onPressed: playing ? handler.pause : handler.play,
                icon: Icon(playing ? Icons.pause_circle : Icons.play_circle),
              ),
            IconButton(
              iconSize: 40,
              onPressed: handler.skipToNext,
              icon: const Icon(Icons.skip_next),
            ),
            IconButton(
              iconSize: 32,
              onPressed: handler.stop,
              icon: const Icon(Icons.stop),
            ),
          ],
        );
      },
    );
  }

  Widget _buildModes() {
    return StreamBuilder<PlaybackState>(
      stream: handler.playbackState,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final shuffle = state?.shuffleMode == AudioServiceShuffleMode.all;
        final repeat = repeatModeFromService(
          state?.repeatMode ?? AudioServiceRepeatMode.none,
        );

        final repeatLabel = switch (repeat) {
          playback.RepeatMode.off => 'Repetir: apagado',
          playback.RepeatMode.all => 'Repetir: todas',
          playback.RepeatMode.one => 'Repetir: una',
        };

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            FilterChip(
              label: const Text('Aleatorio'),
              selected: shuffle,
              onSelected: (value) => handler.setShuffleMode(
                value
                    ? AudioServiceShuffleMode.all
                    : AudioServiceShuffleMode.none,
              ),
            ),
            ActionChip(
              label: Text(repeatLabel),
              onPressed: () => handler.setRepeatMode(
                repeatModeToService(cycleRepeatMode(repeat)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQueue() {
    return StreamBuilder<List<MediaItem>>(
      stream: handler.queue,
      builder: (context, queueSnapshot) {
        final items = queueSnapshot.data ?? const <MediaItem>[];

        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('La cola está vacía. Añade una dirección de audio.'),
          );
        }

        return StreamBuilder<PlaybackState>(
          stream: handler.playbackState,
          builder: (context, stateSnapshot) {
            final currentIndex = stateSnapshot.data?.queueIndex;

            return Column(
              children: [
                for (var i = 0; i < items.length; i++)
                  ListTile(
                    dense: true,
                    selected: i == currentIndex,
                    leading: Icon(
                      i == currentIndex ? Icons.graphic_eq : Icons.music_note,
                    ),
                    title: Text(items[i].title),
                    onTap: () => handler.skipToQueueItem(i),
                    trailing: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => handler.removeFromQueue(i),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
