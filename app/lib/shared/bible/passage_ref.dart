import 'bible_book.dart';

/// Uma passagem dentro de um só capítulo: o capítulo inteiro, um versículo
/// ou um intervalo.
///
/// Guarda só o endereço, sem a tradução. O construtor não confere os
/// números: use [isValid] antes de gravar ou de mostrar o [label].
class PassageRef {
  /// O capítulo inteiro.
  const PassageRef.chapter(this.book, this.chapter)
    : verseStart = null,
      verseEnd = null;

  /// Os versículos de [verseStart] a [verseEnd]; iguais, um só versículo.
  const PassageRef.verses(
    this.book,
    this.chapter,
    int this.verseStart,
    int this.verseEnd,
  );

  /// Com os valores como vieram do banco.
  const PassageRef.raw(this.book, this.chapter, this.verseStart, this.verseEnd);

  /// O maior capítulo, o Salmo 119, tem 176 versículos.
  static const maxVerse = 176;

  /// Id do livro (1 = Gênesis … 66 = Apocalipse).
  final int book;
  final int chapter;

  /// Primeiro e último versículo; os dois nulos no capítulo inteiro.
  final int? verseStart;
  final int? verseEnd;

  /// O livro e o capítulo existem, e o intervalo está completo e em ordem.
  ///
  /// Não garante que o capítulo tenha tantos versículos: isso depende da
  /// tradução.
  bool get isValid {
    if (book < 1 || book > BibleBooks.all.length) return false;
    if (chapter < 1 || chapter > bibleBook.chapterCount) return false;
    final start = verseStart;
    final end = verseEnd;
    if (start == null || end == null) return start == end;
    return start >= 1 && end >= start && end <= maxVerse;
  }

  BibleBook get bibleBook => BibleBooks.byId(book);

  bool get isWholeChapter => verseStart == null;

  /// "João 3", "João 3:16" ou "João 3:16-18".
  String get label {
    final chapterLabel = '${bibleBook.name} $chapter';
    if (isWholeChapter) return chapterLabel;
    return verseStart == verseEnd
        ? '$chapterLabel:$verseStart'
        : '$chapterLabel:$verseStart-$verseEnd';
  }

  @override
  bool operator ==(Object other) =>
      other is PassageRef &&
      other.book == book &&
      other.chapter == chapter &&
      other.verseStart == verseStart &&
      other.verseEnd == verseEnd;

  @override
  int get hashCode => Object.hash(book, chapter, verseStart, verseEnd);

  @override
  String toString() => 'PassageRef($book, $chapter, $verseStart, $verseEnd)';
}
