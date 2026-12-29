import 'dart:io';

import 'package:blastano/features/appearance/data/shared_prefs_appearance_repository.dart';
import 'package:blastano/features/bible/data/bible_importer.dart';
import 'package:blastano/features/bible/presentation/bible_providers.dart';
import 'package:blastano/features/profiles/data/shared_prefs_profile_repository.dart';
import 'package:blastano/features/songs/data/songs_database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../helpers.dart';
import '../bible/bible_test_data.dart';
import 'songs_v1_files.dart';

// Telas do repertório sobre um arquivo v1 em pasta temporária, com e sem
// falha no banco. Dados inventados.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late File file;

  void run(String sql) => sqlite3.open(file.path)
    ..execute(sql)
    ..close();

  setUp(() {
    dir = Directory.systemTemp.createTempSync('blastano_telas_');
    file = File('${dir.path}/m.sqlite');
    v1Schema.forEach(run);
    run('''
      INSERT INTO songs VALUES (3,'Água Viva','Coral','G',72,'agua viva coral','agua viva',1,1);
      INSERT INTO songs VALUES (8,'Semente','',NULL,NULL,'semente','semente',1,1);
      INSERT INTO song_sections VALUES (3,0,'verse','[G]Lança');
      INSERT INTO song_sections VALUES (3,1,'chorus','[C]Brota');
      PRAGMA user_version = 1;
    ''');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Um bloco sem música: a migração falha sempre.
  void breakFile() =>
      run("INSERT INTO song_sections VALUES (99,0,'verse','x')");
  void repairFile() => run('DELETE FROM song_sections WHERE song_id = 99');

  Future<void> pump(
    WidgetTester tester, {
    bool settle = true,
    Size size = const Size(500, 1000),
    double textScale = 1,
    SongsDatabase Function()? openSongs,
  }) => pumpApp(
    tester,
    size: size,
    storedValues: {
      SharedPrefsProfileRepository.storageKey: 'equipe',
      SharedPrefsAppearanceRepository.textScaleKey: textScale,
    },
    openSongs: openSongs ?? () => SongsDatabase(NativeDatabase(file)),
    settle: settle,
  );

  Finder key(String name) => find.byKey(ValueKey(name)).first;

  Future<void> tap(WidgetTester t, String name) async {
    await t.ensureVisible(key(name));
    await t.tap(key(name));
    await t.pumpAndSettle();
  }

  /// Tempo simulado até [text] aparecer.
  Future<int> millisecondsUntil(WidgetTester t, String text) async {
    var ms = 0;
    while (find.textContaining(text).evaluate().isEmpty && ms < 90000) {
      await t.pump(const Duration(milliseconds: 100));
      ms += 100;
    }
    return ms;
  }

  void expectNoTechnicalText() {
    for (final word in ['Sqlite', 'SELECT', 'PRAGMA', 'Exception', 'INSERT']) {
      expect(find.textContaining(word), findsNothing);
    }
  }

  testWidgets('v1 pela tela: abre, transpõe, edita, busca, apaga', (t) async {
    await pump(t);
    expect(find.text('Água Viva'), findsOneWidget);
    expect(find.text('Semente'), findsOneWidget);
    await t.tap(find.text('Água Viva'));
    await t.pumpAndSettle();
    expect(find.textContaining('Tom: G'), findsOneWidget);
    await tap(t, 'transpose-up');
    await tap(t, 'transpose-up');
    expect(find.textContaining('Tom: A'), findsOneWidget);
    await tap(t, 'edit-song');
    await t.enterText(key('song-title'), 'Água Nova');
    await tap(t, 'save-song');
    expect(find.text('Água Nova'), findsWidgets);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    await t.enterText(key('song-search-field'), 'agua nova');
    await t.pumpAndSettle();
    expect(find.text('Água Nova'), findsOneWidget);
    expect(find.text('Semente'), findsNothing);
    await t.tap(find.text('Água Nova'));
    await t.pumpAndSettle();
    await tap(t, 'edit-song');
    await tap(t, 'delete-song');
    await tap(t, 'confirm-delete-song');
    final db = sqlite3.open(file.path);
    expect(db.select('SELECT title FROM songs').map((r) => r.values.single), [
      'Semente',
    ]);
    expect(db.select('SELECT * FROM song_sections'), isEmpty);
    db.close();
  });

  testWidgets('migração impossível: a mensagem aparece em até 3 s', (t) async {
    breakFile();
    await pump(t, settle: false);
    final ms = await millisecondsUntil(t, 'Não foi possível atualizar');
    expect(ms, lessThan(3000));
    expectNoTechnicalText();
  });

  testWidgets('versão mais nova: a mensagem aparece em até 3 s', (t) async {
    run('PRAGMA user_version = 3');
    await pump(t, settle: false);
    expect(await millisecondsUntil(t, 'versão mais nova'), lessThan(3000));
  });

  // No app o banco roda em outro isolate, e o erro chega embrulhado pelo Drift.
  group('conexão em segundo plano, como no app: a mensagem certa na tela', () {
    for (final (name, message, damage) in [
      (
        'versão mais nova',
        'gravado por uma versão mais nova do app',
        () => run('PRAGMA user_version = 3'),
      ),
      (
        'falha na migração',
        'Não foi possível atualizar o repertório. As músicas continuam '
            'guardadas',
        breakFile,
      ),
      (
        'falha na cópia',
        'Não foi possível fazer a cópia de segurança do repertório',
        () => Directory('${file.path}.copia-migracao.tmp').createSync(),
      ),
    ]) {
      testWidgets(name, (t) async {
        damage();
        // O isolate responde em tempo real, fora do relógio do teste.
        final db = (await t.runAsync(
          () async =>
              SongsDatabase(NativeDatabase.createBackgroundConnection(file)),
        ))!;
        await pump(t, settle: false, openSongs: () => db);
        for (var i = 0; i < 500; i++) {
          if (find.byKey(const ValueKey('retry-songs')).evaluate().isNotEmpty) {
            break;
          }
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await t.pump();
        }
        expect(find.textContaining(message), findsOneWidget);
        expect(find.textContaining('espaço'), findsNothing);
        expectNoTechnicalText();
      });
    }
  });

  testWidgets('Bíblia que não abre também avisa em até 3 s', (t) async {
    final bible = memoryDatabase();
    addTearDown(bible.close);
    await pumpApp(
      t,
      storedValues: {SharedPrefsProfileRepository.storageKey: 'membro'},
      overrides: [
        biblePackageSourceProvider.overrideWithValue(_BrokenSource()),
        bibleTranslationsProvider.overrideWith((ref) async {
          await BibleImporter(
            bible,
            ref.watch(biblePackageSourceProvider),
          ).ensureInstalled();
          return [];
        }),
      ],
    );
    await t.tap(find.text('Bíblia').last);
    await t.pump();
    final ms = await millisecondsUntil(t, 'Não foi possível abrir a Bíblia');
    expect(ms, lessThan(3000));
  });

  testWidgets('"Tentar de novo" reabre o banco e mostra as músicas', (t) async {
    breakFile();
    await pump(t);
    expect(find.textContaining('Não foi possível atualizar'), findsOneWidget);

    // A causa continua: o aviso volta.
    await tap(t, 'retry-songs');
    expect(find.textContaining('Não foi possível atualizar'), findsOneWidget);

    repairFile();
    await tap(t, 'retry-songs');
    expect(find.text('Água Viva'), findsOneWidget);
    expect(find.text('Semente'), findsOneWidget);
  });

  testWidgets('texto em 200% num celular pequeno: o aviso rola', (t) async {
    breakFile();
    await pump(t, size: const Size(320, 640), textScale: 2);
    expect(t.takeException(), isNull);
    repairFile();
    await tap(t, 'retry-songs');
    expect(t.takeException(), isNull);
    expect(find.text('Água Viva'), findsOneWidget);
  });

  testWidgets('arquivo estragado: texto simples, sem SQL nem inglês', (
    t,
  ) async {
    file.writeAsStringSync('isto não é um banco ' * 500);
    await pump(t);
    expect(
      find.textContaining('Não foi possível abrir o repertório.'),
      findsOneWidget,
    );
    expect(find.textContaining('Tente de novo'), findsOneWidget);
    expectNoTechnicalText();
  });

  testWidgets('música que não abre: texto simples e "Tentar de novo"', (
    t,
  ) async {
    await pump(t);
    // A lista usa só `songs`; a leitura dos blocos passa a falhar.
    run('ALTER TABLE song_sections RENAME TO escondida');
    await t.tap(find.text('Água Viva'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Não foi possível abrir a música.'),
      findsOneWidget,
    );
    expectNoTechnicalText();

    run('ALTER TABLE escondida RENAME TO song_sections');
    await tap(t, 'retry-songs');
    expect(find.textContaining('Tom: G'), findsOneWidget);
  });

  testWidgets('salvar falha: avisa, mantém o texto e salva na segunda vez', (
    t,
  ) async {
    breakFile();
    await pump(t);
    await tap(t, 'add-song');
    await t.enterText(key('song-title'), 'Digitei tudo');
    await t.enterText(key('section-content-0'), '[G]Letra nova');
    await tap(t, 'save-song');

    expect(
      find.text(
        'Não foi possível salvar. O que você preencheu continua aqui. '
        'Tente de novo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Digitei tudo'), findsOneWidget);
    expect(find.text('[G]Letra nova'), findsOneWidget);
    expect(t.widget<IconButton>(key('save-song')).onPressed, isNotNull);
    expect(
      t.widget<FilledButton>(key('save-song-bottom')).onPressed,
      isNotNull,
    );

    repairFile();
    await tap(t, 'save-song');
    expect(find.text('Digitei tudo'), findsOneWidget);
    expect(find.text('Editar música'), findsNothing);
    expect(find.textContaining('Não foi possível'), findsNothing);
    final db = sqlite3.open(file.path);
    expect(db.select('SELECT COUNT(*) FROM songs').single.values, [3]);
    db.close();
  });

  testWidgets('apagar falha: avisa, mantém o texto e apaga na segunda vez', (
    t,
  ) async {
    await pump(t);
    await t.tap(find.text('Água Viva'));
    await t.pumpAndSettle();
    await tap(t, 'edit-song');
    await t.enterText(key('song-title'), 'Título mudado');
    run(
      'CREATE TRIGGER falha BEFORE DELETE ON songs '
      "BEGIN SELECT RAISE(ABORT, 'falha'); END",
    );
    await tap(t, 'delete-song');
    await tap(t, 'confirm-delete-song');

    expect(find.textContaining('Não foi possível apagar.'), findsOneWidget);
    expect(find.text('Título mudado'), findsOneWidget);
    expect(t.widget<IconButton>(key('delete-song')).onPressed, isNotNull);
    expect(t.widget<IconButton>(key('save-song')).onPressed, isNotNull);

    run('DROP TRIGGER falha');
    await tap(t, 'delete-song');
    await tap(t, 'confirm-delete-song');
    expect(find.text('Esta música foi apagada.'), findsOneWidget);
  });
}

class _BrokenSource implements BiblePackageSource {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw const FormatException('falha provocada pelo teste');
}
