// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_app/features/player/application/audio_effects_providers.dart';
import 'package:music_app/features/player/application/player_providers.dart';
import 'package:music_app/features/player/data/audio_effects.dart';
import 'package:music_app/features/player/domain/equalizer_presets.dart';
import 'package:music_app/features/player/domain/sleep_timer_controller.dart';

class AudioSettingsScreen extends ConsumerStatefulWidget {
  const AudioSettingsScreen({super.key});

  @override
  ConsumerState<AudioSettingsScreen> createState() =>
      _AudioSettingsScreenState();
}

class _AudioSettingsScreenState extends ConsumerState<AudioSettingsScreen> {
  static const _speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  late final TonyxAudioEffects _fx;
  Future<AndroidEqualizerParameters>? _params;
  late double _speed;
  late double _volume;
  late bool _eqOn;
  List<double>? _gains;
  EqPreset? _preset;

  @override
  void initState() {
    super.initState();
    _fx = ref.read(audioEffectsProvider);
    _speed = _fx.player.speed;
    _volume = _fx.player.volume;
    _eqOn = _fx.equalizer?.enabled ?? false;
    _params = _fx.equalizer?.parameters;
  }

  String _presetLabel(EqPreset p) {
    switch (p) {
      case EqPreset.flat:
        return 'Plano';
      case EqPreset.bass:
        return 'Graves';
      case EqPreset.treble:
        return 'Agudos';
      case EqPreset.vocal:
        return 'Voz';
      case EqPreset.rock:
        return 'Rock';
    }
  }

  String _freqLabel(double hz) {
    if (hz >= 1000) {
      final k = hz / 1000;
      return '${k.toStringAsFixed(k == k.roundToDouble() ? 0 : 1)} kHz';
    }
    return '${hz.round()} Hz';
  }

  String _mmss(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _applyPreset(EqPreset p, AndroidEqualizerParameters params) {
    final g = presetGains(
      p,
      params.bands.length,
      params.minDecibels,
      params.maxDecibels,
    );
    setState(() {
      _preset = p;
      _gains = g;
    });
    for (var i = 0; i < g.length; i++) {
      params.bands[i].setGain(g[i]);
    }
  }

  Widget _equalizer() {
    final eq = _fx.equalizer;
    if (eq == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'El ecualizador solo esta disponible en Android. '
            'En iOS, Windows y Web no existe esta funcion.',
          ),
        ),
      );
    }
    return FutureBuilder<AndroidEqualizerParameters>(
      future: _params,
      builder: (context, snap) {
        final params = snap.data;
        if (params == null) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Reproduce una cancion y el ecualizador aparecera aqui.',
              ),
            ),
          );
        }
        final bands = params.bands;
        _gains ??= [for (final b in bands) b.gain];
        final gains = _gains!;
        return Column(
          children: [
            SwitchListTile(
              title: const Text('Ecualizador'),
              value: _eqOn,
              onChanged: (v) {
                setState(() => _eqOn = v);
                eq.setEnabled(v);
              },
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final p in EqPreset.values)
                  ChoiceChip(
                    label: Text(_presetLabel(p)),
                    selected: _preset == p,
                    onSelected: (_) => _applyPreset(p, params),
                  ),
              ],
            ),
            for (var i = 0; i < bands.length; i++)
              Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(_freqLabel(bands[i].centerFrequency)),
                  ),
                  Expanded(
                    child: Slider(
                      min: params.minDecibels,
                      max: params.maxDecibels,
                      value: gains[i]
                          .clamp(params.minDecibels, params.maxDecibels)
                          .toDouble(),
                      onChanged: (v) {
                        setState(() {
                          gains[i] = v;
                          _preset = null;
                        });
                        bands[i].setGain(v);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text('${gains[i].toStringAsFixed(1)} dB'),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _sleepTimer() {
    final timer = ref.watch(sleepTimerProvider);
    return ListenableBuilder(
      listenable: timer,
      builder: (context, _) {
        String status;
        switch (timer.kind) {
          case SleepKind.off:
            status = 'Apagado';
          case SleepKind.afterDuration:
            status = 'Se pausara en ${_mmss(timer.remaining ?? Duration.zero)}';
          case SleepKind.endOfTrack:
            status = 'Se pausara al terminar la cancion';
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(status),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final m in const [15, 30, 45, 60])
                  ActionChip(
                    label: Text('$m min'),
                    onPressed: () => timer.startAfter(Duration(minutes: m)),
                  ),
                ActionChip(
                  label: const Text('Fin de la cancion'),
                  onPressed: timer.startEndOfTrack,
                ),
                ActionChip(
                  label: const Text('Cancelar'),
                  onPressed: timer.cancel,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Audio', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Text('Velocidad', style: titleStyle),
          Wrap(
            spacing: 8,
            children: [
              for (final s in _speeds)
                ChoiceChip(
                  label: Text('${s}x'),
                  selected: _speed == s,
                  onSelected: (_) {
                    setState(() => _speed = s);
                    ref.read(audioHandlerProvider).setSpeed(s);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Volumen', style: titleStyle),
          Slider(
            value: _volume.clamp(0.0, 1.0).toDouble(),
            divisions: 20,
            label: '${(_volume * 100).round()}%',
            onChanged: (v) {
              setState(() => _volume = v);
              _fx.player.setVolume(v);
            },
          ),
          const SizedBox(height: 16),
          Text('Ecualizador', style: titleStyle),
          _equalizer(),
          const SizedBox(height: 16),
          Text('Temporizador de apagado', style: titleStyle),
          const SizedBox(height: 8),
          _sleepTimer(),
        ],
      ),
    );
  }
}