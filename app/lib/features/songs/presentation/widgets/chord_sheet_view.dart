import 'package:material_ui/material_ui.dart';

import '../../domain/chord_sheet.dart';

/// Mostra um bloco com cada acorde em cima da sílaba onde ele entra.
///
/// As linhas quebram entre palavras quando o texto não cabe (texto grande
/// ou tela estreita), e o acorde vai junto com a sua sílaba.
class ChordSheetView extends StatelessWidget {
  const ChordSheetView({
    super.key,
    required this.content,
    this.showChords = true,
  });

  /// Letra com acordes entre colchetes, já transposta.
  final String content;
  final bool showChords;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lyricStyle = theme.textTheme.bodyLarge!;
    final chordStyle = lyricStyle.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w700,
    );
    final lines = ChordSheet.parse(content);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          if (!showChords && !line.hasLyrics)
            if (line.isEmpty)
              SizedBox(height: lyricStyle.fontSize)
            else
              const SizedBox.shrink()
          else
            _Line(
              line: line,
              showChords: showChords,
              lyricStyle: lyricStyle,
              chordStyle: chordStyle,
            ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.line,
    required this.showChords,
    required this.lyricStyle,
    required this.chordStyle,
  });

  final SheetLine line;
  final bool showChords;
  final TextStyle lyricStyle;
  final TextStyle chordStyle;

  @override
  Widget build(BuildContext context) {
    if (line.isEmpty) return SizedBox(height: lyricStyle.fontSize);
    final withChords = showChords && line.hasChords;
    final lyrics = line.lyrics.trim();
    final chords = line.chords;

    // Para o leitor de tela: a letra, e depois os acordes da linha.
    final label = [
      if (lyrics.isNotEmpty) lyrics,
      if (withChords && chords.isNotEmpty) 'Acordes: ${chords.join(', ')}',
    ].join('. ');

    final Widget body;
    if (!withChords) {
      body = Text(line.lyrics, style: lyricStyle);
    } else {
      body = Wrap(
        children: [
          for (final word in _words(line.segments))
            // Wrap (e não Row): uma palavra mais larga que a tela, com
            // texto muito grande, ainda pode quebrar em vez de vazar.
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.start,
              children: [
                for (final piece in word)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Espaço depois do acorde para dois acordes seguidos
                      // não grudarem.
                      Text(
                        piece.chord == null || piece.chord!.isEmpty
                            ? ' '
                            : '${piece.chord} ',
                        style: chordStyle,
                      ),
                      if (line.hasLyrics) Text(piece.text, style: lyricStyle),
                    ],
                  ),
              ],
            ),
        ],
      );
    }
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(padding: const EdgeInsets.only(bottom: 2), child: body),
    );
  }

  /// Agrupa os trechos em palavras: a quebra de linha só acontece nos
  /// espaços, nunca no meio da palavra ("lou[G]vor" fica junto).
  static List<List<SheetSegment>> _words(List<SheetSegment> segments) {
    final words = <List<SheetSegment>>[[]];
    for (final segment in segments) {
      final parts = segment.text.split(RegExp(r'(?<= )'));
      for (final (i, part) in parts.indexed) {
        final piece = SheetSegment(
          chord: i == 0 ? segment.chord : null,
          text: part,
        );
        if (piece.text.isEmpty && piece.chord == null) continue;
        words.last.add(piece);
        if (part.endsWith(' ')) words.add([]);
      }
    }
    return [
      for (final w in words)
        if (w.isNotEmpty) w,
    ];
  }
}
