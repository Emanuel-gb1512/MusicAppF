import 'package:audio_service/audio_service.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/application/player_providers.dart';
import 'package:music_app/features/player/presentation/mini_player.dart';

/// Arma la barra con datos falsos: no usa el motor de audio real.
Widget buildApp({MediaItem? item, bool playing = false}) {
  return ProviderScope(
    overrides: [
      mediaItemProvider.overrideWith((ref) => Stream<MediaItem?>.value(item)),
      playbackStateProvider.overrideWith(
        (ref) => Stream.value(PlaybackState(playing: playing)),
      ),
      positionProvider.overrideWith((ref) => Stream.value(const Duration(seconds: 30))),
      durationProvider.overrideWith(
        (ref) => Stream<Duration?>.value(const Duration(minutes: 3)),
      ),
    ],
    child: const MaterialApp(
      home: Scaffold(
        body: SizedBox.shrink(),
        bottomNavigationBar: MiniPlayer(),
      ),
    ),
  );
}

void main() {
  final track = MediaItem(id: 'x', title: 'Cancion de prueba', artist: 'Artista de prueba');

  testWidgets('shows the title and artist of the current track', (tester) async {
    await tester.pumpWidget(buildApp(item: track));
    await tester.pump();

    expect(find.text('Cancion de prueba'), findsOneWidget);
    expect(find.text('Artista de prueba'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('shows nothing when no track is loaded', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byIcon(Icons.skip_next), findsNothing);
  });

  testWidgets('shows the pause button while playing', (tester) async {
    await tester.pumpWidget(buildApp(item: track, playing: true));
    await tester.pump();

    expect(find.byIcon(Icons.pause), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsNothing);
  });

  testWidgets('shows the play button while paused', (tester) async {
    await tester.pumpWidget(buildApp(item: track));
    await tester.pump();

    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byIcon(Icons.pause), findsNothing);
  });
}