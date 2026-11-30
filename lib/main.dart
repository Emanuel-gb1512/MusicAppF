import 'package:music_app/features/player/data/audio_effects.dart';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_shell.dart';
import 'features/player/application/player_providers.dart';
import 'features/player/data/manual_url_resolver.dart';
import 'features/player/data/tonyx_audio_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Le dice al sistema que esta app reproduce música (gestiona llamadas, auriculares, etc.).
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    // Registra el motor de audio: aquí se activa el segundo plano y la notificación.
    final handler = await AudioService.init(
      builder: () => TonyxAudioHandler(player: tonyxEffects.player, resolver: const ManualUrlResolver()),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.tonyx.music_app.channel.audio',
        androidNotificationChannelName: 'Reproducción de TONYX',
        androidNotificationOngoing: true,
      ),
    );

    runApp(
      ProviderScope(
        overrides: [audioHandlerProvider.overrideWithValue(handler)],
        child: const TonyxApp(home: AppShell()),
      ),
    );
  } catch (error, stackTrace) {
    // En plataformas sin soporte de audio todavía (Windows de escritorio), la app abre igualmente.
    debugPrint('No se pudo iniciar el motor de audio: $error\n$stackTrace');
    runApp(const TonyxApp());
  }
}

/// Raíz de la aplicación. El tema y la navegación reales llegan en la Fase 8.
class TonyxApp extends StatelessWidget {
  const TonyxApp({super.key, this.home});

  /// Pantalla inicial. Sin ella, se muestra solo el nombre de la app.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TONYX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B82F6),
          brightness: Brightness.dark,
        ).copyWith(surface: Colors.black),
      ),
      home: home ??
          const Scaffold(
            body: Center(
              child: Text(
                'TONYX',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 8,
                ),
              ),
            ),
          ),
    );
  }
}