import 'dart:async';
import 'dart:convert';
import 'dart:io' show GZipCodec;
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../domain/bible_translation.dart';
import 'bible_database.dart';

/// Lista de traduções que vêm no app, com licença e arquivo de cada uma.
const bibleManifestAsset = 'assets/bible/translations.json';

/// Uma tradução descrita no manifesto, ainda não importada.
class BiblePackage {
  const BiblePackage({required this.translation, required this.file});

  factory BiblePackage.fromJson(Map<String, Object?> json) => BiblePackage(
    file: json['file']! as String,
    translation: BibleTranslation(
      id: json['id']! as String,
      abbreviation: json['abbreviation']! as String,
      name: json['name']! as String,
      license: json['license']! as String,
      attribution: json['attribution']! as String,
      sourceUrl: json['sourceUrl']! as String,
      contentVersion: json['contentVersion']! as int,
    ),
  );

  final BibleTranslation translation;

  /// Caminho do `.tsv.gz` (ver `tools/bible/build_bible_assets.py`).
  final String file;
}

/// De onde vêm o manifesto e os pacotes. No app, dos assets; nos testes,
/// da memória.
abstract interface class BiblePackageSource {
  Future<List<BiblePackage>> packages();
  Future<Uint8List> load(BiblePackage package);
}

class AssetBiblePackageSource implements BiblePackageSource {
  AssetBiblePackageSource([AssetBundle? bundle])
    : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  @override
  Future<List<BiblePackage>> packages() async {
    final json = jsonDecode(await _bundle.loadString(bibleManifestAsset));
    return [
      for (final entry
          in (json as Map<String, Object?>)['translations']! as List<Object?>)
        BiblePackage.fromJson(entry! as Map<String, Object?>),
    ];
  }

  @override
  Future<Uint8List> load(BiblePackage package) async {
    final data = await _bundle.load(package.file);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}

/// Coloca no banco as traduções do manifesto que ainda não estão lá (ou
/// que mudaram de versão). Roda na abertura; quando nada mudou, só lê a
/// tabela de traduções.
class BibleImporter {
  BibleImporter(this._db, this._source, {PackageDecoder? decoder})
    : _decode = decoder ?? decodeInBackground;

  final BibleDatabase _db;
  final BiblePackageSource _source;
  final PackageDecoder _decode;

  Future<void> ensureInstalled() async {
    final packages = await _source.packages();
    final installed = {
      for (final row in await _db.select(_db.translations).get())
        row.id: row.contentVersion,
    };

    for (final (index, package) in packages.indexed) {
      final translation = package.translation;
      if (installed[translation.id] == translation.contentVersion) continue;

      final rows = await _decode(await _source.load(package));
      await _install(translation, index, rows);
    }
  }

  Future<void> _install(
    BibleTranslation translation,
    int sortOrder,
    List<PackageVerse> rows,
  ) {
    final id = translation.id;
    return _db.transaction(() async {
      await _db.customStatement(
        'DELETE FROM verses_fts WHERE translation_id = ?',
        [id],
      );
      await (_db.delete(
        _db.verses,
      )..where((v) => v.translationId.equals(id))).go();
      await _db
          .into(_db.translations)
          .insertOnConflictUpdate(
            TranslationsCompanion.insert(
              id: id,
              abbreviation: translation.abbreviation,
              name: translation.name,
              license: translation.license,
              attribution: translation.attribution,
              sourceUrl: translation.sourceUrl,
              contentVersion: translation.contentVersion,
              bundled: Value(translation.bundled),
              sortOrder: Value(sortOrder),
            ),
          );
      await _db.batch((batch) {
        batch.insertAll(_db.verses, [
          for (final row in rows)
            VersesCompanion.insert(
              translationId: id,
              book: row.book,
              chapter: row.chapter,
              verse: row.verse,
              content: row.text,
            ),
        ]);
      });
      // Títulos (versículo 0) não entram na busca.
      await _db.customStatement(
        'INSERT INTO verses_fts (content, translation_id, book, chapter, verse) '
        'SELECT content, translation_id, book, chapter, verse FROM verses '
        'WHERE translation_id = ? AND verse > 0',
        [id],
      );
    });
  }
}

/// Lê os bytes de um pacote e devolve as linhas.
typedef PackageDecoder = FutureOr<List<PackageVerse>> Function(Uint8List bytes);

/// Descompactar e separar 31 mil linhas fica fora da thread da tela.
Future<List<PackageVerse>> decodeInBackground(Uint8List bytes) =>
    Isolate.run(() => decodeBiblePackage(bytes));

/// Uma linha do pacote: livro, capítulo, versículo e texto.
typedef PackageVerse = ({int book, int chapter, int verse, String text});

/// Lê um pacote `.tsv.gz` (uma linha por versículo, separada por TAB).
List<PackageVerse> decodeBiblePackage(Uint8List bytes) {
  final text = utf8.decode(GZipCodec().decode(bytes));
  final rows = <PackageVerse>[];
  for (final line in const LineSplitter().convert(text)) {
    if (line.isEmpty) continue;
    final parts = line.split('\t');
    if (parts.length != 4) {
      throw FormatException('Linha inválida no pacote da Bíblia', line);
    }
    rows.add((
      book: int.parse(parts[0]),
      chapter: int.parse(parts[1]),
      verse: int.parse(parts[2]),
      text: parts[3],
    ));
  }
  return rows;
}

/// Monta um pacote `.tsv.gz` (usado nos testes).
Uint8List encodeBiblePackage(Iterable<PackageVerse> rows) {
  final text = rows
      .map((r) => '${r.book}\t${r.chapter}\t${r.verse}\t${r.text}\n')
      .join();
  return Uint8List.fromList(GZipCodec().encode(utf8.encode(text)));
}
