import 'package:flutter_test/flutter_test.dart';
import 'package:music_app/features/lyrics/domain/lrc_parser.dart';

void main() {
  group('LrcParser', () {
    test('reads timed lines', () {
      final lyrics = LrcParser.parse('[00:12.00]Hola\n[00:15.50]Mundo');

      expect(lyrics.isSynced, isTrue);
      expect(lyrics.lines.map((l) => l.text), ['Hola', 'Mundo']);
      expect(lyrics.lines[0].time, const Duration(seconds: 12));
      expect(lyrics.lines[1].time, const Duration(seconds: 15, milliseconds: 500));
    });

    test('a line with several timestamps is repeated and the result is sorted', () {
      final lyrics = LrcParser.parse(
        '[00:10.00][00:40.00]Estribillo\n[00:20.00]Verso',
      );

      expect(lyrics.lines.map((l) => l.text), ['Estribillo', 'Verso', 'Estribillo']);
      expect(
        lyrics.lines.map((l) => l.time),
        const [Duration(seconds: 10), Duration(seconds: 20), Duration(seconds: 40)],
      );
    });

    test('fractions can be tenths, hundredths or thousandths', () {
      final lyrics = LrcParser.parse('[00:01.5]a\n[00:02.50]b\n[00:03.123]c');

      expect(lyrics.lines[0].time, const Duration(milliseconds: 1500));
      expect(lyrics.lines[1].time, const Duration(milliseconds: 2500));
      expect(lyrics.lines[2].time, const Duration(milliseconds: 3123));
    });

    test('reads metadata and applies a positive offset (earlier)', () {
      final lyrics = LrcParser.parse(
        '[ar:Artista]\n[ti:Titulo]\n[al:Disco]\n[offset:+500]\n[00:10.00]Linea',
      );

      expect(lyrics.artist, 'Artista');
      expect(lyrics.title, 'Titulo');
      expect(lyrics.album, 'Disco');
      expect(lyrics.offset, const Duration(milliseconds: 500));
      expect(lyrics.lines.single.time, const Duration(seconds: 9, milliseconds: 500));
    });

    test('a negative offset delays and an excessive one never goes below zero', () {
      final delayed = LrcParser.parse('[offset:-500]\n[00:10.00]x');
      expect(delayed.lines.single.time, const Duration(seconds: 10, milliseconds: 500));

      final clamped = LrcParser.parse('[offset:+5000]\n[00:01.00]x');
      expect(clamped.lines.single.time, Duration.zero);
    });

    test('word timestamps are removed from the text', () {
      final lyrics = LrcParser.parse('[00:12.00]<00:12.00>Hola <00:12.50>mundo');

      expect(lyrics.lines.single.text, 'Hola mundo');
    });

    test('lyrics without timestamps are returned as plain lines', () {
      final lyrics = LrcParser.parse('Primera linea\nSegunda linea');

      expect(lyrics.isSynced, isFalse);
      expect(lyrics.lines.map((l) => l.text), ['Primera linea', 'Segunda linea']);
      expect(lyrics.lines.every((l) => l.time == null), isTrue);
      expect(lyrics.lineIndexAt(const Duration(seconds: 30)), -1);
    });

    test('lineIndexAt finds the line for a playback position', () {
      final lyrics = LrcParser.parse('[00:10.00]a\n[00:20.00]b\n[00:30.00]c');

      expect(lyrics.lineIndexAt(const Duration(seconds: 5)), -1);
      expect(lyrics.lineIndexAt(const Duration(seconds: 10)), 0);
      expect(lyrics.lineIndexAt(const Duration(milliseconds: 19900)), 0);
      expect(lyrics.lineIndexAt(const Duration(seconds: 20)), 1);
      expect(lyrics.lineIndexAt(const Duration(seconds: 99)), 2);
    });

    test('lines given out of order are sorted by time', () {
      final lyrics = LrcParser.parse('[00:30.00]c\n[00:10.00]a\n[00:20.00]b');

      expect(lyrics.lines.map((l) => l.text), ['a', 'b', 'c']);
    });

    test('Windows line endings and a byte order mark are handled', () {
      final lyrics = LrcParser.parse('\uFEFF[00:10.00]a\r\n[00:20.00]b\r\n');

      expect(lyrics.lines.map((l) => l.text), ['a', 'b']);
      expect(lyrics.lines.first.time, const Duration(seconds: 10));
    });

    test('empty input gives empty lyrics', () {
      final lyrics = LrcParser.parse('');

      expect(lyrics.lines, isEmpty);
      expect(lyrics.isSynced, isFalse);
      expect(lyrics.lineIndexAt(const Duration(seconds: 1)), -1);
    });

    test('minutes can go beyond 59 and empty lines mark instrumental gaps', () {
      final lyrics = LrcParser.parse('[75:20.00]x\n[00:10.00]\n[00:12.00]Hola');

      expect(lyrics.lines.last.time, const Duration(minutes: 75, seconds: 20));
      expect(lyrics.lines.first.text, '');
      expect(lyrics.lines[1].text, 'Hola');
    });
  });
}