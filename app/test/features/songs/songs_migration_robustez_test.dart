import 'dart:io';

import 'package:blastano/features/songs/data/drift_song_repository.dart';
import 'package:blastano/features/songs/data/songs_database.dart';
import 'package:blastano/features/songs/domain/song.dart';
import 'package:blastano/features/songs/domain/songs_database_exception.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'songs_v1_files.dart';

// Robustez da migração 1→2 em arquivos temporários: dados difíceis, -wal
// pendente, trava de outra conexão e falta de espaço dada pelo SQLite.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  late File file;
  late File copy;
  late Dump before;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('blastano_robustez_');
    file = File('${dir.path}/m.sqlite');
    copy = File('${file.path}.copia-migracao');
    createV1(file.path, 300, letter: 300);
    before = Dump.of(file.path);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<Object?> open({void Function(Database)? setup}) async {
    final db = SongsDatabase(NativeDatabase(file, setup: setup));
    try {
      await db.customSelect('SELECT 1').get();
      return null;
    } on Object catch (error) {
      return error;
    } finally {
      await db.close();
    }
  }

  void expectMigrated(Dump want) {
    final now = Dump.of(file.path);
    expect(now.version, 2);
    expect(now.diff(want), isNull);
    expect(idProblem(now), isNull);
    expect(names(dir), ['m.sqlite']);
  }

  test(
    'dados difíceis: tudo igual campo a campo, e reabrir não grava',
    () async {
      expect(await open(), isNull);
      expectMigrated(before);
      final bytes = file.readAsBytesSync();
      for (var i = 0; i < 3; i++) {
        expect(await open(), isNull);
        expect(file.readAsBytesSync(), bytes);
        expect(names(dir), ['m.sqlite']);
      }
    },
  );

  test('dados que só estão no -wal migram e entram na cópia', () async {
    final live = Directory('${dir.path}/vivo')..createSync();
    final source = '${live.path}/m.sqlite';
    file.renameSync(source);
    final db = sqlite3.open(source)
      ..execute('PRAGMA journal_mode = WAL')
      ..execute('PRAGMA wal_autocheckpoint = 0')
      ..execute(
        "INSERT INTO songs VALUES (77777, 'no wal', '', NULL, NULL, 'n', 'n', 1, 1)",
      )
      ..execute(
        "INSERT INTO song_sections VALUES (77777, 0, 'verse', 'letra')",
      );
    final want = Dump.from(db);
    File(source).copySync(file.path);
    File('$source-wal').copySync('${file.path}-wal');
    db.close();
    live.deleteSync(recursive: true);

    // Sem espaço para migrar: a cópia feita antes fica à vista.
    expect(await open(setup: _full(20)), isA<SongsDatabaseException>());
    expect(Dump.of(copy.path).diff(want), isNull);
    expect(await open(), isNull);
    expectMigrated(want);
  });

  test('falta de espaço em qualquer ponto volta ao v1', () async {
    var failures = 0;
    for (var extra = 0; extra < 400; extra += 13) {
      final error = await open(setup: _full(extra));
      if (error == null) break;
      failures++;
      expect(error, isA<SongsDatabaseException>(), reason: '+$extra');
      final now = Dump.of(file.path);
      expect(now.version, 1);
      expect(now.diff(before), isNull, reason: '+$extra');
      expect(now.ids, before.ids);
      expect(Dump.of(copy.path).diff(before), isNull);
    }
    expect(failures, greaterThan(5));
    expect(await open(), isNull);
    expectMigrated(before);
  });

  for (final (name, sql) in [
    ('leitura', ['BEGIN', 'SELECT COUNT(*) FROM songs']),
    ('escrita', ['BEGIN IMMEDIATE']),
    ('exclusiva', ['BEGIN EXCLUSIVE']),
  ]) {
    test('trava de $name de outra conexão: não migra e nada muda', () async {
      final other = sqlite3.open(file.path);
      sql.forEach(other.select);
      expect(await open(), isNotNull);
      other
        ..execute('ROLLBACK')
        ..close();
      final now = Dump.of(file.path);
      expect(now.version, 1);
      expect(now.diff(before), isNull);
      expect(await open(), isNull);
      expectMigrated(before);
    });
  }

  test(
    'bloco órfão: recusa sempre, sem tocar no banco nem perder a cópia',
    () async {
      sqlite3.open(file.path)
        ..execute(
          "INSERT INTO song_sections VALUES (424242424242, 0, 'verse', 'x')",
        )
        ..close();
      final bytes = file.readAsBytesSync();
      for (var i = 0; i < 3; i++) {
        expect(await open(), isA<SongsDatabaseException>());
        expect(file.readAsBytesSync(), bytes);
        expect(names(dir), ['m.sqlite', 'm.sqlite.copia-migracao']);
      }
    },
  );

  test('depois da falha, o app aberto não grava no banco antigo', () async {
    Directory('${copy.path}.tmp').createSync();
    final bytes = file.readAsBytesSync();
    final db = SongsDatabase(NativeDatabase.createInBackground(file));
    final repository = DriftSongRepository(db);
    for (var i = 0; i < 2; i++) {
      await expectLater(
        repository.save(const Song(title: 'x')),
        throwsA(anything),
      );
      await expectLater(repository.watchSongs().first, throwsA(anything));
    }
    await db.close();
    expect(file.readAsBytesSync(), bytes);
  });
}

/// Limita o arquivo a [extra] páginas além das atuais: o SQLite devolve
/// SQLITE_FULL de verdade, como num disco cheio.
void Function(Database) _full(int extra) => (db) {
  final pages = db.select('PRAGMA page_count').single.columnAt(0) as int;
  db.execute('PRAGMA max_page_count = ${pages + extra}');
};
