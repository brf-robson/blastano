import 'dart:typed_data';

import 'package:blastano/features/bible/data/bible_database.dart';
import 'package:blastano/features/bible/data/bible_importer.dart';
import 'package:blastano/features/bible/domain/bible_translation.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// Banco em memória, novo a cada teste.
BibleDatabase memoryDatabase() => BibleDatabase(NativeDatabase.memory());

BibleTranslation testTranslation(String id, {int version = 1}) =>
    BibleTranslation(
      id: id,
      abbreviation: id.toUpperCase(),
      name: 'Tradução $id',
      license: 'Domínio público',
      attribution: 'Crédito $id',
      sourceUrl: 'https://example.org/$id',
      contentVersion: version,
    );

/// Pacotes pequenos em memória (João 3, Salmo 23 com título, Gênesis 1).
class FakePackageSource implements BiblePackageSource {
  FakePackageSource({this.versions = const {'aaa': 1, 'bbb': 1}});

  final Map<String, int> versions;
  int loads = 0;

  static const _a = <PackageVerse>[
    (
      book: 1,
      chapter: 1,
      verse: 1,
      text: 'No princípio criou Deus os céus e a terra.',
    ),
    (book: 19, chapter: 23, verse: 0, text: 'Salmo de Davi.'),
    (
      book: 19,
      chapter: 23,
      verse: 1,
      text: 'O SENHOR é meu pastor; nada me faltará.',
    ),
    (
      book: 43,
      chapter: 3,
      verse: 16,
      text: 'Porque Deus amou o mundo de tal maneira que deu seu Filho unigênito.',
    ),
    (
      book: 43,
      chapter: 3,
      verse: 17,
      text: 'Porque Deus não enviou seu Filho ao mundo para condenar.',
    ),
  ];

  static const _b = <PackageVerse>[
    (
      book: 43,
      chapter: 3,
      verse: 16,
      text: 'Porque Deus tanto amou o mundo que deu o seu Filho Unigênito.',
    ),
    (
      book: 43,
      chapter: 3,
      verse: 17,
      text: 'Pois Deus enviou o seu Filho ao mundo, não para condenar.',
    ),
  ];

  @override
  Future<List<BiblePackage>> packages() async => [
    for (final entry in versions.entries)
      BiblePackage(
        translation: testTranslation(entry.key, version: entry.value),
        file: entry.key,
      ),
  ];

  @override
  Future<Uint8List> load(BiblePackage package) async {
    loads++;
    return encodeBiblePackage(package.file == 'aaa' ? _a : _b);
  }
}
