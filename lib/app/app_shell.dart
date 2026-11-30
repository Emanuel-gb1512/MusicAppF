import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/player/application/player_providers.dart';
import '../features/player/presentation/audio_test_screen.dart';
import '../features/player/presentation/mini_player.dart';

/// El cascarón de la app: el contenido de cada pestaña, y debajo el mini reproductor y la
/// navegación. El mini reproductor está AQUÍ, fuera de las pestañas, por eso no desaparece
/// al cambiar de una a otra. La navegación real (barra inferior y menú lateral) llega en la Fase 8.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final handler = ref.watch(audioHandlerProvider);

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const _HomePlaceholder(),
          AudioTestScreen(handler: handler),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (index) => setState(() => _index = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Inicio',
              ),
              NavigationDestination(
                icon: Icon(Icons.science_outlined),
                selectedIcon: Icon(Icons.science),
                label: 'Probador',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomePlaceholder extends StatelessWidget {
  const _HomePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'TONYX',
            style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: 8),
          ),
          SizedBox(height: 12),
          Text('La pantalla de inicio llega en la Fase 8.'),
        ],
      ),
    );
  }
}