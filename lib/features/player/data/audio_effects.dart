import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Dueno del AudioPlayer de la app. En Android lo crea con ecualizador;
/// en otras plataformas es un AudioPlayer normal.
class TonyxAudioEffects {
  TonyxAudioEffects._(this.player, this.equalizer);

  factory TonyxAudioEffects() {
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (android) {
      final eq = AndroidEqualizer();
      final player = AudioPlayer(
        audioPipeline: AudioPipeline(androidAudioEffects: [eq]),
      );
      return TonyxAudioEffects._(player, eq);
    }
    return TonyxAudioEffects._(AudioPlayer(), null);
  }

  final AudioPlayer player;
  final AndroidEqualizer? equalizer;

  bool get equalizerSupported => equalizer != null;
}

/// Instancia unica. Se crea la primera vez que se usa (en main.dart).
final TonyxAudioEffects tonyxEffects = TonyxAudioEffects();