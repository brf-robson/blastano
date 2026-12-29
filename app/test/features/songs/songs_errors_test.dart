import 'dart:io';

import 'package:blastano/features/songs/data/drift_song_repository.dart';
import 'package:blastano/features/songs/data/songs_database.dart';
import 'package:blastano/features/songs/data/songs_errors.dart';
import 'package:blastano/features/songs/domain/song.dart';
import 'package:blastano/features/songs/domain/songs_database_exception.dart';
import 'package:blastano/features/songs/presentation/songs_providers.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'songs_v1_files.dart';

// O que vai para a tela e para o registro quando o banco falha.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  late File file;
  late List<String> log;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('blastano Fulano ');
    file = File('${dir.path}/m.sqlite');
    log = [];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => log.add(message ?? '');
    addTearDown(() => debugPrint = original);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// O erro que a tela recebe com o banco em segundo plano, como no app.
  Future<Object> openError() async {
    final db = SongsDatabase(NativeDatabase.createBackgroundConnection(file));
    try {
      await DriftSongRepository(db).watchSongs().first;
    } on Object catch (error) {
      return error;
    } finally {
      await db.close();
    }
    fail('O banco abriu.');
  }

  void expectSafeLog() {
    expect(log.join('\n'), isNot(contains('Fulano')));
    expect(log.join('\n'), isNot(contains('segredo')));
    expect(log.join('\n'), isNot(contains('INSERT')));
  }

  test(
    'migração impossível: registra a causa, sem letra nem caminho',
    () async {
      createV1(file.path, 3);
      sqlite3.open(file.path)
        ..execute(
          "INSERT INTO song_sections VALUES (99, 0, 'verse', 'segredo')",
        )
        ..close();

      expect(await openError(), isA<SongsDatabaseException>());
      // 1299: SQLITE_CONSTRAINT_NOTNULL, o bloco ficou sem música.
      expect(log, [
        'Repertório: migração da versão 1 para a 2: '
            'erro do SQLite, código 1299',
      ]);
      expectSafeLog();
    },
  );

  test('toda operação entrega o erro sem o embrulho do Drift', () async {
    createV1(file.path, 3);
    sqlite3.open(file.path)
      ..execute('PRAGMA user_version = 3')
      ..close();
    final db = SongsDatabase(NativeDatabase.createBackgroundConnection(file));
    final repository = DriftSongRepository(db);
    for (final action in <Future<Object?> Function()>[
      () => db.customSelect('SELECT 1').get(),
      () => repository.watchSongs().first,
      () => repository.watchSong('x').first,
      () => repository.save(const Song(title: 'x')),
      () => repository.delete('x'),
    ].indexed) {
      await expectLater(
        action.$2(),
        throwsA(
          // Direto no banco o erro chega embrulhado; pelo repositório, não.
          action.$1 == 0
              ? isA<DriftRemoteException>()
              : isA<SongsDatabaseException>(),
        ),
      );
    }
    await db.close();
  });

  test('reabrir em segundo plano, como no app, resolve a falha', () async {
    createV1(file.path, 3);
    void run(String sql) => sqlite3.open(file.path)
      ..execute(sql)
      ..close();
    run("INSERT INTO song_sections VALUES (99, 0, 'verse', 'x')");

    final closing = <Future<void>>[];
    final container = ProviderContainer.test(
      overrides: [
        songsDatabaseProvider.overrideWith((ref) {
          final db = SongsDatabase(
            NativeDatabase.createBackgroundConnection(file),
          );
          ref.onDispose(() => closing.add(db.close()));
          return db;
        }),
      ],
    );
    Future<int> count() async =>
        (await container.read(songRepositoryProvider).watchSongs().first)
            .length;

    await expectLater(count(), throwsA(isA<SongsDatabaseException>()));
    run('DELETE FROM song_sections WHERE song_id = 99');
    // O Drift guarda o erro: sem reabrir, continua falhando.
    await expectLater(count(), throwsA(isA<SongsDatabaseException>()));

    container.invalidate(songsDatabaseProvider);
    expect(await count(), 3);
    container.dispose();
    await Future.wait(closing);
  });

  test('cópia impossível: registra a causa, sem o caminho', () async {
    createV1(file.path, 3);
    Directory('${file.path}.copia-migracao.tmp').createSync();
    expect(await openError(), isA<SongsDatabaseException>());
    expect(log, [
      matches(
        r'^Repertório: cópia antes da migração: erro do SQLite, código \d+$',
      ),
    ]);
    expectSafeLog();
  });

  test('erro de gravação: registra só o código, nunca a letra', () async {
    final db = SongsDatabase(NativeDatabase.createBackgroundConnection(file));
    await db.customStatement(
      'CREATE TRIGGER falha BEFORE INSERT ON song_sections '
      "BEGIN SELECT RAISE(ABORT, 'falha'); END",
    );
    await expectLater(
      DriftSongRepository(db).save(
        const Song(
          title: 'segredo',
          sections: [SongSection(type: SectionType.verse, content: 'segredo')],
        ),
      ),
      // O texto do erro traz a letra: é o que não pode ser registrado.
      throwsA(predicate((e) => '$e'.contains('segredo'))),
    );
    await db.close();
    expect(log, [
      'Repertório: leitura ou gravação: erro do SQLite, código 1811',
    ]);
    expectSafeLog();
  });

  test('descrição de cada tipo de erro', () {
    const path = r'C:\Users\Fulano\m.sqlite';
    expect(
      describeForLog(
        const FileSystemException('sem acesso', path, OSError(path, 5)),
      ),
      'erro de arquivo, código do sistema 5',
    );
    expect(describeForLog(const FormatException(path)), isNot(contains(path)));
    expect(
      describeForLog(
        const SongsDatabaseException('x', SongsCheckException('Conferência.')),
      ),
      'Conferência.',
    );
  });

  test('só o erro de disco cheio conta como falta de espaço', () async {
    FileSystemException system(int code) =>
        FileSystemException('', '', OSError('', code));
    expect(isOutOfSpace(system(Platform.isWindows ? 112 : 28)), isTrue);
    expect(isOutOfSpace(system(Platform.isWindows ? 5 : 13)), isFalse);
    expect(isOutOfSpace(StateError('x')), isFalse);

    // Disco cheio de verdade para o SQLite, vindo do isolate de fundo.
    final db = SongsDatabase(
      NativeDatabase.createBackgroundConnection(file, setup: _limitPages),
    );
    Object? error;
    try {
      await db.customStatement('CREATE TABLE cheia AS SELECT zeroblob(900000)');
    } on Object catch (e) {
      error = e;
    }
    await db.close();
    expect(error, isA<DriftRemoteException>());
    expect(isOutOfSpace(error!), isTrue);
  });
}

void _limitPages(Database db) => db.execute('PRAGMA max_page_count = 50');
