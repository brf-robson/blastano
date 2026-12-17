import 'package:blastano/features/songs/domain/chord.dart';
import 'package:flutter_test/flutter_test.dart';

String up(String chord, int semitones, {bool flats = false}) =>
    Chord.tryParse(chord)!.transpose(semitones, flats: flats).toString();

void main() {
  group('Chord.tryParse', () {
    test('lê fundamental, qualidade e baixo', () {
      final chord = Chord.tryParse('F#m7(b5)/C')!;
      expect(chord.root, 'F#');
      expect(chord.quality, 'm7(b5)');
      expect(chord.bass, 'C');
      expect(chord.isMinor, isTrue);
    });

    test('aceita a escrita das cifras brasileiras', () {
      for (final text in [
        'G',
        'Em',
        'C7M',
        'D/F#',
        'Bb',
        'A(9)',
        'Dsus4',
        'E°',
        'Bº',
        'C7/9',
        'Am7',
        'G7+',
        'Cadd9',
        'Ebmaj7',
        'A4',
        'Db',
        'C#m',
        'B♭',
        'F♯m',
      ]) {
        expect(Chord.tryParse(text), isNotNull, reason: text);
      }
    });

    test('recusa palavras comuns da letra', () {
      for (final text in [
        'Amor',
        'Deus',
        'Bem',
        'Cristo',
        'Glória',
        'Ama',
        'Dá',
        'Fé',
        'H',
        'graça',
        '',
        'Em7x',
      ]) {
        expect(Chord.tryParse(text), isNull, reason: text);
      }
    });
  });

  group('transposição', () {
    test('sobe e desce meio tom mantendo a qualidade e o baixo', () {
      expect(up('G', 1), 'G#');
      expect(up('G', 1, flats: true), 'Ab');
      expect(up('Em7', 2), 'F#m7');
      expect(up('D/F#', -2, flats: true), 'C/E');
      expect(up('B', 1), 'C');
      expect(up('C', -1), 'B');
      expect(up('A(9)', 3), 'C(9)');
      expect(up('Bb7M', 2), 'C7M');
    });

    test('zero semitons não muda a grafia original', () {
      expect(up('Db', 0), 'Db');
      expect(up('A#m', 12), 'A#m');
    });

    test('12 semitons voltam ao mesmo acorde', () {
      final chord = Chord.tryParse('F#m7')!;
      expect(
        chord.transpose(5, flats: false).transpose(7, flats: false),
        chord,
      );
    });
  });

  group('MusicalKey', () {
    test('lê só tons maiores e menores', () {
      expect(MusicalKey.tryParse('G'), const MusicalKey(7));
      expect(MusicalKey.tryParse('Bbm'), const MusicalKey(10, minor: true));
      expect(MusicalKey.tryParse('G7'), isNull);
      expect(MusicalKey.tryParse('D/F#'), isNull);
      expect(MusicalKey.tryParse(null), isNull);
    });

    test('escreve cada tom com a armadura mais simples', () {
      expect(MusicalKey.all.take(12).map((k) => k.name), [
        'C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B', //
      ]);
      expect(MusicalKey.all.skip(12).map((k) => k.name), [
        'Cm', 'C#m', 'Dm', 'Ebm', 'Em', 'Fm', 'F#m', 'Gm', 'G#m', 'Am', //
        'Bbm', 'Bm',
      ]);
    });

    test('distância mais curta entre tons', () {
      const g = MusicalKey(7);
      expect(const MusicalKey(9).semitonesFrom(g), 2); // A
      expect(const MusicalKey(5).semitonesFrom(g), -2); // F
      expect(const MusicalKey(1).semitonesFrom(g), 6); // Db
    });

    test('grafia segue o tom de destino', () {
      expect(flatsFor(targetKey: const MusicalKey(5), semitones: 1), isTrue);
      expect(flatsFor(targetKey: const MusicalKey(2), semitones: -1), isFalse);
      expect(flatsFor(semitones: -1), isTrue);
      expect(flatsFor(semitones: 1), isFalse);
    });
  });
}
