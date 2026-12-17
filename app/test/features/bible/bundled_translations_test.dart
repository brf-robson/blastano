import 'package:blastano/features/bible/data/bible_importer.dart';
import 'package:blastano/features/bible/data/drift_bible_repository.dart';
import 'package:blastano/features/bible/domain/bible_book.dart';
import 'package:blastano/features/bible/domain/verse.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bible_test_data.dart';

/// Confere os pacotes que vão dentro do app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('as traduções do app estão completas e com licença', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final source = AssetBiblePackageSource();
    await BibleImporter(db, source).ensureInstalled();
    final repository = DriftBibleRepository(db);

    final translations = await repository.translations();
    expect(translations.map((t) => t.id), ['blivre', 'jfaal']);
    for (final translation in translations) {
      expect(translation.attribution, isNotEmpty);
      expect(translation.license, contains('CC BY'));

      final id = translation.id;
      final perBook = await db
          .customSelect(
            'SELECT book, COUNT(DISTINCT chapter) AS chapters, '
            'SUM(verse > 0) AS verses FROM verses '
            'WHERE translation_id = ? GROUP BY book ORDER BY book',
            variables: [Variable.withString(id)],
          )
          .get();
      expect(perBook, hasLength(66), reason: id);
      for (final row in perBook) {
        final book = BibleBooks.byId(row.read<int>('book'));
        expect(
          row.read<int>('chapters'),
          book.chapterCount,
          reason: '$id $book',
        );
      }
      final total = perBook.fold<int>(0, (s, r) => s + r.read<int>('verses'));
      expect(total, 31102, reason: id);
    }

    final john = await repository.chapter('blivre', const VerseRef(43, 3));
    expect(john[15].text, startsWith('Porque Deus amou'));
    final psalm = await repository.chapter('blivre', const VerseRef(19, 23));
    expect(psalm.first.isTitle, isTrue);
    expect(await repository.search('jfaal', 'unigenito'), isNotEmpty);
  });
}
