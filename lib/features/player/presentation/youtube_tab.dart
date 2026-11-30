// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_app/features/player/application/embedded_providers.dart';
import 'package:music_app/features/player/domain/embedded_playback_controller.dart';
import 'package:music_app/features/player/domain/embedded_video_player.dart';
import 'package:music_app/features/player/domain/youtube_ids.dart';
import 'package:url_launcher/url_launcher.dart';

class YoutubeTab extends ConsumerStatefulWidget {
  const YoutubeTab({super.key, this.active = true});

  /// Falso cuando la pestaña no es la visible: el video se pausa.
  final bool active;

  @override
  ConsumerState<YoutubeTab> createState() => _YoutubeTabState();
}

class _YoutubeTabState extends ConsumerState<YoutubeTab>
    with WidgetsBindingObserver {
  final TextEditingController _input = TextEditingController();
  String? _error;
  bool _routeVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = ModalRoute.of(context)?.isCurrent ?? true;
    if (visible != _routeVisible) {
      _routeVisible = visible;
      _pauseIfHidden();
    }
  }

  @override
  void didUpdateWidget(covariant YoutubeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _pauseIfHidden();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      ref.read(embeddedPlaybackProvider).pause();
    }
  }

  void _pauseIfHidden() {
    if (!(widget.active && _routeVisible)) {
      ref.read(embeddedPlaybackProvider).pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _input.dispose();
    super.dispose();
  }

  Future<void> _open(EmbeddedItem item) async {
    await launchUrl(
      Uri.parse(item.watchUrl),
      mode: LaunchMode.externalApplication,
    );
  }

  void _add(EmbeddedPlaybackController c) {
    final id = parseVideoId(_input.text);
    if (id == null) {
      setState(() => _error =
          'No reconoci ese enlace. Pega un enlace de YouTube o el ID de 11 caracteres.');
      return;
    }
    final item = EmbeddedItem(videoId: id, title: 'Video $id');
    final start = c.current == null;
    c.add(item);
    _input.clear();
    setState(() => _error = null);
    if (!c.supported) {
      _open(item);
    } else if (start) {
      c.playAt(c.items.length - 1);
    }
  }

  String _phaseLabel(EmbeddedPhase p) {
    switch (p) {
      case EmbeddedPhase.idle:
        return 'Sin video';
      case EmbeddedPhase.loading:
        return 'Cargando...';
      case EmbeddedPhase.playing:
        return 'Reproduciendo';
      case EmbeddedPhase.paused:
        return 'En pausa';
      case EmbeddedPhase.ended:
        return 'Terminado';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(embeddedPlaybackProvider);
    return SafeArea(
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final current = c.current;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('YouTube', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              if (c.supported && current != null)
                c.player!.buildView(context)
              else if (c.supported)
                const AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ColoredBox(
                    color: Colors.black,
                    child: Center(
                      child: Text(
                        'Agrega un video para empezar',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                )
              else
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Este dispositivo no incrusta YouTube. Los videos se abren en la app oficial.',
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                current?.title ?? '',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(_phaseLabel(c.phase)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    iconSize: 36,
                    onPressed: c.hasPrevious ? c.previous : null,
                    icon: const Icon(Icons.skip_previous),
                  ),
                  IconButton(
                    iconSize: 48,
                    onPressed: c.items.isEmpty ? null : c.togglePlayPause,
                    icon: Icon(
                      c.phase == EmbeddedPhase.playing
                          ? Icons.pause_circle
                          : Icons.play_circle,
                    ),
                  ),
                  IconButton(
                    iconSize: 36,
                    onPressed: c.hasNext ? c.next : null,
                    icon: const Icon(Icons.skip_next),
                  ),
                ],
              ),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'YouTube solo suena con el video visible en esta pestana. '
                    'Si cambias de pestana, abres otra pantalla o mandas la app '
                    'a segundo plano, se pausa. Los controles de la notificacion '
                    'y de la pantalla de bloqueo no controlan YouTube.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _input,
                keyboardType: TextInputType.url,
                onSubmitted: (_) => _add(c),
                decoration: InputDecoration(
                  labelText: 'Enlace o ID de YouTube',
                  errorText: _error,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => _add(c),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < c.items.length; i++)
                ListTile(
                  selected: i == c.currentIndex,
                  leading: Icon(
                    i == c.currentIndex && c.phase == EmbeddedPhase.playing
                        ? Icons.equalizer
                        : Icons.music_video,
                  ),
                  title: Text(c.items[i].title),
                  subtitle: Text(c.items[i].videoId),
                  onTap: c.supported
                      ? () => c.playAt(i)
                      : () => _open(c.items[i]),
                ),
            ],
          );
        },
      ),
    );
  }
}