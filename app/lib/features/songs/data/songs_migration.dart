import 'package:drift/drift.dart';

import '../domain/songs_database_exception.dart';
import 'migration_backup.dart';
import 'song_id.dart';
import 'songs_database.steps.dart';
import 'songs_errors.dart';

/// Criação e atualização do banco do repertório.
MigrationStrategy songsMigration(GeneratedDatabase db) {
  var completedV1 = false;
  return MigrationStrategy(
    onCreate: (m) async {
      // O Drift chama onCreate quando a versão gravada é 0. Quase sempre o
      // arquivo é novo, mas a versão 1 do app pode ter parado depois de criar
      // as tabelas e antes de gravar a versão.
      if (await _hasV1Tables(db)) {
        await _completeV1(db);
        await _upgrade(db, m, 1, db.schemaVersion, storedVersion: 0);
        completedV1 = true;
      } else {
        (await MigrationBackup.of(db))?.keepAsOrphan();
        await m.createAll();
      }
    },
    onUpgrade: (m, from, to) => _upgrade(db, m, from, to),
    beforeOpen: (details) async {
      await db.customStatement('PRAGMA foreign_keys = ON');
      // Chegar aqui com um banco que já existia prova que ele está na versão
      // atual: a migração, se houve, foi confirmada.
      if (!details.wasCreated || completedV1) {
        (await MigrationBackup.of(db))?.discard();
      }
    },
  );
}

/// O arquivo sem versão gravada tem as tabelas da versão 1 (id numérico)?
///
/// Lança [SongsDatabaseException], sem gravar nada, se as tabelas não forem
/// da versão 1 nem da atual.
Future<bool> _hasV1Tables(GeneratedDatabase db) async {
  final songs = await _columnType(db, 'songs', 'id');
  final sections = await _columnType(db, 'song_sections', 'song_id');
  // As tabelas são criadas nesta ordem: a de blocos pode faltar.
  switch ((songs, sections)) {
    case (null, null) || ('TEXT', null) || ('TEXT', 'TEXT'):
      return false;
    case ('INTEGER', null) || ('INTEGER', 'INTEGER'):
      return true;
    default:
      const error = SongsDatabaseException(
        'O arquivo do repertório está num formato que o app não reconhece. '
        'Nada foi alterado.',
        SongsCheckException('Tabelas sem versão e de formatos diferentes.'),
      );
      logSongsFailure('abertura', error);
      throw error;
  }
}

/// Tipo da coluna, ou `null` se a tabela ou a coluna não existe.
Future<String?> _columnType(
  GeneratedDatabase db,
  String table,
  String column,
) async {
  final row = await db
      .customSelect(
        'SELECT type FROM pragma_table_info(?) WHERE name = ?',
        variables: [Variable(table), Variable(column)],
      )
      .getSingleOrNull();
  return row?.read<String>('type');
}

/// Deixa pronto para migrar um arquivo que parou no meio da criação na
/// versão 1. As músicas que houver nele continuam lá.
Future<void> _completeV1(GeneratedDatabase db) async {
  await db.customStatement(
    'CREATE TABLE IF NOT EXISTS song_sections ('
    'song_id INTEGER NOT NULL REFERENCES songs (id) ON DELETE CASCADE, '
    'position INTEGER NOT NULL, type TEXT NOT NULL, content TEXT NOT NULL, '
    'PRIMARY KEY (song_id, position))',
  );
  // Sem músicas aqui, uma cópia antiga pode ser o único registro delas.
  if (await _countRows(db) == (songs: 0, sections: 0)) {
    (await MigrationBackup.of(db))?.keepAsOrphan();
  }
}

/// Leva o banco da versão [from] para a [to].
///
/// [storedVersion] é a versão gravada no arquivo, se for diferente de [from].
Future<void> _upgrade(
  GeneratedDatabase db,
  Migrator m,
  int from,
  int to, {
  int? storedVersion,
}) async {
  // O Drift também chama onUpgrade quando o arquivo é mais novo que o app e,
  // se nada falhar, grava a versão menor por cima.
  if (from > to) {
    throw const SongsDatabaseException(
      'O repertório deste aparelho foi gravado por uma versão mais nova do '
      'app. Atualize o app para abrir as músicas. Nada foi alterado.',
    );
  }

  await (await MigrationBackup.of(db))?.create(storedVersion ?? from);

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
    logSongsFailure('migração da versão $from para a $to', error);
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
    throw const SongsCheckException(
      'A quantidade de músicas ou blocos mudou na migração.',
    );
  }
  final broken = await db.customSelect('PRAGMA foreign_key_check').get();
  if (broken.isNotEmpty) {
    throw const SongsCheckException('Há blocos sem música depois da migração.');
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
