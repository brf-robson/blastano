import 'package:blastano/shared/bible/bible_book.dart';
import 'package:blastano/shared/bible/passage_ref.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rótulo de capítulo, versículo e intervalo', () {
    expect(const PassageRef.chapter(19, 23).label, 'Salmos 23');
    expect(const PassageRef.verses(43, 3, 16, 16).label, 'João 3:16');
    expect(const PassageRef.verses(43, 3, 16, 18).label, 'João 3:16-18');
  });

  test('aceita o primeiro e o último capítulo de cada livro', () {
    for (final book in BibleBooks.all) {
      expect(PassageRef.chapter(book.id, 1).isValid, isTrue);
      expect(PassageRef.chapter(book.id, book.chapterCount).isValid, isTrue);
      expect(PassageRef.chapter(book.id, 0).isValid, isFalse);
      expect(
        PassageRef.chapter(book.id, book.chapterCount + 1).isValid,
        isFalse,
      );
    }
  });

  test('recusa livro que não existe', () {
    expect(const PassageRef.chapter(0, 1).isValid, isFalse);
    expect(const PassageRef.chapter(67, 1).isValid, isFalse);
  });

  test('confere o intervalo de versículos', () {
    expect(const PassageRef.verses(19, 119, 1, 176).isValid, isTrue);
    expect(const PassageRef.verses(43, 3, 16, 16).isValid, isTrue);
    expect(const PassageRef.verses(43, 3, 18, 16).isValid, isFalse);
    expect(const PassageRef.verses(43, 3, 0, 2).isValid, isFalse);
    expect(const PassageRef.verses(19, 119, 1, 177).isValid, isFalse);
    expect(const PassageRef.raw(43, 3, 16, null).isValid, isFalse);
    expect(const PassageRef.raw(43, 3, null, 16).isValid, isFalse);
  });
}
