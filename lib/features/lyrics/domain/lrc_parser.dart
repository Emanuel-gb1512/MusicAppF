import 'dart:math';

/// Una línea de letra. [time] es null en las letras sin sincronizar.
class LyricLine {
  const LyricLine(this.time, this.text);

  final Duration? time;
  final String text;
}

/// El resultado de leer una letra.
class ParsedLyrics {
  const ParsedLyrics({
    required this.lines,
    required this.tags,
    required this.isSynced,
    required this.offset,
  });

  /// Las líneas, ordenadas por tiempo si la letra está sincronizada.
  final List<LyricLine> lines;

  /// Datos de la letra: ti (título), ar (artista), al (álbum), by, etc.
  final Map<String, String> tags;

  final bool isSynced;

  /// Desfase aplicado a los tiempos (ya está incluido en [lines]).
  final Duration offset;

  String? get title => tags['ti'];
  String? get artist => tags['ar'];
  String? get album => tags['al'];

  /// Índice de la línea que corresponde a [position]: la última cuyo tiempo
  /// ya pasó. Devuelve -1 antes de la primera línea o si la letra no está sincronizada.
  int lineIndexAt(Duration position) {
    if (!isSynced) return -1;

    var low = 0;
    var high = lines.length - 1;
    var found = -1;

    while (low <= high) {
      final middle = (low + high) ~/ 2;

      if (lines[middle].time! <= position) {
        found = middle;
        low = middle + 1;
      } else {
        high = middle - 1;
      }
    }

    return found;
  }
}

/// Lector de letras en formato LRC.
///
/// Entiende marcas de tiempo `[mm:ss.xx]` (con décimas, centésimas o milésimas),
/// varias marcas en una misma línea, datos como `[ar:Artista]`, el desfase
/// `[offset:+500]` (en milisegundos; positivo adelanta la letra, como dice la
/// especificación), marcas de palabra `<mm:ss.xx>` (se ignoran) y letras sin
/// sincronizar.
class LrcParser {
  const LrcParser._();

  static final RegExp _timestamp =
      RegExp(r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]');
  static final RegExp _tag = RegExp(r'^\[([A-Za-z#]+):(.*)\]$');
  static final RegExp _wordTime = RegExp(r'<\d{1,3}:\d{2}(?:[.:]\d{1,3})?>');
  static final RegExp _manySpaces = RegExp(r'\s{2,}');

  static ParsedLyrics parse(String source) {
    // Algunos archivos empiezan con una marca de orden de bytes invisible.
    final text = source.startsWith('\uFEFF') ? source.substring(1) : source;

    final timed = <LyricLine>[];
    final plain = <LyricLine>[];
    final tags = <String, String>{};
    var offsetMs = 0;

    for (final rawLine in text.split(RegExp(r'\r\n|\r|\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      var rest = line;
      final times = <Duration>[];

      while (true) {
        final match = _timestamp.matchAsPrefix(rest);
        if (match == null) break;

        times.add(_toDuration(match));
        rest = rest.substring(match.end);
      }

      if (times.isEmpty) {
        final tag = _tag.firstMatch(line);

        if (tag != null) {
          final key = tag.group(1)!.toLowerCase();
          final value = tag.group(2)!.trim();

          if (key == 'offset') {
            offsetMs = int.tryParse(value.replaceFirst('+', '')) ?? 0;
          } else {
            tags[key] = value;
          }
        } else {
          plain.add(LyricLine(null, _clean(line)));
        }

        continue;
      }

      final content = _clean(rest);

      for (final time in times) {
        timed.add(LyricLine(time, content));
      }
    }

    if (timed.isEmpty) {
      return ParsedLyrics(
        lines: plain,
        tags: tags,
        isSynced: false,
        offset: Duration(milliseconds: offsetMs),
      );
    }

    // Se ordena por tiempo conservando el orden original de las líneas con el mismo tiempo.
    final indexed = timed.asMap().entries.toList()
      ..sort((a, b) {
        final byTime = a.value.time!.compareTo(b.value.time!);
        return byTime != 0 ? byTime : a.key.compareTo(b.key);
      });

    final shifted = indexed.map((entry) {
      final microseconds =
          entry.value.time!.inMicroseconds - (offsetMs * 1000);

      return LyricLine(
        Duration(microseconds: max(0, microseconds)),
        entry.value.text,
      );
    }).toList();

    return ParsedLyrics(
      lines: shifted,
      tags: tags,
      isSynced: true,
      offset: Duration(milliseconds: offsetMs),
    );
  }

  static Duration _toDuration(Match match) {
    final minutes = int.parse(match.group(1)!);
    final seconds = int.parse(match.group(2)!);
    final fraction = match.group(3);

    // Una cifra son décimas, dos son centésimas y tres son milésimas.
    final milliseconds =
        fraction == null ? 0 : int.parse(fraction.padRight(3, '0'));

    return Duration(
      minutes: minutes,
      seconds: seconds,
      milliseconds: milliseconds,
    );
  }

  static String _clean(String text) =>
      text.replaceAll(_wordTime, '').replaceAll(_manySpaces, ' ').trim();
}