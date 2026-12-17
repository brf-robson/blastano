import 'package:blastano/app/app.dart';
import 'package:blastano/core/storage/preferences_provider.dart';
import 'package:blastano/features/bible/data/bible_importer.dart';
import 'package:blastano/features/bible/presentation/bible_providers.dart';
import 'package:blastano/features/songs/data/songs_database.dart';
import 'package:blastano/features/songs/presentation/songs_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/bible/bible_test_data.dart';

/// Abre o app com preferências simuladas e um tamanho de tela.
///
/// A Bíblia usa um banco em memória com poucos versículos de teste
/// (ver `bible_test_data.dart`). O repertório começa vazio, também em
/// memória.
Future<SharedPreferences> pumpApp(
  WidgetTester tester, {
  Map<String, Object> storedValues = const {},
  Size size = const Size(400, 800),
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(storedValues);
  final preferences = await SharedPreferences.getInstance();

  final db = memoryDatabase();
  final songsDb = SongsDatabase(NativeDatabase.memory());
  addTearDown(() async {
    // Desmonta as telas (e as consultas que observam o banco) antes de
    // fechar o banco; senão o fechamento espera para sempre.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
    await songsDb.close();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        bibleDatabaseProvider.overrideWithValue(db),
        songsDatabaseProvider.overrideWithValue(songsDb),
        bibleImporterProvider.overrideWithValue(
          BibleImporter(db, FakePackageSource(), decoder: decodeBiblePackage),
        ),
        ...overrides,
      ],
      child: const BlastanoApp(),
    ),
  );
  await tester.pumpAndSettle();
  return preferences;
}
