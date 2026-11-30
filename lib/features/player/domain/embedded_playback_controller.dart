import 'dart:async';

import 'package:flutter/foundation.dart';

import 'embedded_video_player.dart';

/// Cola y control del video incrustado. Logica pura: se prueba con un falso.
class EmbeddedPlaybackController extends ChangeNotifier {
  EmbeddedPlaybackController({
    EmbeddedVideoPlayer? player,
    VoidCallback? onWillPlay,
  })  : _player = player,
        _onWillPlay = onWillPlay {
    _sub = player?.phases.listen(_onPhase);
  }

  final EmbeddedVideoPlayer? _player;
  final VoidCallback? _onWillPlay;
  StreamSubscription<EmbeddedPhase>? _sub;

  final List<EmbeddedItem> _items = [];
  int _index = -1;
  EmbeddedPhase _phase = EmbeddedPhase.idle;
  bool _disposed = false;

  bool get supported => _player != null;
  EmbeddedVideoPlayer? get player => _player;
  List<EmbeddedItem> get items => List.unmodifiable(_items);
  int get currentIndex => _index;
  EmbeddedPhase get phase => _phase;
  EmbeddedItem? get current =>
      _index >= 0 && _index < _items.length ? _items[_index] : null;
  bool get hasNext => _index + 1 < _items.length;
  bool get hasPrevious => _index > 0;

  void add(EmbeddedItem item) {
    _items.add(item);
    notifyListeners();
  }

  Future<void> playAt(int index) async {
    final p = _player;
    if (p == null || index < 0 || index >= _items.length) return;
    _index = index;
    _phase = EmbeddedPhase.loading;
    _onWillPlay?.call();
    notifyListeners();
    await p.load(_items[index].videoId);
  }

  Future<void> next() async {
    if (hasNext) await playAt(_index + 1);
  }

  Future<void> previous() async {
    if (hasPrevious) await playAt(_index - 1);
  }

  void togglePlayPause() {
    final p = _player;
    if (p == null || _items.isEmpty) return;
    if (_index < 0 || (_phase == EmbeddedPhase.ended && !hasNext)) {
      unawaited(playAt(_index < 0 ? 0 : _index));
      return;
    }
    if (_phase == EmbeddedPhase.playing) {
      p.pause();
      return;
    }
    _onWillPlay?.call();
    p.play();
  }

  void pause() {
    final p = _player;
    if (p == null || current == null) return;
    p.pause();
  }

  void _onPhase(EmbeddedPhase phase) {
    if (_disposed) return;
    _phase = phase;
    notifyListeners();
    if (phase == EmbeddedPhase.ended && hasNext) {
      unawaited(next());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _player?.dispose();
    super.dispose();
  }
}