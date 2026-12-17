import 'package:drift/drift.dart';

import '../domain/bible_repository.dart';
import '../domain/bible_translation.dart';
import '../domain/verse.dart';
import '../domain/verse_marks.dart';
import 'bible_database.dart';

/// [BibleRepository] sobre o banco SQLite local.
class DriftBibleRepository implements BibleRepository {
  DriftBibleRepository(this._db);

  final BibleDatabase _db;

  @override
  Future<List<BibleTranslation>> translations() async {
    final query = _db.select(_db.translations)
      ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]);
    return [
      for (final row in await query.get())
        BibleTranslation(
          id: row.id,
          abbreviation: row.abbreviation,
          name: row.name,
          license: row.license,
          attribution: row.attribution,
          sourceUrl: row.sourceUrl,
          contentVersion: row.contentVersion,
          bundled: row.bundled,
        ),
    ];
  }

  @override
  Future<List<Verse>> chapter(String translationId, VerseRef chapter) async {
    final query = _db.select(_db.verses)
      ..where(
        (v) =>
            v.translationId.equals(translationId) &
            v.book.equals(chapter.book) &
            v.chapter.equals(chapter.chapter),
      )
      ..orderBy([(v) => OrderingTerm.asc(v.verse)]);
    return [
      for (final row in await query.get())
        Verse(
          translationId: row.translationId,
          ref: VerseRef(row.book, row.chapter, row.verse),
          text: row.content,
        ),
    ];
  }

  @override
  Future<int> verseCount(String translationId, VerseRef chapter) async {
    final last = _db.verses.verse.max();
    final query = _db.selectOnly(_db.verses)
      ..addColumns([last])
      ..where(
        _db.verses.translationId.equals(translationId) &
            _db.verses.book.equals(chapter.book) &
            _db.verses.chapter.equals(chapter.chapter),
      );
    final row = await query.getSingle();
    return row.read(last) ?? 0;
  }

  @override
  Future<List<SearchHit>> search(
    String translationId,
    String query, {
    int limit = 100,
  }) async {
    final match = _ftsQuery(query);
    if (match == null) return const [];
    final rows = await _db
        .customSelect(
          'SELECT book, chapter, verse, content, '
          "snippet(verses_fts, 0, '[', ']', '…', 24) AS snippet "
          'FROM verses_fts '
          'WHERE verses_fts MATCH ? AND translation_id = ? '
          'ORDER BY book, chapter, verse LIMIT ?',
          variables: [
            Variable.withString(match),
            Variable.withString(translationId),
            Variable.withInt(limit),
          ],
          readsFrom: {_db.verses},
        )
        .get();
    return [
      for (final row in rows)
        SearchHit(
          verse: Verse(
            translationId: translationId,
            ref: VerseRef(
              row.read<int>('book'),
              row.read<int>('chapter'),
              row.read<int>('verse'),
            ),
            text: row.read<String>('content'),
          ),
          snippet: row.read<String>('snippet'),
        ),
    ];
  }

  /// Transforma o que a pessoa digitou numa consulta FTS5 segura: cada
  /// palavra vira um termo entre aspas, e a última aceita prefixo
  /// ("amo" acha "amor"). Palavras entre aspas viram frase exata.
  static String? _ftsQuery(String input) {
    final words = RegExp(
      r'[\p{L}\p{N}]+',
      unicode: true,
    ).allMatches(input).map((m) => m.group(0)!).toList();
    if (words.isEmpty) return null;
    final exact = input.trim().startsWith('"');
    if (exact) return '"${words.join(' ')}"';
    return [
      for (final (i, word) in words.indexed)
        i == words.length - 1 ? '"$word"*' : '"$word"',
    ].join(' ');
  }

  @override
  Stream<List<FavoriteVerse>> watchFavorites() {
    final query = _db.select(_db.favorites)
      ..orderBy([(f) => OrderingTerm.desc(f.createdAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          FavoriteVerse(
            ref: VerseRef(row.book, row.chapter, row.verse),
            createdAt: row.createdAt,
          ),
      ],
    );
  }

  @override
  Future<void> setFavorite(VerseRef ref, {required bool favorite}) async {
    final verse = ref.verse!;
    if (favorite) {
      await _db
          .into(_db.favorites)
          .insertOnConflictUpdate(
            FavoritesCompanion.insert(
              book: ref.book,
              chapter: ref.chapter,
              verse: verse,
              createdAt: DateTime.now(),
            ),
          );
    } else {
      await (_db.delete(_db.favorites)..where(
            (f) =>
                f.book.equals(ref.book) &
                f.chapter.equals(ref.chapter) &
                f.verse.equals(verse),
          ))
          .go();
    }
  }

  @override
  Stream<List<VerseNote>> watchNotes() {
    final query = _db.select(_db.notes)
      ..orderBy([(n) => OrderingTerm.desc(n.updatedAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          VerseNote(
            ref: VerseRef(row.book, row.chapter, row.verse),
            text: row.content,
            updatedAt: row.updatedAt,
          ),
      ],
    );
  }

  @override
  Future<void> saveNote(VerseRef ref, String text) async {
    final verse = ref.verse!;
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      await (_db.delete(_db.notes)..where(
            (n) =>
                n.book.equals(ref.book) &
                n.chapter.equals(ref.chapter) &
                n.verse.equals(verse),
          ))
          .go();
      return;
    }
    await _db
        .into(_db.notes)
        .insertOnConflictUpdate(
          NotesCompanion.insert(
            book: ref.book,
            chapter: ref.chapter,
            verse: verse,
            content: trimmed,
            updatedAt: DateTime.now(),
          ),
        );
  }
}
