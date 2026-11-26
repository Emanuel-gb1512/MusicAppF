import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/playable_track.dart';
import 'package:music_app/features/player/domain/playback_queue.dart';

PlayableTrack track(int n) => PlayableTrack(
      catalogId: n,
      title: 'Cancion $n',
      provider: 'jamendo',
      externalId: '$n',
    );

List<PlayableTrack> tracks(int count) =>
    List.generate(count, (i) => track(i + 1));

List<int> ids(PlaybackQueue queue) =>
    queue.tracks.map((t) => t.catalogId).toList();

void main() {
  group('PlaybackQueue', () {
    test('starts empty with no current track', () {
      final queue = PlaybackQueue();

      expect(queue.isEmpty, isTrue);
      expect(queue.current, isNull);
      expect(queue.currentIndex, isNull);
      expect(queue.hasNext, isFalse);
      expect(queue.hasPrevious, isFalse);
      expect(queue.next(), isNull);
      expect(queue.previous(), isNull);
    });

    test('setQueue starts at the requested index and clamps out of range values', () {
      final queue = PlaybackQueue();

      expect(queue.setQueue(tracks(4), startIndex: 2)?.catalogId, 3);
      expect(queue.currentIndex, 2);

      queue.setQueue(tracks(4), startIndex: 99);
      expect(queue.current?.catalogId, 4);

      queue.setQueue(tracks(4), startIndex: -5);
      expect(queue.current?.catalogId, 1);

      expect(queue.setQueue([]), isNull);
      expect(queue.current, isNull);
    });

    test('next and previous walk the queue and stop at the ends when repeat is off', () {
      final queue = PlaybackQueue()..setQueue(tracks(3));

      expect(queue.hasPrevious, isFalse);
      expect(queue.hasNext, isTrue);
      expect(queue.next()?.catalogId, 2);
      expect(queue.next()?.catalogId, 3);
      expect(queue.hasNext, isFalse);
      expect(queue.next(), isNull);
      expect(queue.current?.catalogId, 3);

      expect(queue.previous()?.catalogId, 2);
      expect(queue.previous()?.catalogId, 1);
      expect(queue.previous(), isNull);
      expect(queue.current?.catalogId, 1);
    });

    test('repeat all wraps around in both directions', () {
      final queue = PlaybackQueue()
        ..setQueue(tracks(3), startIndex: 2)
        ..setRepeatMode(RepeatMode.all);

      expect(queue.hasNext, isTrue);
      expect(queue.next()?.catalogId, 1);
      expect(queue.previous()?.catalogId, 3);
    });

    test('repeat one repeats on completion but not on a manual next', () {
      final queue = PlaybackQueue()
        ..setQueue(tracks(3), startIndex: 1)
        ..setRepeatMode(RepeatMode.one);

      expect(queue.onTrackCompleted()?.catalogId, 2);
      expect(queue.onTrackCompleted()?.catalogId, 2);
      expect(queue.next()?.catalogId, 3);
    });

    test('completion at the end of the queue stops playback', () {
      final queue = PlaybackQueue()..setQueue(tracks(2), startIndex: 1);

      expect(queue.onTrackCompleted(), isNull);
      expect(queue.current?.catalogId, 2);
    });

    test('shuffle keeps the current track first and plays every track exactly once', () {
      final queue = PlaybackQueue(random: Random(42))
        ..setQueue(tracks(6), startIndex: 2)
        ..setShuffle(true);

      final played = <int>[queue.current!.catalogId];
      while (queue.hasNext) {
        played.add(queue.next()!.catalogId);
      }

      expect(played.first, 3);
      expect(played.length, 6);
      expect(played.toSet(), {1, 2, 3, 4, 5, 6});
    });

    test('turning shuffle off keeps the current track and restores the original order', () {
      final queue = PlaybackQueue(random: Random(7))
        ..setQueue(tracks(6))
        ..setShuffle(true);

      queue.next();
      final index = queue.currentIndex!;

      queue.setShuffle(false);

      expect(queue.shuffleEnabled, isFalse);
      expect(queue.playOrder.map((e) => e.track.catalogId), [1, 2, 3, 4, 5, 6]);
      expect(queue.currentIndex, index);
      expect(queue.hasNext, index < 5);
    });

    test('playNext inserts right after the current track, also when shuffled', () {
      final queue = PlaybackQueue()..setQueue(tracks(3));
      queue.playNext(track(9));

      expect(ids(queue), [1, 9, 2, 3]);
      expect(queue.next()?.catalogId, 9);

      final shuffled = PlaybackQueue(random: Random(1))
        ..setQueue(tracks(5), startIndex: 3)
        ..setShuffle(true);
      shuffled.playNext(track(9));

      expect(shuffled.playOrder[1].track.catalogId, 9);
      expect(shuffled.next()?.catalogId, 9);
    });

    test('addToEnd appends and the first track added becomes current', () {
      final queue = PlaybackQueue();

      final entry = queue.addToEnd(track(1));
      expect(queue.current?.catalogId, 1);
      expect(queue.currentEntry?.id, entry.id);

      queue.addToEnd(track(2));
      expect(queue.current?.catalogId, 1);
      expect(ids(queue), [1, 2]);
    });

    test('removing the current track moves to the next one, or the previous at the end', () {
      final middle = PlaybackQueue()..setQueue(tracks(3), startIndex: 1);
      middle.removeAt(1);

      expect(ids(middle), [1, 3]);
      expect(middle.current?.catalogId, 3);

      final last = PlaybackQueue()..setQueue(tracks(3), startIndex: 2);
      last.removeAt(2);

      expect(ids(last), [1, 2]);
      expect(last.current?.catalogId, 2);
    });

    test('removing the only track empties the queue', () {
      final queue = PlaybackQueue()..setQueue(tracks(1));

      queue.removeAt(0);

      expect(queue.isEmpty, isTrue);
      expect(queue.current, isNull);
      expect(queue.currentIndex, isNull);
      expect(queue.hasNext, isFalse);
    });

    test('removing a track before the current one keeps the current one', () {
      final queue = PlaybackQueue()..setQueue(tracks(3), startIndex: 2);

      queue.removeAt(0);

      expect(queue.current?.catalogId, 3);
      expect(queue.currentIndex, 1);
    });

    test('move reorders without changing the current track', () {
      final queue = PlaybackQueue()..setQueue(tracks(4));

      queue.move(0, 3);

      expect(ids(queue), [2, 3, 4, 1]);
      expect(queue.current?.catalogId, 1);
      expect(queue.currentIndex, 3);
    });

    test('jumpTo selects a track and validates the index', () {
      final queue = PlaybackQueue()..setQueue(tracks(4));

      expect(queue.jumpTo(2).catalogId, 3);
      expect(queue.current?.catalogId, 3);
      expect(() => queue.jumpTo(9), throwsRangeError);
    });

    test('the same track can appear twice as separate entries', () {
      final queue = PlaybackQueue()..setQueue([track(1), track(1)]);
      final first = queue.currentEntry!.id;

      expect(queue.next()?.catalogId, 1);
      expect(queue.currentEntry!.id, isNot(first));
      expect(queue.currentIndex, 1);
    });

    test('clear empties everything', () {
      final queue = PlaybackQueue()
        ..setQueue(tracks(3))
        ..setShuffle(true);

      queue.clear();

      expect(queue.isEmpty, isTrue);
      expect(queue.current, isNull);
      expect(queue.playOrder, isEmpty);
    });
  });
}