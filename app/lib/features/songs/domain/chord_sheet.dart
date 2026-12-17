import 'chord.dart';

/// Cifra de um bloco da música.
///
/// O app guarda a cifra no formato "acorde no meio da letra" (como no
/// ChordPro): `[G]Santo, [D/F#]santo`. O acorde vale a partir da sílaba que
/// vem logo depois dele, então letra e cifra ficam sempre sincronizadas,
/// mesmo quando a tela quebra a linha ou o texto aumenta.
///
/// Quem cola uma cifra no formato comum dos sites (acordes na linha de
/// cima) não precisa converter à mão: [ChordSheet.normalize] faz isso.
abstract final class ChordSheet {
  static final _inlineChord = RegExp(r'\[([^\]\n]*)\]');

  /// Lê um bloco em linhas de trechos (acorde + texto).
  static List<SheetLine> parse(String content) => [
    for (final line in content.split('\n')) _parseLine(line),
  ];

  static SheetLine _parseLine(String line) {
    final segments = <SheetSegment>[];
    var cursor = 0;
    String? pending;
    for (final match in _inlineChord.allMatches(line)) {
      final text = line.substring(cursor, match.start);
      if (text.isNotEmpty || pending != null) {
        segments.add(SheetSegment(chord: pending, text: text));
      }
      pending = match.group(1)!.trim();
      cursor = match.end;
    }
    final rest = line.substring(cursor);
    if (rest.isNotEmpty || pending != null) {
      segments.add(SheetSegment(chord: pending, text: rest));
    }
    return SheetLine(segments);
  }

  /// Converte cifras com acordes na linha de cima para o formato do app.
  ///
  /// Cada acorde é encaixado na coluna em que estava, na linha de letra
  /// logo abaixo. Linha só de acordes sem letra embaixo (introdução,
  /// solo) vira uma linha de acordes. O resto fica como está.
  static String normalize(String content) {
    final lines = content.replaceAll('\r\n', '\n').split('\n');
    final out = <String>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final chords = chordLineTokens(line);
      if (chords == null) {
        out.add(line.trimRight());
        continue;
      }
      final next = i + 1 < lines.length ? lines[i + 1] : null;
      final hasLyrics =
          next != null &&
          next.trim().isNotEmpty &&
          chordLineTokens(next) == null &&
          !next.contains('[');
      if (hasLyrics) {
        out.add(_merge(chords, next.trimRight()));
        i++;
      } else {
        out.add(chords.map((t) => '[${t.text}]').join(' '));
      }
    }
    return out.join('\n').trim();
  }

  /// Se a linha só tem acordes (e marcas como `|`, `(2x)`, `-`), devolve
  /// cada acorde com a coluna onde começa; senão, `null`.
  static List<({int column, String text})>? chordLineTokens(String line) {
    if (line.trim().isEmpty || line.contains('[')) return null;
    final tokens = <({int column, String text})>[];
    for (final match in RegExp(r'\S+').allMatches(line)) {
      final token = match.group(0)!;
      if (_decoration.hasMatch(token)) continue;
      if (Chord.tryParse(token) == null) return null;
      tokens.add((column: match.start, text: token));
    }
    return tokens.isEmpty ? null : tokens;
  }

  static final _decoration = RegExp(r'^(\||-+|\(?\d+x\)?|x\d+|%|\.+)$');

  static String _merge(
    List<({int column, String text})> chords,
    String lyrics,
  ) {
    var result = lyrics;
    for (final chord in chords.reversed) {
      if (chord.column > result.length) {
        result = result.padRight(chord.column);
      }
      result =
          '${result.substring(0, chord.column)}[${chord.text}]'
          '${result.substring(chord.column)}';
    }
    return result.trimRight();
  }

  /// Todos os acordes do bloco, na ordem.
  static Iterable<String> chordsOf(String content) =>
      _inlineChord.allMatches(content).map((m) => m.group(1)!.trim());

  /// Transpõe os acordes do texto, mantendo a letra.
  static String transpose(
    String content,
    int semitones, {
    required bool flats,
  }) {
    if (semitones % 12 == 0) return content;
    return content.replaceAllMapped(_inlineChord, (m) {
      final chord = Chord.tryParse(m.group(1)!);
      if (chord == null) return m.group(0)!;
      return '[${chord.transpose(semitones, flats: flats)}]';
    });
  }

  /// Só a letra, sem os acordes (para projeção e leitores de tela).
  static String lyricsOf(String content) => content
      .replaceAll(_inlineChord, '')
      .split('\n')
      .map((l) => l.trimRight())
      .join('\n');
}

/// Uma linha da cifra.
class SheetLine {
  const SheetLine(this.segments);

  final List<SheetSegment> segments;

  bool get hasChords => segments.any((s) => s.chord != null);
  bool get hasLyrics => segments.any((s) => s.text.trim().isNotEmpty);
  bool get isEmpty => segments.isEmpty;

  String get lyrics => segments.map((s) => s.text).join();
  List<String> get chords => [
    for (final s in segments)
      if (s.chord != null && s.chord!.isNotEmpty) s.chord!,
  ];
}

/// Trecho de letra com o acorde que começa nele (ou nenhum).
class SheetSegment {
  const SheetSegment({this.chord, required this.text});

  final String? chord;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is SheetSegment && other.chord == chord && other.text == text;

  @override
  int get hashCode => Object.hash(chord, text);

  @override
  String toString() => chord == null ? text : '[$chord]$text';
}
