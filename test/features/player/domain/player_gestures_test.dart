import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/player_gestures.dart';

void main() {
  group('swipeActionFor', () {
    test('a fast swipe to the left goes to the next track', () {
      expect(swipeActionFor(-800), SwipeAction.next);
      expect(swipeActionFor(-swipeVelocityThreshold), SwipeAction.next);
    });

    test('a fast swipe to the right goes to the previous track', () {
      expect(swipeActionFor(800), SwipeAction.previous);
      expect(swipeActionFor(swipeVelocityThreshold), SwipeAction.previous);
    });

    test('slow movements do nothing', () {
      expect(swipeActionFor(0), SwipeAction.none);
      expect(swipeActionFor(100), SwipeAction.none);
      expect(swipeActionFor(-299), SwipeAction.none);
    });
  });

  group('doubleTapSeekTarget', () {
    test('the left half goes back ten seconds', () {
      expect(
        doubleTapSeekTarget(leftSide: true, position: const Duration(seconds: 30)),
        const Duration(seconds: 20),
      );
    });

    test('the right half goes forward ten seconds', () {
      expect(
        doubleTapSeekTarget(leftSide: false, position: const Duration(seconds: 30)),
        const Duration(seconds: 40),
      );
    });

    test('never goes before the start', () {
      expect(
        doubleTapSeekTarget(leftSide: true, position: const Duration(seconds: 5)),
        Duration.zero,
      );
    });

    test('never goes past the end of the track', () {
      expect(
        doubleTapSeekTarget(
          leftSide: false,
          position: const Duration(seconds: 175),
          duration: const Duration(seconds: 180),
        ),
        const Duration(seconds: 180),
      );
    });

    test('with an unknown duration it does not clamp the end', () {
      expect(
        doubleTapSeekTarget(leftSide: false, position: const Duration(seconds: 10)),
        const Duration(seconds: 20),
      );
    });
  });

  group('isCloseSwipe', () {
    test('only a fast downward swipe closes the player', () {
      expect(isCloseSwipe(900), isTrue);
      expect(isCloseSwipe(500), isFalse);
      expect(isCloseSwipe(-900), isFalse);
    });
  });
}