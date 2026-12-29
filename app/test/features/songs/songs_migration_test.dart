import 'dart:io';

import 'package:blastano/features/songs/data/drift_song_repository.dart';
import 'package:blastano/features/songs/data/songs_database.dart';
import 'package:blastano/features/songs/domain/song.dart';
import 'package:blastano/features/songs/domain/songs_database_exception.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../drift/songs_database/generated/schema_v1.dart' as v1;
import 'song_test_data.dart';

// Migração sobre arquivos de verdade, criados numa pasta temporária com o
// esquema v1 exportado. Todos os dados são inventados.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  late File file;
  late File backup;

  setUp(() {
    // Acento, espaço e apóstrofo: comuns em nomes de usuário no Windows.
    dir = Directory.systemTemp.createTempSync("blastano João d'Água ");
    file = File('${dir.path}${Platform.pathSeparator}musicas.sqlite');
    backup = File('${file.path}.copia-migracao');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  /// Nomes dos arquivos da pasta, para achar sobras.
  List<String> files() =>
      [for (final f in dir.listSync()) f.uri.pathSegments.last]..sort();

  /// Lê direto pelo SQLite, sem passar pelo Drift.
  List<List<Object?>> query(File file, String sql) {
    final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      return [for (final row in db.select(sql)) row.values];
    } finally {
      db.close();
    }
  }

  int version(File file) =>
      query(file, 'PRAGMA user_version').single[0]! as int;

  Future<void> createV1({bool withData = true}) async {
    final db = v1.DatabaseAtV1(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    if (withData) {
      await db.batch((batch) {
        batch.insertAll(db.songs, const [
          v1.SongsData(
            id: 2,
            title: 'Semente',
            artist: 'Autor Exemplo',
            originalKey: 'G',
            bpm: 90,
            searchKey: 'semente autor exemplo',
            sortKey: 'semente',
            createdAt: 1700000000,
            updatedAt: 1700000500,
          ),
          v1.SongsData(
            id: 7,
            title: 'Sem Letra',
            artist: '',
            searchKey: 'sem letra',
            sortKey: 'sem letra',
            createdAt: 1710000000,
            updatedAt: 1710000000,
          ),
        ]);
        batch.insertAll(db.songSections, const [
          v1.SongSectionsData(
            songId: 2,
            position: 1,
            type: 'chorus',
            content: '[C]Brota',
          ),
          v1.SongSectionsData(
            songId: 2,
            position: 0,
            type: 'verse',
            content: '[G]Lança a semente',
          ),
        ]);
      });
    }
    await db.close();
    expect(version(file), 1);
  }

  /// Abre como o app abre; [interceptor] provoca falhas.
  Future<T> withApp<T>(
    Future<T> Function(SongsDatabase db) action, {
    _Fail? interceptor,
  }) async {
    final native = NativeDatabase(file);
    final db = SongsDatabase(
      interceptor == null ? native : native.interceptWith(interceptor),
    );
    try {
      return await action(db);
    } finally {
      await db.close();
    }
  }

  Future<List<SongSummary>> listSongs(SongsDatabase db) =>
      DriftSongRepository(db).watchSongs().first;

  /// Falha com [text] na mensagem e, se informado, [cause] no erro original.
  Matcher failsWith(String text, {String cause = ''}) => throwsA(
    isA<SongsDatabaseException>()
        .having((e) => '$e', 'mensagem', contains(text))
        .having((e) => '${e.cause}', 'causa', contains(cause)),
  );

  test('arquivo v1 no disco abre na v2, com tudo no lugar', () async {
    await createV1();

    final id = await withApp((db) async {
      final repository = DriftSongRepository(db);
      final songs = await repository.watchSongs().first;
      expect(songs.map((s) => s.title), ['Sem Letra', 'Semente']);
      expect(songs.map((s) => s.id), everyElement(matches(uuidV4)));

      final empty = (await repository.watchSong(songs.first.id).first)!;
      expect(empty.sections, isEmpty);

      final song = (await repository.watchSong(songs.last.id).first)!;
      expect(song.artist, 'Autor Exemplo');
      expect(song.originalKey?.name, 'G');
      expect(song.bpm, 90);
      expect(
        song.updatedAt,
        DateTime.fromMillisecondsSinceEpoch(1700000500 * 1000),
      );
      expect(song.sections.map((s) => s.content), [
        '[G]Lança a semente',
        '[C]Brota',
      ]);
      return song.id!;
    });

    expect(version(file), 2);
    expect(files(), ['musicas.sqlite'], reason: 'a cópia é apagada no fim');

    // Abre de novo: mesmo id, e apagar ainda leva os blocos junto.
    await withApp((db) async {
      final repository = DriftSongRepository(db);
      expect((await repository.watchSong(id).first)!.title, 'Semente');
      await repository.delete(id);
      expect(await db.select(db.songSections).get(), isEmpty);
      expect(await listSongs(db), hasLength(1));
    });
  });

  test('abre em segundo plano, como no app', () async {
    await createV1();
    final db = SongsDatabase(NativeDatabase.createInBackground(file));
    expect(await listSongs(db), hasLength(2));
    await db.close();
    expect(version(file), 2);
    expect(files(), ['musicas.sqlite']);
  });

  test('banco v1 vazio migra e aceita músicas novas', () async {
    await createV1(withData: false);
    await withApp((db) async {
      expect(await listSongs(db), isEmpty);
      final id = await DriftSongRepository(db)
          .save(const Song(title: 'Primeira'));
      expect(id, matches(uuidV4));
    });
    expect(version(file), 2);
    expect(files(), ['musicas.sqlite']);
  });

  group('falha no meio da migração volta ao v1 e guarda a cópia', () {
    for (final (moment, statement) in [
      ('ao copiar as músicas', 'INSERT INTO tmp_for_copy_songs'),
      ('ao apagar a tabela antiga de blocos', 'DROP TABLE "song_sections"'),
      ('no último comando', 'PRAGMA user_version = 2'),
    ]) {
      test(moment, () async {
        await createV1();
        final before = file.readAsBytesSync();
        final fail = _Fail(statement);

        await expectLater(
          withApp(listSongs, interceptor: fail),
          failsWith('Não foi possível atualizar o repertório'),
        );
        expect(fail.happened, isTrue);
        expect(file.readAsBytesSync(), before);
        expect(version(backup), 1);
        expect(query(backup, 'SELECT id FROM songs ORDER BY id'), [
          [2],
          [7],
        ]);

        // Na próxima abertura, sem a falha, migra e apaga a cópia.
        expect(await withApp(listSongs), hasLength(2));
        expect(version(file), 2);
        expect(files(), ['musicas.sqlite']);
      });
    }
  });

  test('contagem diferente desfaz a migração', () async {
    await createV1();
    final before = file.readAsBytesSync();
    // Um bloco some no meio da migração.
    final fail = _Fail(
      'DROP TABLE song_id_map',
      instead: 'DELETE FROM song_sections WHERE position = 1',
    );
    await expectLater(
      withApp(listSongs, interceptor: fail),
      failsWith('Não foi possível atualizar o repertório', cause: 'quantidade'),
    );
    expect(fail.happened, isTrue);
    expect(file.readAsBytesSync(), before);
    expect(backup.existsSync(), isTrue);
  });

  test('bloco sem música desfaz a migração', () async {
    await createV1();
    final db = sqlite3.open(file.path)
      ..execute('PRAGMA foreign_keys = OFF')
      ..execute("INSERT INTO song_sections VALUES (99, 0, 'verse', 'x')");
    db.close();
    final before = file.readAsBytesSync();
    await expectLater(
      withApp(listSongs),
      failsWith('Não foi possível atualizar o repertório', cause: 'NOT NULL'),
    );
    expect(file.readAsBytesSync(), before);
  });

  test('versão mais nova que a do app é recusada sem gravar nada', () async {
    await createV1();
    final db = sqlite3.open(file.path)..execute('PRAGMA user_version = 3');
    db.close();
    final before = file.readAsBytesSync();

    await expectLater(withApp(listSongs), failsWith('versão mais nova do app'));
    expect(file.readAsBytesSync(), before);
    expect(files(), ['musicas.sqlite']);

    // Em segundo plano, como no app, a tela recebe só o texto simples.
    final background = SongsDatabase(NativeDatabase.createInBackground(file));
    await expectLater(
      listSongs(background),
      throwsA(
        predicate(
          (e) => '$e'.startsWith('O repertório') && '$e'.endsWith('alterado.'),
        ),
      ),
    );
    await background.close();
    expect(file.readAsBytesSync(), before);
  });

  group('cópia de segurança', () {
    test('troca a cópia de uma tentativa anterior e limpa a parcial', () async {
      await createV1();
      backup.writeAsStringSync('cópia velha');
      File('${backup.path}.tmp').writeAsStringSync('cópia pela metade');

      // A migração falha de propósito, para a cópia nova ficar à vista.
      await expectLater(
        withApp(listSongs, interceptor: _Fail('DROP TABLE song_id_map')),
        throwsA(anything),
      );
      expect(query(backup, 'SELECT COUNT(*) FROM songs'), [
        [2],
      ]);
      expect(files(), ['musicas.sqlite', 'musicas.sqlite.copia-migracao']);
    });

    test('sem espaço: não migra e mantém o banco e a cópia velha', () async {
      await createV1();
      backup.writeAsStringSync('cópia velha');
      final before = file.readAsBytesSync();
      final partial = File('${backup.path}.tmp');
      final fail = _Fail(
        'VACUUM INTO',
        error: SqliteException(
          extendedResultCode: 13,
          message: 'database or disk is full',
        ),
        // O SQLite pode deixar um pedaço do arquivo para trás.
        sideEffect: () => partial.writeAsStringSync('pedaço'),
      );

      await expectLater(
        withApp(listSongs, interceptor: fail),
        failsWith('Falta espaço livre no aparelho'),
      );
      expect(fail.happened, isTrue);
      expect(file.readAsBytesSync(), before);
      expect(backup.readAsStringSync(), 'cópia velha');
      expect(partial.existsSync(), isFalse);

      // Com espaço de novo, segue normalmente.
      expect(await withApp(listSongs), hasLength(2));
      expect(files(), ['musicas.sqlite']);
    });

    test('caminho da cópia bloqueado: o SQLite falha e nada muda', () async {
      await createV1();
      final before = file.readAsBytesSync();
      Directory('${backup.path}.tmp').createSync();
      await expectLater(
        withApp(listSongs),
        throwsA(
          isA<SongsDatabaseException>().having(
            (e) => e.message,
            'mensagem',
            allOf(
              contains('Não foi possível fazer a cópia de segurança'),
              contains('As músicas continuam guardadas'),
              isNot(contains('espaço')),
            ),
          ),
        ),
      );
      expect(file.readAsBytesSync(), before);
      expect(backup.existsSync(), isFalse);
    });

    test('cópia incompleta não é aceita', () async {
      await createV1();
      final before = file.readAsBytesSync();
      final partial = File('${backup.path}.tmp');
      final fail = _Fail(
        'VACUUM INTO',
        error: null,
        // Banco válido, mas sem as músicas.
        sideEffect: () {
          sqlite3.open(partial.path)
            ..execute('CREATE TABLE songs (id)')
            ..execute('CREATE TABLE song_sections (id)')
            ..execute('PRAGMA user_version = 1')
            ..close();
        },
      );
      await expectLater(
        withApp(listSongs, interceptor: fail),
        failsWith('Não foi possível fazer a cópia de segurança'),
      );
      expect(file.readAsBytesSync(), before);
      expect(files(), ['musicas.sqlite']);
    });

    test('sobra de uma migração já confirmada some na abertura', () async {
      await createV1();
      await withApp(listSongs);
      backup.writeAsStringSync('sobra');
      await withApp(listSongs);
      expect(files(), ['musicas.sqlite']);
    });

    test('se o banco sumiu, a cópia é guardada com outro nome', () async {
      backup.writeAsStringSync('único registro');
      await withApp(listSongs);
      await withApp(listSongs);
      final kept = files().where((f) => f.contains('.copia-migracao-'));
      expect(
        File('${dir.path}/${kept.single}').readAsStringSync(),
        'único registro',
      );
    });

    test('se o banco sumiu, a cópia parcial também é guardada', () async {
      File('${backup.path}.tmp').writeAsStringSync('cópia pela metade');
      await withApp(listSongs);
      await withApp(listSongs);
      final kept = files().where((f) => f.contains('.copia-migracao-parcial-'));
      expect(
        File('${dir.path}/${kept.single}').readAsStringSync(),
        'cópia pela metade',
      );
    });
  });

  // A versão 1 do app criava as tabelas e só depois gravava a versão. Se
  // parasse entre as duas coisas, o arquivo ficava com a versão 0.
  group('tabelas da versão 1 com a versão 0 gravada', () {
    void run(String sql) => sqlite3.open(file.path)
      ..execute(sql)
      ..close();

    Future<void> expectUsable({required int songs}) async {
      await withApp((db) async {
        expect(await listSongs(db), hasLength(songs));
        final repository = DriftSongRepository(db);
        final id = await repository.save(
          const Song(
            title: 'Nova',
            sections: [SongSection(type: SectionType.verse, content: 'x')],
          ),
        );
        expect(id, matches(uuidV4));
        expect((await repository.watchSong(id).first)!.sections, hasLength(1));
      });
      expect(version(file), 2);
      expect(
        query(file, "SELECT type FROM pragma_table_info('songs') LIMIT 1"),
        [
          ['TEXT'],
        ],
      );
    }

    test('sem músicas: fica com id em texto e aceita músicas', () async {
      await createV1(withData: false);
      run('PRAGMA user_version = 0');
      await expectUsable(songs: 0);
      expect(files(), ['musicas.sqlite']);
    });

    test('só a primeira tabela criada: completa e aceita músicas', () async {
      await createV1(withData: false);
      run('PRAGMA user_version = 0; DROP TABLE song_sections');
      await expectUsable(songs: 0);
    });

    test('com músicas: todas continuam lá, com os blocos', () async {
      await createV1();
      run('PRAGMA user_version = 0');
      await withApp((db) async {
        final repository = DriftSongRepository(db);
        final songs = await repository.watchSongs().first;
        expect(songs.map((s) => s.title), ['Sem Letra', 'Semente']);
        final song = (await repository.watchSong(songs.last.id).first)!;
        expect(song.sections.map((s) => s.content), [
          '[G]Lança a semente',
          '[C]Brota',
        ]);
      });
      expect(files(), ['musicas.sqlite'], reason: 'a cópia é apagada no fim');
      await expectUsable(songs: 2);
    });

    test('com músicas e falha no meio: nada muda e a cópia fica', () async {
      await createV1();
      run('PRAGMA user_version = 0');
      final before = file.readAsBytesSync();
      final fail = _Fail('DROP TABLE song_id_map');
      await expectLater(
        withApp(listSongs, interceptor: fail),
        failsWith('Não foi possível atualizar o repertório'),
      );
      expect(fail.happened, isTrue);
      expect(file.readAsBytesSync(), before);
      expect(query(backup, 'SELECT COUNT(*) FROM songs'), [
        [2],
      ]);
      await expectUsable(songs: 2);
    });

    test('sem músicas, uma cópia antiga é guardada com outro nome', () async {
      await createV1(withData: false);
      run('PRAGMA user_version = 0');
      backup.writeAsStringSync('único registro');
      await expectUsable(songs: 0);
      final kept = files().where((f) => f.contains('.copia-migracao-'));
      expect(
        File('${dir.path}/${kept.single}').readAsStringSync(),
        'único registro',
      );
    });

    test('formato desconhecido é recusado sem gravar nada', () async {
      run(
        'CREATE TABLE songs (id INTEGER PRIMARY KEY); '
        'CREATE TABLE song_sections (song_id TEXT)',
      );
      final before = file.readAsBytesSync();
      await expectLater(withApp(listSongs), failsWith('Nada foi alterado'));
      expect(file.readAsBytesSync(), before);
    });
  });
}

/// Falha no primeiro comando que começa com [statement], ou roda [instead]
/// no lugar da falha, antes do comando.
class _Fail extends QueryInterceptor {
  _Fail(
    this.statement, {
    this.instead,
    this.error = const FormatException('falha provocada pelo teste'),
    this.sideEffect,
  });

  final String statement;
  final String? instead;
  final Exception? error;
  final void Function()? sideEffect;
  bool happened = false;

  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      executor.ensureOpen(_InterceptedUser(user, this));

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    if (!happened && statement.startsWith(this.statement)) {
      happened = true;
      sideEffect?.call();
      if (instead != null) {
        await executor.runCustom(instead!);
      } else {
        if (error != null) throw error!;
        return;
      }
    }
    await executor.runCustom(statement, args);
  }
}

/// O Drift entrega à migração um executor próprio; aqui ele também passa
/// pelo interceptador.
class _InterceptedUser implements QueryExecutorUser {
  _InterceptedUser(this._inner, this._interceptor);

  final QueryExecutorUser _inner;
  final QueryInterceptor _interceptor;

  @override
  int get schemaVersion => _inner.schemaVersion;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      _inner.beforeOpen(executor.interceptWith(_interceptor), details);
}
