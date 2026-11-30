import 'package:audio_service/audio_service.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/tonyx_audio_handler.dart';

/// El motor de audio. Se crea en main.dart y se entrega aquí con `overrideWithValue`.
final audioHandlerProvider = Provider<TonyxAudioHandler>(
  (ref) => throw UnimplementedError('audioHandlerProvider se define en main.dart'),
);

/// La canción que suena (o null si no hay ninguna).
final mediaItemProvider = StreamProvider<MediaItem?>(
  (ref) => ref.watch(audioHandlerProvider).mediaItem,
);

/// Estado de la reproducción: sonando o en pausa, cargando, modo aleatorio y repetición.
final playbackStateProvider = StreamProvider<PlaybackState>(
  (ref) => ref.watch(audioHandlerProvider).playbackState,
);

/// Posición actual de la canción.
final positionProvider = StreamProvider<Duration>(
  (ref) => ref.watch(audioHandlerProvider).positionStream,
);

/// Duración de la canción actual, si se conoce.
final durationProvider = StreamProvider<Duration?>(
  (ref) => ref.watch(audioHandlerProvider).durationStream,
);

/// La cola de reproducción.
final queueProvider = StreamProvider<List<MediaItem>>(
  (ref) => ref.watch(audioHandlerProvider).queue,
);

/// Colores sacados de la portada. Devuelve null si no hay portada o no se pudo leer;
/// entonces la pantalla usa el tema base. Nunca lanza errores.
final coverSchemeProvider = FutureProvider.family<ColorScheme?, String?>((ref, url) async {
  if (url == null || url.isEmpty) return null;

  try {
    return await ColorScheme.fromImageProvider(
      provider: NetworkImage(url),
      brightness: Brightness.dark,
    );
  } catch (_) {
    return null;
  }
});

/// ¿Se muestra la portada como un disco de vinilo giratorio?
/// Vive en memoria; se guardará con la configuración en la Fase 8.
final vinylModeProvider = NotifierProvider<VinylModeNotifier, bool>(VinylModeNotifier.new);

class VinylModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Favoritos PROVISIONALES: solo viven mientras la app está abierta.
/// En la Fase 9 se conectan con /api/favorites del servidor.
final localFavoritesProvider =
    NotifierProvider<LocalFavoritesNotifier, Set<String>>(LocalFavoritesNotifier.new);

class LocalFavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void toggle(String id) {
    state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
  }
}