import 'dart:math';

import 'playable_track.dart';

/// Qué pasa cuando termina una canción.
enum RepeatMode {
  /// Al terminar la última, se detiene.
  off,

  /// Repite la canción actual.
  one,

  /// Al terminar la última, vuelve a la primera.
  all,
}

/// Una posición de la cola. La misma canción puede estar dos veces,
/// y cada una es una entrada distinta.
class QueueEntry {
  const QueueEntry(this.id, this.track);

  final int id;
  final PlayableTrack track;
}

/// La cola de reproducción: qué suena ahora, qué sigue y en qué orden.
///
/// Es lógica pura, sin audio: el motor de audio solo le pregunta cuál es la
/// canción actual y le pide pasar a la siguiente o a la anterior.
class PlaybackQueue {
  PlaybackQueue({Random? random}) : _random = random ?? Random();

  final Random _random;
  final List<QueueEntry> _entries = [];

  // Orden de reproducción cuando el aleatorio está activo (ids de entradas).
  List<int> _shuffleOrder = [];
  int? _currentId;
  int _nextId = 1;
  bool _shuffle = false;
  RepeatMode _repeat = RepeatMode.off;

  /// Las entradas en el orden original de la cola.
  List<QueueEntry> get entries => List.unmodifiable(_entries);

  /// Las canciones en el orden original de la cola.
  List<PlayableTrack> get tracks =>
      _entries.map((e) => e.track).toList(growable: false);

  /// Las entradas en el orden en que sonarán (distinto del original con aleatorio).
  List<QueueEntry> get playOrder =>
      _playOrderIds.map(_byId).toList(growable: false);

  int get length => _entries.length;
  bool get isEmpty => _entries.isEmpty;
  bool get shuffleEnabled => _shuffle;
  RepeatMode get repeatMode => _repeat;

  QueueEntry? get currentEntry {
    final id = _currentId;
    return id == null ? null : _byId(id);
  }

  PlayableTrack? get current => currentEntry?.track;

  /// Posición de la canción actual en el orden original de la cola.
  int? get currentIndex {
    final id = _currentId;
    if (id == null) return null;
    final index = _entries.indexWhere((e) => e.id == id);
    return index < 0 ? null : index;
  }

  bool get hasNext {
    final order = _playOrderIds;
    final position = _orderPosition;
    if (position < 0) return false;
    return position + 1 < order.length ||
        (_repeat == RepeatMode.all && order.isNotEmpty);
  }

  bool get hasPrevious {
    final order = _playOrderIds;
    final position = _orderPosition;
    if (position < 0) return false;
    return position > 0 || (_repeat == RepeatMode.all && order.isNotEmpty);
  }

  /// Reemplaza la cola y deja como actual la canción [startIndex].
  /// Un índice fuera de rango se ajusta al límite más cercano.
  PlayableTrack? setQueue(List<PlayableTrack> tracks, {int startIndex = 0}) {
    _entries
      ..clear()
      ..addAll(tracks.map(_newEntry));

    if (_entries.isEmpty) {
      _currentId = null;
      _shuffleOrder = [];
      return null;
    }

    final start = min(max(startIndex, 0), _entries.length - 1);
    _currentId = _entries[start].id;

    if (_shuffle) _rebuildShuffle();

    return current;
  }

  /// Pasa a la siguiente canción (el botón "siguiente").
  /// Con "repetir una" avanza igualmente. Devuelve null si no hay más.
  PlayableTrack? next() {
    final order = _playOrderIds;
    final position = _orderPosition;
    if (position < 0) return null;

    if (position + 1 < order.length) {
      _currentId = order[position + 1];
      return current;
    }

    if (_repeat == RepeatMode.all) {
      _currentId = order.first;
      return current;
    }

    return null;
  }

  /// Pasa a la canción anterior (el botón "anterior").
  /// Devuelve null si no hay anterior.
  PlayableTrack? previous() {
    final order = _playOrderIds;
    final position = _orderPosition;
    if (position < 0) return null;

    if (position > 0) {
      _currentId = order[position - 1];
      return current;
    }

    if (_repeat == RepeatMode.all) {
      _currentId = order.last;
      return current;
    }

    return null;
  }

  /// Qué reproducir cuando una canción TERMINA sola.
  /// Con "repetir una" devuelve la misma; si no hay más, devuelve null (se detiene).
  PlayableTrack? onTrackCompleted() {
    if (_repeat == RepeatMode.one) return current;
    return next();
  }

  /// Salta a la canción [index] del orden original de la cola.
  PlayableTrack jumpTo(int index) {
    RangeError.checkValidIndex(index, _entries);
    _currentId = _entries[index].id;
    return _entries[index].track;
  }

  /// Añade al final de la cola. Si la cola estaba vacía, pasa a ser la actual.
  QueueEntry addToEnd(PlayableTrack track) {
    final entry = _newEntry(track);

    _entries.add(entry);
    if (_shuffle) _shuffleOrder.add(entry.id);
    _currentId ??= entry.id;

    return entry;
  }

  /// Inserta justo después de la canción actual ("reproducir a continuación").
  /// Si la cola estaba vacía, pasa a ser la actual.
  QueueEntry playNext(PlayableTrack track) {
    final entry = _newEntry(track);
    final index = currentIndex;

    if (index == null) {
      _entries.add(entry);
      if (_shuffle) _shuffleOrder.add(entry.id);
      _currentId = entry.id;
      return entry;
    }

    _entries.insert(index + 1, entry);

    if (_shuffle) {
      final position = _shuffleOrder.indexOf(_currentId!);
      _shuffleOrder.insert(position + 1, entry.id);
    }

    return entry;
  }

  /// Quita la entrada [index] (orden original). Si era la actual, pasa a la que
  /// sonaría después o, si era la última, a la anterior.
  void removeAt(int index) {
    RangeError.checkValidIndex(index, _entries);

    final removed = _entries[index];
    int? replacement;

    if (removed.id == _currentId) {
      final order = _playOrderIds;
      final position = order.indexOf(removed.id);

      if (position + 1 < order.length) {
        replacement = order[position + 1];
      } else if (position - 1 >= 0) {
        replacement = order[position - 1];
      }
    }

    final wasCurrent = removed.id == _currentId;

    _entries.removeAt(index);
    _shuffleOrder.remove(removed.id);

    if (wasCurrent) _currentId = replacement;
  }

  /// Mueve una entrada: sale de [from] y queda en la posición final [to].
  /// La canción actual no cambia.
  void move(int from, int to) {
    RangeError.checkValidIndex(from, _entries);
    RangeError.checkValidIndex(to, _entries);

    final entry = _entries.removeAt(from);
    _entries.insert(to, entry);
  }

  void clear() {
    _entries.clear();
    _shuffleOrder = [];
    _currentId = null;
  }

  /// Activa o apaga el aleatorio. La canción actual se conserva.
  void setShuffle(bool enabled) {
    if (enabled == _shuffle) return;

    _shuffle = enabled;

    if (enabled) {
      _rebuildShuffle();
    } else {
      _shuffleOrder = [];
    }
  }

  void setRepeatMode(RepeatMode mode) => _repeat = mode;

  // --- Interno ---

  QueueEntry _newEntry(PlayableTrack track) => QueueEntry(_nextId++, track);

  QueueEntry _byId(int id) => _entries.firstWhere((e) => e.id == id);

  List<int> get _playOrderIds =>
      _shuffle ? _shuffleOrder : _entries.map((e) => e.id).toList();

  int get _orderPosition {
    final id = _currentId;
    if (id == null) return -1;
    return _playOrderIds.indexOf(id);
  }

  /// La canción actual va primero y el resto se mezcla.
  void _rebuildShuffle() {
    final current = _currentId;

    final others = _entries
        .where((e) => e.id != current)
        .map((e) => e.id)
        .toList()
      ..shuffle(_random);

    _shuffleOrder = [if (current != null) current, ...others];
  }
}