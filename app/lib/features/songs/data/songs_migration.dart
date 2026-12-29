import 'package:drift/drift.dart';

import 'migration_backup.dart';
import 'song_id.dart';
import 'songs_database.steps.dart';

/// Criação e atualização do banco do repertório.
MigrationStrategy songsMigration(GeneratedDatabase db) => MigrationStrategy(
  onCreate: (m) async {
    (await MigrationBackup.of(db))?.keepAsOrphan();
    await m.createAll();
  },
  onUpgrade: (m, from, to) => _upgrade(db, m, from, to),
  beforeOpen: (details) async {
    await db.customStatement('PRAGMA foreign_keys = ON');
    // Chegar aqui com um banco que já existia prova que ele está na versão
    // atual: a migração, se houve, foi confirmada.
    if (!details.wasCreated) (await MigrationBackup.of(db))?.discard();
  },
);

Future<void> _upgrade(
  GeneratedDatabase db,
  Migrator m,
  int from,
  int to,
) async {
  // O Drift também chama onUpgrade quando o arquivo é mais novo que o app e,
  // se nada falhar, grava a versão menor por cima.
  if (from > to) {
    throw const SongsDatabaseException(
      'O repertório deste aparelho foi gravado por uma versão mais nova do '
      'app. Atualize o app para abrir as músicas. Nada foi alterado.',
    );
  }

  await (await MigrationBackup.of(db))?.create(from);

  // Recriar `songs` com as chaves ligadas apagaria os blocos em cascata, e o
  // PRAGMA não tem efeito dentro da transação. O beforeOpen religa.
  await db.customStatement('PRAGMA foreign_keys = OFF');
  try {
    // O Drift não abre transação sozinho em migrações. A versão é gravada
    // aqui dentro, para dados e versão mudarem juntos; o Drift também a
    // grava, mas ignora uma falha nesse comando.
    await db.transaction(() async {
      await _steps(m, from, to);
      await db.customStatement('PRAGMA user_version = $to');
    });
  } on Object catch (error) {
    throw SongsDatabaseException(
      'Não foi possível atualizar o repertório. As músicas continuam '
      'guardadas como estavam. Feche o app e abra de novo.',
      error,
    );
  }
}

final OnUpgrade _steps = stepByStep(from1To2: _songIdsToUuid);

/// Versão 2: o id das músicas passa de número sequencial para UUID.
Future<void> _songIdsToUuid(Migrator m, Schema2 schema) async {
  final db = m.database;
  final before = await _countRows(db);

  // O mapa é sorteado uma vez só e usado nas duas tabelas.
  await db.customStatement(
    'CREATE TEMP TABLE song_id_map '
    '(old_id INTEGER PRIMARY KEY, new_id TEXT NOT NULL UNIQUE)',
  );
  for (final row in await db.customSelect('SELECT id FROM songs').get()) {
    await db.customStatement('INSERT INTO song_id_map VALUES (?, ?)', [
      row.read<int>('id'),
      newSongId(),
    ]);
  }

  await m.alterTable(
    TableMigration(
      schema.songs,
      columnTransformer: {
        schema.songs.id: const CustomExpression<String>(
          '(SELECT new_id FROM song_id_map WHERE old_id = songs.id)',
        ),
      },
    ),
  );
  await m.alterTable(
    TableMigration(
      schema.songSections,
      columnTransformer: {
        schema.songSections.songId: const CustomExpression<String>(
          '(SELECT new_id FROM song_id_map '
          'WHERE old_id = song_sections.song_id)',
        ),
      },
    ),
  );
  await db.customStatement('DROP TABLE song_id_map');

  // Exceções, e não assert: a conferência vale também na versão publicada.
  if (await _countRows(db) != before) {
    throw StateError('A quantidade de músicas ou blocos mudou na migração.');
  }
  final broken = await db.customSelect('PRAGMA foreign_key_check').get();
  if (broken.isNotEmpty) {
    throw StateError('Há blocos sem música depois da migração.');
  }
}

Future<({int songs, int sections})> _countRows(
  DatabaseConnectionUser db,
) async {
  final row = await db
      .customSelect(
        'SELECT (SELECT COUNT(*) FROM songs) AS songs, '
        '(SELECT COUNT(*) FROM song_sections) AS sections',
      )
      .getSingle();
  return (songs: row.read<int>('songs'), sections: row.read<int>('sections'));
}
