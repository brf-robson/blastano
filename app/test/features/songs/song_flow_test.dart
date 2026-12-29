import 'package:blastano/features/appearance/data/shared_prefs_appearance_repository.dart';
import 'package:blastano/features/profiles/data/shared_prefs_profile_repository.dart';
import 'package:blastano/features/songs/domain/chord.dart';
import 'package:blastano/features/songs/domain/song.dart';
import 'package:blastano/features/songs/presentation/songs_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

// Música inventada para os testes.
const _exemplo = Song(
  title: 'Semente da Palavra',
  artist: 'Ministério Exemplo',
  originalKey: MusicalKey(7),
  bpm: 72,
  sections: [
    SongSection(
      type: SectionType.verse,
      content: '[G]Lança a semente, [D/F#]Senhor\n[Em]Chuva que [C]cai',
    ),
    SongSection(type: SectionType.chorus, content: '[C]Brota, [D]brota'),
  ],
);

Future<void> _openRepertoire(
  WidgetTester tester, {
  Size size = const Size(400, 800),
  Map<String, Object> extra = const {},
}) async {
  await pumpApp(
    tester,
    size: size,
    storedValues: {SharedPrefsProfileRepository.storageKey: 'equipe', ...extra},
  );
}

Future<String> _seed(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  );
  final id = await tester.runAsync(
    () => container.read(songRepositoryProvider).save(_exemplo),
  );
  await tester.pumpAndSettle();
  return id!;
}

Finder _semantics(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

/// Acorde mostrado em cima da letra (com o espaço que o separa).
Finder _chord(String name) => find.text('$name ');

void main() {
  testWidgets('cadastra música colando cifra com acordes em cima', (
    tester,
  ) async {
    await _openRepertoire(tester);
    expect(find.text('O repertório está vazio.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('add-song')));
    await tester.pumpAndSettle();

    // Salvar sem título avisa.
    await tester.tap(find.byKey(const ValueKey('save-song')));
    await tester.pumpAndSettle();
    expect(find.text('Escreva o título da música.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('song-title')), 'Brisa');
    await tester.enterText(
      find.byKey(const ValueKey('song-artist')),
      'Autor Exemplo',
    );
    await tester.enterText(find.byKey(const ValueKey('song-bpm')), '90');

    await tester.tap(find.byKey(const ValueKey('song-key')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('D').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('section-content-0')),
      'D         A\nVem a brisa mansa',
    );
    await tester.enterText(
      find.byKey(const ValueKey('section-content-1')),
      '[G]Sopra, [D]sopra',
    );
    await tester.tap(find.byKey(const ValueKey('save-song')));
    await tester.pumpAndSettle();

    // Abre a música salva, com os acordes no lugar.
    expect(find.text('Brisa'), findsOneWidget);
    expect(find.text('Tom: D'), findsOneWidget);
    expect(find.text('90 BPM'), findsOneWidget);
    expect(find.text('Verso'), findsOneWidget);
    expect(find.text('Refrão'), findsOneWidget);
    expect(_chord('A'), findsOneWidget);
    // Leitor de tela ouve a letra e depois os acordes da linha.
    expect(_semantics('Vem a brisa mansa. Acordes: D, A'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Brisa'), findsOneWidget);
    expect(find.text('Autor Exemplo · Tom D · 90 BPM'), findsOneWidget);
  });

  testWidgets('transpõe meio tom em tempo real e volta ao original', (
    tester,
  ) async {
    await _openRepertoire(tester);
    final id = await _seed(tester);
    await tester.tap(find.byKey(ValueKey('song-$id')));
    await tester.pumpAndSettle();

    expect(find.text('Tom: G'), findsOneWidget);
    expect(_chord('D/F#'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('transpose-up')));
    await tester.pumpAndSettle();
    // Lá bemol usa bemóis: G → Ab, D/F# → Eb/G.
    expect(find.text('Tom: Ab (+1)'), findsOneWidget);
    expect(_chord('Ab'), findsOneWidget);
    expect(_chord('Eb/G'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('transpose-down')));
    await tester.tap(find.byKey(const ValueKey('transpose-down')));
    await tester.pumpAndSettle();
    expect(find.text('Tom: F# (−1)'), findsOneWidget);
    expect(_chord('F#'), findsOneWidget);
    expect(_chord('C#/F'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('transpose-reset')));
    await tester.pumpAndSettle();
    expect(find.text('Tom: G'), findsOneWidget);
    expect(_chord('G'), findsOneWidget);

    // Escolher o tom direto na lista.
    await tester.tap(find.byKey(const ValueKey('current-key')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('key-A')));
    await tester.pumpAndSettle();
    expect(find.text('Tom: A (+2)'), findsOneWidget);
    expect(_chord('E/G#'), findsOneWidget);

    // Só a letra.
    await tester.tap(find.byKey(const ValueKey('toggle-chords')));
    await tester.pumpAndSettle();
    expect(_chord('A'), findsNothing);
    expect(find.textContaining('Lança a semente'), findsOneWidget);
  });

  testWidgets('edita e apaga a música', (tester) async {
    await _openRepertoire(tester);
    final id = await _seed(tester);
    await tester.tap(find.byKey(ValueKey('song-$id')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('edit-song')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('song-title')),
      'Semente Nova',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('remove-section-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('remove-section-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-song')));
    await tester.pumpAndSettle();
    expect(find.text('Semente Nova'), findsOneWidget);
    expect(find.text('Refrão'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('edit-song')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete-song')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete-song')));
    await tester.pumpAndSettle();
    expect(find.text('Esta música foi apagada.'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('O repertório está vazio.'), findsOneWidget);
  });

  testWidgets('busca no repertório', (tester) async {
    await _openRepertoire(tester);
    await _seed(tester);
    await tester.enterText(
      find.byKey(const ValueKey('song-search-field')),
      'palavra',
    );
    await tester.pumpAndSettle();
    expect(find.text('Semente da Palavra'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('song-search-field')),
      'inexistente',
    );
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma música encontrada.'), findsOneWidget);
  });

  testWidgets('texto em 200% num celular pequeno não quebra a cifra', (
    tester,
  ) async {
    await _openRepertoire(
      tester,
      size: const Size(320, 640),
      extra: {SharedPrefsAppearanceRepository.textScaleKey: 2.0},
    );
    final id = await _seed(tester);
    await tester.tap(find.byKey(ValueKey('song-$id')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('edit-song')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
