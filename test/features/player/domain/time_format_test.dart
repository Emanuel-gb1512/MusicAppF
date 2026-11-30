import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/time_format.dart';

void main() {
  group('formatDuration', () {
    test('shows minutes and seconds with two digits', () {
      expect(formatDuration(const Duration(minutes: 3, seconds: 5)), '03:05');
      expect(formatDuration(Duration.zero), '00:00');
    });

    test('adds hours when the duration reaches one hour', () {
      expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    });

    test('a negative duration shows as zero', () {
      expect(formatDuration(const Duration(seconds: -5)), '00:00');
    });
  });

  group('progressFraction', () {
    test('is the share of the track already played', () {
      expect(
        progressFraction(const Duration(seconds: 45), const Duration(seconds: 180)),
        0.25,
      );
    });

    test('never goes past one', () {
      expect(
        progressFraction(const Duration(seconds: 200), const Duration(seconds: 180)),
        1.0,
      );
    });

    test('is zero when the duration is unknown or zero', () {
      expect(progressFraction(const Duration(seconds: 10), null), 0);
      expect(progressFraction(const Duration(seconds: 10), Duration.zero), 0);
    });
  });
}