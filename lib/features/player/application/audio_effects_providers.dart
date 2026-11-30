import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/features/player/application/player_providers.dart';
import 'package:music_app/features/player/data/audio_effects.dart';
import 'package:music_app/features/player/domain/sleep_timer_controller.dart';

final audioEffectsProvider = Provider<TonyxAudioEffects>((ref) => tonyxEffects);

/// Temporizador de apagado conectado al motor: al vencer, pausa el audio.
final sleepTimerProvider = Provider<SleepTimerController>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  Duration? duration;
  final timer = SleepTimerController(
    onExpire: () {
      handler.pause();
    },
  );
  final subs = <StreamSubscription<dynamic>>[
    handler.durationStream.listen((d) => duration = d),
    handler.positionStream.listen((p) => timer.onPosition(p, duration)),
  ];
  ref.onDispose(() {
    for (final s in subs) {
      s.cancel();
    }
    timer.dispose();
  });
  return timer;
});