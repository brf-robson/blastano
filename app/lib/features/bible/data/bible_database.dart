import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'bible_database.g.dart';

/// Traduções instaladas.
@DataClassName('TranslationRow')
class Translations extends Table {
  TextColumn get id => text()();
  TextColumn get abbreviation => text()();
  TextColumn get name => text()();
  TextColumn get license => text()();
  TextColumn get attribution => text()();
  TextColumn get sourceUrl => text()();
  IntColumn get contentVersion => integer()();
  BoolColumn get bundled => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Texto de todas as traduções numa só tabela. A chave (tradução, livro,
/// capítulo, versículo) permite ler duas versões lado a lado com a mesma
/// consulta. Versículo 0 guarda o título do capítulo.
@DataClassName('VerseRow')
class Verses extends Table {
  TextColumn get translationId => text().references(Translations, #id)();
  IntColumn get book => integer()();
  IntColumn get chapter => integer()();
  IntColumn get verse => integer()();
  TextColumn get content => text()();

  @override
  Set<Column> get primaryKey => {translationId, book, chapter, verse};

  @override
  bool get withoutRowId => true;
}

/// Favoritos: valem para o versículo em qualquer tradução.
@DataClassName('FavoriteRow')
class Favorites extends Table {
  IntColumn get book => integer()();
  IntColumn get chapter => integer()();
  IntColumn get verse => integer()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {book, chapter, verse};
}

/// Anotações pessoais, uma por versículo.
@DataClassName('NoteRow')
class Notes extends Table {
  IntColumn get book => integer()();
  IntColumn get chapter => integer()();
  IntColumn get verse => integer()();
  TextColumn get content => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {book, chapter, verse};
}

/// Banco local do Blastáno (SQLite, via Drift).
///
/// Além das tabelas acima há `verses_fts`, um índice FTS5 do texto para a
/// busca por palavras (sem diferenciar acentos). Ele é criado aqui e
/// preenchido pelo importador junto com `verses`.
@DriftDatabase(tables: [Translations, Verses, Favorites, Notes])
class BibleDatabase extends _$BibleDatabase {
  BibleDatabase(super.executor);

  /// Banco na pasta de dados do app (não em Documentos, que no Windows
  /// costuma ser sincronizada pelo OneDrive). As consultas rodam numa
  /// isolate de fundo.
  factory BibleDatabase.open() => BibleDatabase(
    driftDatabase(
      name: 'blastano',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    ),
  );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        "CREATE VIRTUAL TABLE verses_fts USING fts5("
        "content, translation_id UNINDEXED, book UNINDEXED, "
        "chapter UNINDEXED, verse UNINDEXED, "
        "tokenize = 'unicode61 remove_diacritics 2')",
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
