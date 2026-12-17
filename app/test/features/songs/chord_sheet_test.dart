import 'package:blastano/features/songs/domain/chord_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

// Letras inventadas para os testes (sem direitos autorais de terceiros).
void main() {
  group('parse', () {
    test('divide a linha em trechos com o acorde de cada um', () {
      final line = ChordSheet.parse('[G]Semente que [D/F#]bro[Em]ta').single;
      expect(line.segments, const [
        SheetSegment(chord: 'G', text: 'Semente que '),
        SheetSegment(chord: 'D/F#', text: 'bro'),
        SheetSegment(chord: 'Em', text: 'ta'),
      ]);
      expect(line.lyrics, 'Semente que brota');
      expect(line.chords, ['G', 'D/F#', 'Em']);
    });

    test('texto antes do primeiro acorde e linha só de acordes', () {
      final lines = ChordSheet.parse('Na [C]terra\n[G] [D]\n');
      expect(lines[0].segments.first, const SheetSegment(text: 'Na '));
      expect(lines[1].hasLyrics, isFalse);
      expect(lines[1].chords, ['G', 'D']);
      expect(lines[2].isEmpty, isTrue);
    });
  });

  group('normalize (acordes na linha de cima)', () {
    test('encaixa cada acorde na coluna da letra', () {
      const pasted =
          'G           D/F#     Em\n'
          'Semente que brota no chão\n'
          'C         D\n'
          'Cresce na luz';
      expect(
        ChordSheet.normalize(pasted),
        '[G]Semente que [D/F#]brota no [Em]chão\n'
        '[C]Cresce na [D]luz',
      );
    });

    test('acorde depois do fim da letra e linha só de acordes', () {
      const pasted = 'Intro: \n| G  D | Em  C | (2x)\n\nA      D\nFim do dia';
      final result = ChordSheet.normalize(pasted);
      expect(result, contains('[G] [D] [Em] [C]'));
      expect(result, endsWith('[A]Fim do [D]dia'));
    });

    test('acorde além do tamanho da linha de letra', () {
      expect(ChordSheet.normalize('G       C\nVem'), '[G]Vem     [C]');
    });

    test('não mexe em letra comum nem no formato do app', () {
      const text = 'A graça chegou\n[G]Já está no [C]formato';
      expect(ChordSheet.normalize(text), text);
    });
  });

  test('transpõe só os acordes', () {
    expect(
      ChordSheet.transpose('[G]Luz [D/F#]do [Em7]dia', 2, flats: false),
      '[A]Luz [E/G#]do [F#m7]dia',
    );
    expect(ChordSheet.transpose('[G]Luz', 0, flats: true), '[G]Luz');
    // Marcas que não são acorde ficam como estão.
    expect(ChordSheet.transpose('[N.C.]Luz', 1, flats: false), '[N.C.]Luz');
  });

  test('letra sem acordes', () {
    expect(ChordSheet.lyricsOf('[G]Luz [D]do dia\n[C]'), 'Luz do dia\n');
  });
}
