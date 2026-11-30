import 'package:flutter/material.dart';
import 'package:music_app/features/player/presentation/audio_settings_screen.dart';
import 'package:music_app/features/player/presentation/audio_test_screen.dart';
import 'package:music_app/features/player/presentation/mini_player.dart';
import 'package:music_app/features/player/presentation/youtube_tab.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const Center(child: Text('TONYX')),
          AudioTestScreen(),
          YoutubeTab(active: _index == 2),
          const AudioSettingsScreen(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MiniPlayer(),
          NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Inicio'),
              NavigationDestination(
                icon: Icon(Icons.graphic_eq),
                label: 'Probador',
              ),
              NavigationDestination(
                icon: Icon(Icons.ondemand_video),
                label: 'YouTube',
              ),
              NavigationDestination(icon: Icon(Icons.tune), label: 'Audio'),
            ],
          ),
        ],
      ),
    );
  }
}