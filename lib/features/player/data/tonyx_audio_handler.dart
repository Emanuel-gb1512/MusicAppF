import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../domain/playable_track.dart';
import '../domain/playback_queue.dart';
import '../domain/stream_url_resolver.dart';
import 'playback_mapping.dart';

/// El motor de audio de TONYX.
///
/// Usa `just_audio` para sonar y `audio_service` para seguir sonando en segundo plano
/// y mostrar los controles en la notificación, la pantalla de bloqueo y los auriculares.
/// El orden de las canciones lo decide [PlaybackQueue]; el motor solo le pregunta
/// cuál es la actual y le pide pasar a la siguiente o a la anterior.
///
/// Solo reproduce canciones de tipo [PlaybackKind.directStream]. Las de YouTube
/// (reproductor incrustado) o de apps externas se saltan con un aviso.
class TonyxAudioHandler extends BaseAudioHandler with SeekHandler {
  TonyxAudioHandler({
  required StreamUrlResolver resolver,
  AudioPlayer? player,
})  : _resolver = resolver,
      _player = player ?? AudioPlayer() {
    // Cada cambio del reproductor se publica como estado para la notificación y la interfaz.
    _player.playbackEventStream.listen(
      (event) => playbackState.add(_transformEvent(event)),
      onError: (Object error, StackTrace stackTrace) =>
          _reportError('Error de reproducción.'),
    );

    // Al terminar una canción sola, se pasa a la siguiente.
    _player.processingStateStream
        .where((state) => state == ProcessingState.completed)
        .listen((_) => unawaited(_onTrackCompleted()));
  }

  final StreamUrlResolver _resolver;
  final AudioPlayer _player;
  final PlaybackQueue _queue = PlaybackQueue();
  final StreamController<String> _errors = StreamController<String>.broadcast();

  /// Avisos para mostrar al usuario (una canción que no se pudo cargar, por ejemplo).
  Stream<String> get errors => _errors.stream;

  /// Posición actual de reproducción, para la barra de progreso.
  Stream<Duration> get positionStream => _player.positionStream;

  /// Duración de la canción actual, si se conoce.
  Stream<Duration?> get durationStream => _player.durationStream;

  // --- Operaciones de la cola (las usa la interfaz) ---

  /// Reemplaza la cola y empieza por [startIndex].
  Future<void> loadQueue(
    List<PlayableTrack> tracks, {
    int startIndex = 0,
    bool autoPlay = true,
  }) async {
    _queue.setQueue(tracks, startIndex: startIndex);
    _publishQueue();

    if (_queue.isEmpty) {
      await _player.stop();
      return;
    }

    await _playCurrent(autoPlay: autoPlay);
  }

  /// Añade al final de la cola. Si estaba vacía, empieza a sonar.
  Future<void> addToQueue(PlayableTrack track) async {
    final wasEmpty = _queue.isEmpty;

    _queue.addToEnd(track);
    _publishQueue();

    if (wasEmpty) {
      await _playCurrent();
    } else {
      _emitState();
    }
  }

  /// Inserta justo después de la canción actual.
  Future<void> playAfterCurrent(PlayableTrack track) async {
    final wasEmpty = _queue.isEmpty;

    _queue.playNext(track);
    _publishQueue();

    if (wasEmpty) {
      await _playCurrent();
    } else {
      _emitState();
    }
  }

  /// Quita una canción de la cola. Si era la que sonaba, pasa a la siguiente.
  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= _queue.length) return;

    final wasCurrent = _queue.currentIndex == index;
    final wasPlaying = _player.playing;

    _queue.removeAt(index);
    _publishQueue();

    if (!wasCurrent) {
      _emitState();
      return;
    }

    if (_queue.current == null) {
      await _player.stop();
    } else {
      await _playCurrent(autoPlay: wasPlaying);
    }
  }

  /// Mueve una canción de la cola. La que suena sigue sonando.
  void moveInQueue(int from, int to) {
    if (from < 0 || from >= _queue.length || to < 0 || to >= _queue.length) {
      return;
    }

    _queue.move(from, to);
    _publishQueue();
    _emitState();
  }

  // --- Controles que también usan la notificación, la pantalla de bloqueo y los auriculares ---

  @override
  Future<void> play() async {
    if (_queue.isEmpty) return;

    // Si no hay nada cargado (por ejemplo, después de detener), se carga la canción actual.
    if (_player.processingState == ProcessingState.idle) {
      await _playCurrent();
      return;
    }

    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> skipToNext() async {
    if (_queue.next() == null) return;

    await _playCurrent();
  }

  @override
  Future<void> skipToPrevious() async {
    // Pasados unos segundos, "anterior" reinicia la canción. Si no hay anterior, también.
    if (previousShouldRestart(_player.position) || _queue.previous() == null) {
      await _player.seek(Duration.zero);
      return;
    }

    await _playCurrent();
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _queue.length) return;

    _queue.jumpTo(index);
    await _playCurrent();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    _queue.setRepeatMode(repeatModeFromService(repeatMode));
    _emitState();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    _queue.setShuffle(shuffleMode != AudioServiceShuffleMode.none);
    _emitState();
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _player.setSpeed(speed);
    _emitState();
  }

  // --- Interno ---

  /// Carga la canción actual de la cola. Si no se puede reproducir, prueba con las siguientes.
  /// Se intenta como máximo una vez por canción de la cola, así que nunca da vueltas sin fin.
  Future<void> _playCurrent({bool autoPlay = true}) async {
    for (var attempt = 0; attempt <= _queue.length; attempt++) {
      final track = _queue.current;
      if (track == null) break;

      mediaItem.add(_toMediaItem(track));
      _emitState();

      final failure = await _tryLoad(track);

      if (failure == null) {
        // No se espera: play() termina cuando la canción acaba o se pausa.
        if (autoPlay) unawaited(_player.play());
        return;
      }

      _reportError(failure);

      if (_queue.next() == null) break;
    }

    await _player.stop();
  }

  /// Intenta cargar la canción. Devuelve null si salió bien, o el motivo del fallo.
  Future<String?> _tryLoad(PlayableTrack track) async {
    if (track.kind != PlaybackKind.directStream) {
      return 'No se puede reproducir "${track.title}" con el motor de audio '
          '(${track.provider}).';
    }

    try {
      final uri = await _resolver.resolve(track);

      if (uri == null) {
        return 'No hay una dirección de audio válida para "${track.title}".';
      }

      await _player.setUrl(uri.toString());
      return null;
    } on PlayerInterruptedException {
      // Otra carga la reemplazó: esa se ocupa de reproducir.
      return null;
    } on PlayerException catch (error) {
      return 'No se pudo cargar "${track.title}": ${error.message}';
    }
  }

  Future<void> _onTrackCompleted() async {
    final before = _queue.currentEntry?.id;
    final next = _queue.onTrackCompleted();

    if (next == null) {
      // Fin de la cola: se queda en pausa al inicio, listo para volver a empezar.
      await _player.pause();
      await _player.seek(Duration.zero);
      return;
    }

    if (_queue.currentEntry?.id == before) {
      // "Repetir una": no hace falta cargarla otra vez.
      await _player.seek(Duration.zero);
      unawaited(_player.play());
      return;
    }

    await _playCurrent();
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: _processingState(),
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _queue.currentIndex,
      repeatMode: repeatModeToService(_queue.repeatMode),
      shuffleMode: _queue.shuffleEnabled
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
    );
  }

  AudioProcessingState _processingState() => switch (_player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      };

  /// Vuelve a publicar el estado con los datos actuales (modo, cola, velocidad...).
  void _emitState() => playbackState.add(_transformEvent(_player.playbackEvent));

  void _publishQueue() =>
      queue.add(_queue.tracks.map(_toMediaItem).toList(growable: false));

  MediaItem _toMediaItem(PlayableTrack track) => MediaItem(
        id: '${track.provider}:${track.externalId}',
        title: track.title,
        artist: track.artists.isEmpty ? null : track.artistLabel,
        album: track.album,
        duration: track.duration,
        artUri: _parseCover(track.coverUrl),
      );

  /// Solo se aceptan portadas con dirección http o https.
  Uri? _parseCover(String? value) {
    if (value == null || value.trim().isEmpty) return null;

    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.host.isEmpty) return null;

    return uri.scheme == 'http' || uri.scheme == 'https' ? uri : null;
  }

  void _reportError(String message) {
    if (!_errors.isClosed) _errors.add(message);
  }
}