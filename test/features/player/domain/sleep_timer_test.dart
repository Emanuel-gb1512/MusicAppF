import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/sleep_timer.dart';

void main() {
  group('SleepTimer', () {
    test('is not active by default', () {
      final timer = SleepTimer();

      expect(timer.isActive, isFalse);
      expect(timer.mode, SleepTimerMode.off);
      expect(timer.remaining, isNull);
      expect(timer.hasExpired, isFalse);
      expect(timer.shouldStopAfterTrack(), isFalse);
    });

    test('a timed timer counts down and expires', () {
      var now = DateTime(2026, 1, 1, 12);
      final timer = SleepTimer(now: () => now)
        ..startAfter(const Duration(minutes: 30));

      expect(timer.isActive, isTrue);
      expect(timer.remaining, const Duration(minutes: 30));
      expect(timer.hasExpired, isFalse);

      now = now.add(const Duration(minutes: 10));
      expect(timer.remaining, const Duration(minutes: 20));
      expect(timer.hasExpired, isFalse);
      expect(timer.shouldStopAfterTrack(), isFalse);

      now = now.add(const Duration(minutes: 20));
      expect(timer.hasExpired, isTrue);
      expect(timer.remaining, Duration.zero);
      expect(timer.shouldStopAfterTrack(), isTrue);

      // Pasado el tiempo, el restante nunca es negativo.
      now = now.add(const Duration(hours: 1));
      expect(timer.remaining, Duration.zero);
    });

    test('the end-of-track timer stops after the current song', () {
      final timer = SleepTimer()..startAtEndOfTrack();

      expect(timer.isActive, isTrue);
      expect(timer.mode, SleepTimerMode.endOfTrack);
      expect(timer.remaining, isNull);
      expect(timer.hasExpired, isFalse);
      expect(timer.shouldStopAfterTrack(), isTrue);
    });

    test('cancel turns the timer off', () {
      final timer = SleepTimer()..startAfter(const Duration(minutes: 5));

      timer.cancel();

      expect(timer.isActive, isFalse);
      expect(timer.endsAt, isNull);
      expect(timer.shouldStopAfterTrack(), isFalse);
    });

    test('a zero or negative duration is rejected', () {
      final timer = SleepTimer();

      expect(() => timer.startAfter(Duration.zero), throwsArgumentError);
      expect(() => timer.startAfter(const Duration(seconds: -1)), throwsArgumentError);
    });
  });
}