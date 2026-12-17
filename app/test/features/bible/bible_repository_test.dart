import 'package:blastano/features/bible/data/bible_database.dart';
import 'package:blastano/features/bible/data/bible_importer.dart';
import 'package:blastano/features/bible/data/drift_bible_repository.dart';
import 'package:blastano/features/bible/domain/verse.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bible_test_data.dart';

void main() {
  late BibleDatabase db;
  late DriftBibleRepository repository;
  late FakePackageSource source;

  setUp(() async {
    db = memoryDatabase();
    repository = DriftBibleRepository(db);
    source = FakePackageSource();
    await BibleImporter(db, source).ensureInstalled();
  });

  tearDown(() => db.close());

  test('importa as traduções na ordem do manifesto', () async {
    final translations = await repository.translations();
    expect(translations.map((t) => t.id), ['aaa', 'bbb']);
    expect(translations.first.attribution, 'Crédito aaa');
  });

  test('não reimporta o que já está instalado', () async {
    await BibleImporter(db, source).ensureInstalled();
    expect(source.loads, 2);
  });

  test('reimporta uma tradução quando a versão do pacote muda', () async {
    final updated = FakePackageSource(versions: {'aaa': 1, 'bbb': 2});
    await BibleImporter(db, updated).ensureInstalled();
    expect(updated.loads, 1);
    final verses = await repository.chapter('bbb', const VerseRef(43, 3));
    expect(verses, hasLength(2));
    expect(await repository.search('bbb', 'tanto'), hasLength(1));
  });

  test('lê um capítulo com o título do salmo como versículo 0', () async {
    final verses = await repository.chapter('aaa', const VerseRef(19, 23));
    expect(verses.map((v) => v.number), [0, 1]);
    expect(verses.first.isTitle, isTrue);
    expect(await repository.verseCount('aaa', const VerseRef(19, 23)), 1);
    expect(await repository.verseCount('aaa', const VerseRef(43, 3)), 17);
  });

  test('o mesmo endereço lê duas traduções (comparador)', () async {
    final a = await repository.chapter('aaa', const VerseRef(43, 3));
    final b = await repository.chapter('bbb', const VerseRef(43, 3));
    expect(a.map((v) => v.ref), b.map((v) => v.ref));
    expect(a.first.text, isNot(b.first.text));
  });

  test('busca sem diferenciar acentos e com prefixo', () async {
    final hits = await repository.search('aaa', 'principio');
    expect(hits.single.verse.ref, const VerseRef(1, 1, 1));
    expect(hits.single.snippet, contains('[princípio]'));

    final prefix = await repository.search('aaa', 'deus am');
    expect(prefix.single.verse.ref, const VerseRef(43, 3, 16));

    expect(await repository.search('aaa', 'Salmo de Davi'), isEmpty);
    expect(await repository.search('aaa', '"*"'), isEmpty);
    expect(await repository.search('bbb', 'princípio'), isEmpty);
  });

  test('favoritos e anotações valem para todas as traduções', () async {
    const ref = VerseRef(43, 3, 16);
    await repository.setFavorite(ref, favorite: true);
    await repository.saveNote(ref, '  Versículo do batismo  ');

    final favorites = await repository.watchFavorites().first;
    expect(favorites.single.ref, ref);
    final notes = await repository.watchNotes().first;
    expect(notes.single.text, 'Versículo do batismo');

    await repository.setFavorite(ref, favorite: false);
    await repository.saveNote(ref, '   ');
    expect(await repository.watchFavorites().first, isEmpty);
    expect(await repository.watchNotes().first, isEmpty);
  });
}
