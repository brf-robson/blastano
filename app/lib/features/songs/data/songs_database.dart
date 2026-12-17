import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'songs_database.g.dart';

/// Músicas do repertório.
@DataClassName('SongRow')
class Songs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get artist => text().withDefault(const Constant(''))();

  /// Tom original como escrito (`G`, `Em`); nulo se não informado.
  TextColumn get originalKey => text().nullable()();
  IntColumn get bpm => integer().nullable()();

  /// Título e artista sem acentos e em minúsculas, para a busca.
  TextColumn get searchKey => text()();

  /// Título sem acentos, para ordenar ("Água" junto do "A").
  TextColumn get sortKey => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Blocos da letra (Verso, Refrão…), na ordem de [position].
@DataClassName('SongSectionRow')
class SongSections extends Table {
  IntColumn get songId =>
      integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get type => text()();

  /// Letra com os acordes entre colchetes.
  TextColumn get content => text()();

  @override
  Set<Column> get primaryKey => {songId, position};
}

/// Banco do repertório (SQLite, via Drift).
///
/// Fica num arquivo separado do banco da Bíblia: os textos bíblicos são
/// reinstaláveis a partir do app, as músicas são dados da igreja e vão
/// ser sincronizadas com a nuvem na Etapa 2.3.
@DriftDatabase(tables: [Songs, SongSections])
class SongsDatabase extends _$SongsDatabase {
  SongsDatabase(super.executor);

  factory SongsDatabase.open() => SongsDatabase(
    driftDatabase(
      name: 'blastano_musicas',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    ),
  );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
