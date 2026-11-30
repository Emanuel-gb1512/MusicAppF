import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/player_providers.dart';
import '../data/playback_mapping.dart';
import '../domain/player_gestures.dart';
import '../domain/playback_queue.dart';
import '../domain/time_format.dart';
import 'queue_sheet.dart';
import 'widgets/cover_art.dart';
import 'widgets/vinyl_disc.dart';

/// La pantalla grande del reproductor. Sube desde abajo y se cierra arrastrando hacia abajo.
class FullPlayerScreen extends ConsumerWidget {
  const FullPlayerScreen({super.key});

  static Route<void> route() => PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (context, animation, secondaryAnimation) => const FullPlayerScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final slide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeOutCubic));

          return SlideTransition(position: animation.drive(slide), child: child);
        },
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(mediaItemProvider).value;
    final baseTheme = Theme.of(context);

    if (item == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.keyboard_arrow_down),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        body: const Center(child: Text('No hay nada sonando.')),
      );
    }

    final coverUrl = item.artUri?.toString();
    final scheme = ref.watch(coverSchemeProvider(coverUrl)).value ?? baseTheme.colorScheme;
    final playing = ref.watch(playbackStateProvider).value?.playing ?? false;
    final vinyl = ref.watch(vinylModeProvider);
    final isFavorite = ref.watch(localFavoritesProvider).contains(item.id);

    return Theme(
      data: baseTheme.copyWith(colorScheme: scheme),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragEnd: (details) {
            if (isCloseSwipe(details.primaryVelocity ?? 0)) {
              Navigator.of(context).maybePop();
            }
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [scheme.primaryContainer.withValues(alpha: 0.65), Colors.black],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    _Header(vinyl: vinyl),
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final side = min(constraints.maxWidth, constraints.maxHeight);

                            return SizedBox(
                              width: side,
                              height: side,
                              child: _CoverGestures(
                                child: vinyl
                                    ? VinylDisc(coverUrl: coverUrl, spinning: playing)
                                    : CoverArt(url: coverUrl, borderRadius: 20, iconSize: 72),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _TitleBlock(item: item),
                    const SizedBox(height: 8),
                    const _SeekBar(),
                    const _TransportControls(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          tooltip: isFavorite ? 'Quitar de favoritos' : 'Añadir a favoritos',
                          onPressed: () =>
                              ref.read(localFavoritesProvider.notifier).toggle(item.id),
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? scheme.primary : null,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cola de reproducción',
                          onPressed: () => QueueSheet.show(context),
                          icon: const Icon(Icons.queue_music),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.vinyl});

  final bool vinyl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Cerrar',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.keyboard_arrow_down, size: 32),
        ),
        const Expanded(
          child: Text(
            'Reproduciendo',
            textAlign: TextAlign.center,
            style: TextStyle(letterSpacing: 1.5, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: vinyl ? 'Mostrar portada' : 'Mostrar disco de vinilo',
          onPressed: () => ref.read(vinylModeProvider.notifier).toggle(),
          icon: Icon(vinyl ? Icons.crop_square : Icons.album),
        ),
      ],
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.item});

  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Text(
          item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        if (item.artist != null)
          Text(
            item.artist!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium,
          ),
        if (item.album != null)
          Text(
            item.album!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall,
          ),
      ],
    );
  }
}

/// Gestos sobre la portada: deslizar a los lados cambia de canción y el doble toque en la
/// mitad izquierda o derecha retrocede o adelanta 10 segundos.
class _CoverGestures extends ConsumerStatefulWidget {
  const _CoverGestures({required this.child});

  final Widget child;

  @override
  ConsumerState<_CoverGestures> createState() => _CoverGesturesState();
}

class _CoverGesturesState extends ConsumerState<_CoverGestures> {
  double _tapX = 0;
  IconData? _feedback;
  Timer? _feedbackTimer;

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  void _showFeedback(IconData icon) {
    setState(() => _feedback = icon);

    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _feedback = null);
    });
  }

  void _onDoubleTap(double width) {
    final leftSide = _tapX < width / 2;
    final position = ref.read(positionProvider).value ?? Duration.zero;
    final duration = ref.read(durationProvider).value;

    ref.read(audioHandlerProvider).seek(
          doubleTapSeekTarget(leftSide: leftSide, position: position, duration: duration),
        );

    _showFeedback(leftSide ? Icons.replay_10 : Icons.forward_10);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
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
          onDoubleTapDown: (details) => _tapX = details.localPosition.dx,
          onDoubleTap: () => _onDoubleTap(width),
          child: Stack(
            alignment: Alignment.center,
            children: [
              widget.child,
              if (_feedback != null) Icon(_feedback, size: 72, color: Colors.white),
            ],
          ),
        );
      },
    );
  }
}

class _SeekBar extends ConsumerStatefulWidget {
  const _SeekBar();

  @override
  ConsumerState<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<_SeekBar> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final position = ref.watch(positionProvider).value ?? Duration.zero;
    final duration = ref.watch(durationProvider).value;

    final max = (duration?.inMilliseconds ?? 0).toDouble();
    final upper = max > 0 ? max : 1.0;
    final value = (_dragValue ?? position.inMilliseconds.toDouble()).clamp(0.0, upper).toDouble();

    return Column(
      children: [
        Slider(
          value: value,
          max: upper,
          onChanged: max > 0 ? (v) => setState(() => _dragValue = v) : null,
          onChangeEnd: (v) {
            setState(() => _dragValue = null);
            ref.read(audioHandlerProvider).seek(Duration(milliseconds: v.round()));
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatDuration(Duration(milliseconds: value.round()))),
              Text(duration == null ? '--:--' : formatDuration(duration)),
            ],
          ),
        ),
      ],
    );
  }
}

class _TransportControls extends ConsumerWidget {
  const _TransportControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playbackStateProvider).value;
    final handler = ref.read(audioHandlerProvider);

    final playing = state?.playing ?? false;
    final processing = state?.processingState;
    final loading = processing == AudioProcessingState.loading ||
        processing == AudioProcessingState.buffering;
    final shuffle = state?.shuffleMode == AudioServiceShuffleMode.all;
    final repeat = repeatModeFromService(state?.repeatMode ?? AudioServiceRepeatMode.none);
    final primary = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: 'Aleatorio',
          onPressed: () => handler.setShuffleMode(
            shuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all,
          ),
          icon: Icon(Icons.shuffle, color: shuffle ? primary : null),
        ),
        IconButton(
          tooltip: 'Anterior',
          iconSize: 40,
          onPressed: handler.skipToPrevious,
          icon: const Icon(Icons.skip_previous),
        ),
        SizedBox(
          width: 72,
          height: 72,
          child: loading
              ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())
              : IconButton.filled(
                  tooltip: playing ? 'Pausar' : 'Reproducir',
                  iconSize: 40,
                  onPressed: playing ? handler.pause : handler.play,
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                ),
        ),
        IconButton(
          tooltip: 'Siguiente',
          iconSize: 40,
          onPressed: handler.skipToNext,
          icon: const Icon(Icons.skip_next),
        ),
        IconButton(
          tooltip: 'Repetir',
          onPressed: () => handler.setRepeatMode(repeatModeToService(cycleRepeatMode(repeat))),
          icon: Icon(
            repeat == RepeatMode.one ? Icons.repeat_one : Icons.repeat,
            color: repeat == RepeatMode.off ? null : primary,
          ),
        ),
      ],
    );
  }
}