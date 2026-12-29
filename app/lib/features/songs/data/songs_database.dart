import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'songs_migration.dart';

part 'songs_database.g.dart';

/// Músicas do repertório.
@DataClassName('SongRow')
class Songs extends Table {
  /// UUID v4 em texto: não se repete entre aparelhos, o que a
  /// sincronização da Etapa 2.3 exige.
  TextColumn get id => text()();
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

  @override
  Set<Column> get primaryKey => {id};
}

/// Blocos da letra (Verso, Refrão…), na ordem de [position].
@DataClassName('SongSectionRow')
class SongSections extends Table {
  TextColumn get songId =>
      text().references(Songs, #id, onDelete: KeyAction.cascade)();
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => songsMigration(this);
}
