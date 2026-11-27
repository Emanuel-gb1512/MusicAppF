import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/data/playback_mapping.dart';
import 'package:music_app/features/player/domain/playback_queue.dart';

void main() {
  group('repeat mode mapping', () {
    test('system modes map to queue modes', () {
      expect(repeatModeFromService(AudioServiceRepeatMode.none), RepeatMode.off);
      expect(repeatModeFromService(AudioServiceRepeatMode.one), RepeatMode.one);
      expect(repeatModeFromService(AudioServiceRepeatMode.all), RepeatMode.all);
    });

    test('queue modes map back to system modes', () {
      expect(repeatModeToService(RepeatMode.off), AudioServiceRepeatMode.none);
      expect(repeatModeToService(RepeatMode.one), AudioServiceRepeatMode.one);
      expect(repeatModeToService(RepeatMode.all), AudioServiceRepeatMode.all);
    });

    test('the repeat button cycles off, all, one and back to off', () {
      expect(cycleRepeatMode(RepeatMode.off), RepeatMode.all);
      expect(cycleRepeatMode(RepeatMode.all), RepeatMode.one);
      expect(cycleRepeatMode(RepeatMode.one), RepeatMode.off);
    });
  });

  group('previous button', () {
    test('restarts the track after more than three seconds', () {
      expect(previousShouldRestart(const Duration(seconds: 4)), isTrue);
    });

    test('goes to the previous track in the first three seconds', () {
      expect(previousShouldRestart(const Duration(seconds: 1)), isFalse);
      expect(previousShouldRestart(const Duration(seconds: 3)), isFalse);
    });
  });
}