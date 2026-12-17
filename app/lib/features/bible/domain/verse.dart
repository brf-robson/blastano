import 'bible_book.dart';

/// Endereço de um versículo (ou de um capítulo, com [verse] nulo).
///
/// Independe de tradução: o mesmo endereço serve para comparar versões e
/// para guardar favoritos e anotações.
class VerseRef implements Comparable<VerseRef> {
  const VerseRef(this.book, this.chapter, [this.verse]);

  /// Id do livro (1 = Gênesis … 66 = Apocalipse).
  final int book;
  final int chapter;
  final int? verse;

  BibleBook get bibleBook => BibleBooks.byId(book);

  /// O capítulo deste endereço, sem versículo.
  VerseRef get chapterRef => VerseRef(book, chapter);

  VerseRef withVerse(int? verse) => VerseRef(book, chapter, verse);

  /// "João 3:16" ou "João 3".
  String get label =>
      '${bibleBook.name} $chapter${verse == null ? '' : ':$verse'}';

  /// "Jo 3:16" ou "Jo 3".
  String get shortLabel =>
      '${bibleBook.abbreviation} $chapter${verse == null ? '' : ':$verse'}';

  /// Capítulo seguinte (passa para o próximo livro), ou `null` no fim.
  VerseRef? get nextChapter {
    if (chapter < bibleBook.chapterCount) return VerseRef(book, chapter + 1);
    if (book < BibleBooks.all.length) return VerseRef(book + 1, 1);
    return null;
  }

  /// Capítulo anterior (volta ao livro anterior), ou `null` no início.
  VerseRef? get previousChapter {
    if (chapter > 1) return VerseRef(book, chapter - 1);
    if (book > 1) {
      final previous = BibleBooks.byId(book - 1);
      return VerseRef(previous.id, previous.chapterCount);
    }
    return null;
  }

  @override
  int compareTo(VerseRef other) {
    final byBook = book.compareTo(other.book);
    if (byBook != 0) return byBook;
    final byChapter = chapter.compareTo(other.chapter);
    if (byChapter != 0) return byChapter;
    return (verse ?? 0).compareTo(other.verse ?? 0);
  }

  @override
  bool operator ==(Object other) =>
      other is VerseRef &&
      other.book == book &&
      other.chapter == chapter &&
      other.verse == verse;

  @override
  int get hashCode => Object.hash(book, chapter, verse);

  @override
  String toString() => shortLabel;
}

/// Um versículo de uma tradução.
class Verse {
  const Verse({
    required this.translationId,
    required this.ref,
    required this.text,
  });

  final String translationId;

  /// Endereço completo; [VerseRef.verse] é 0 no título do capítulo (os
  /// títulos dos Salmos, quando a tradução os tem).
  final VerseRef ref;
  final String text;

  int get number => ref.verse!;
  bool get isTitle => number == 0;

  @override
  bool operator ==(Object other) =>
      other is Verse &&
      other.translationId == translationId &&
      other.ref == ref &&
      other.text == text;

  @override
  int get hashCode => Object.hash(translationId, ref, text);
}
