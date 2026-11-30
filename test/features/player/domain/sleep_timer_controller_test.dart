import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/player/domain/sleep_timer_controller.dart';

void main() {
  late DateTime now;
  late int expired;
  late SleepTimerController timer;

  setUp(() {
    now = DateTime(2026, 11, 29, 22);
    expired = 0;
    timer = SleepTimerController(
      onExpire: () => expired++,
      now: () => now,
      autoTick: false,
    );
  });

  tearDown(() => timer.dispose());

  test('startAfter fija el modo y el tiempo restante', () {
    timer.startAfter(const Duration(minutes: 10));
    expect(timer.kind, SleepKind.afterDuration);
    expect(timer.remaining, const Duration(minutes: 10));
  });

  test('tick antes de tiempo no vence y el restante baja', () {
    timer.startAfter(const Duration(minutes: 10));
    now = now.add(const Duration(minutes: 4));
    timer.tick();
    expect(expired, 0);
    expect(timer.remaining, const Duration(minutes: 6));
  });

  test('tick despues de tiempo vence una sola vez y queda apagado', () {
    timer.startAfter(const Duration(minutes: 1));
    now = now.add(const Duration(minutes: 2));
    timer.tick();
    timer.tick();
    expect(expired, 1);
    expect(timer.kind, SleepKind.off);
  });

  test('cancelar evita que venza', () {
    timer.startAfter(const Duration(minutes: 1));
    timer.cancel();
    now = now.add(const Duration(minutes: 5));
    timer.tick();
    expect(expired, 0);
    expect(timer.kind, SleepKind.off);
  });

  test('una duracion cero se ignora', () {
    timer.startAfter(Duration.zero);
    expect(timer.kind, SleepKind.off);
  });

  test('fin de la cancion vence solo cerca del final', () {
    timer.startEndOfTrack();
    timer.tick();
    timer.onPosition(
      const Duration(seconds: 30),
      const Duration(minutes: 3),
    );
    expect(expired, 0);
    timer.onPosition(
      const Duration(minutes: 2, seconds: 59, milliseconds: 700),
      const Duration(minutes: 3),
    );
    expect(expired, 1);
    expect(timer.kind, SleepKind.off);
  });

  test('sin duracion conocida no vence', () {
    timer.startEndOfTrack();
    timer.onPosition(const Duration(seconds: 10), null);
    expect(expired, 0);
  });

  test('onPosition se ignora si no esta en fin de la cancion', () {
    timer.startAfter(const Duration(minutes: 5));
    timer.onPosition(
      const Duration(minutes: 2, seconds: 59, milliseconds: 800),
      const Duration(minutes: 3),
    );
    expect(expired, 0);
  });

  test('un inicio nuevo reemplaza al anterior', () {
    timer.startAfter(const Duration(minutes: 1));
    timer.startEndOfTrack();
    now = now.add(const Duration(minutes: 5));
    timer.tick();
    expect(expired, 0);
    expect(timer.kind, SleepKind.endOfTrack);
  });
}