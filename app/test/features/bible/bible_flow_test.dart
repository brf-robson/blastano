import 'package:blastano/features/bible/presentation/bible_providers.dart';
import 'package:blastano/features/profiles/data/shared_prefs_profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// Abre o app na aba Bíblia, com os textos de teste.
Future<SharedPreferences> _openBible(
  WidgetTester tester, {
  Size size = const Size(400, 800),
  String profile = 'membro',
}) async {
  final prefs = await pumpApp(
    tester,
    size: size,
    storedValues: {SharedPrefsProfileRepository.storageKey: profile},
  );
  await tester.tap(find.text('Bíblia').last);
  await tester.pumpAndSettle();
  return prefs;
}

Finder _textContaining(String text) =>
    find.textContaining(text, findRichText: true);

/// Ícone de marcação ao lado do número do versículo.
Finder _mark(String label) =>
    find.byWidgetPredicate((w) => w is Icon && w.semanticLabel == label);

void main() {
  testWidgets('abre em João 3 e navega entre capítulos', (tester) async {
    await _openBible(tester);

    expect(_textContaining('Deus amou o mundo'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('next-chapter')));
    await tester.pumpAndSettle();
    expect(find.text('João 4'), findsWidgets);
    expect(find.text('Este capítulo não está nesta tradução.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('previous-chapter')));
    await tester.pumpAndSettle();
    expect(_textContaining('Deus amou o mundo'), findsOneWidget);
  });

  testWidgets('seletor em grade: livro, capítulo e versículo', (tester) async {
    await _openBible(tester);

    await tester.tap(find.byKey(const ValueKey('bible-passage-button')));
    await tester.pumpAndSettle();
    expect(find.text('Antigo Testamento'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('book-19')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const ValueKey('book-19')));
    await tester.pumpAndSettle();
    expect(find.text('Salmos: capítulo'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('chapter-23')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const ValueKey('chapter-23')));
    await tester.pumpAndSettle();
    expect(find.text('Salmos 23: versículo'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('verse-1')));
    await tester.pumpAndSettle();
    expect(find.text('Salmos 23'), findsWidgets);
    expect(_textContaining('Salmo de Davi.'), findsOneWidget);
    expect(_textContaining('meu pastor'), findsOneWidget);
  });

  testWidgets('voltar no seletor sobe um nível', (tester) async {
    await _openBible(tester);
    await tester.tap(find.byKey(const ValueKey('bible-passage-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('book-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha o livro'), findsOneWidget);
  });

  testWidgets('compara duas traduções no celular', (tester) async {
    await _openBible(tester);

    await tester.tap(find.byKey(const ValueKey('bible-compare-toggle')));
    await tester.pumpAndSettle();
    expect(_textContaining('Deus amou o mundo'), findsOneWidget);
    expect(_textContaining('Deus tanto amou'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('bible-compare-translation')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('bible-compare-toggle')));
    await tester.pumpAndSettle();
    expect(_textContaining('Deus tanto amou'), findsNothing);
  });

  testWidgets('compara lado a lado em tela larga', (tester) async {
    await _openBible(tester, size: const Size(1200, 800), profile: 'tecnico');

    await tester.tap(find.byKey(const ValueKey('bible-compare-toggle')));
    await tester.pumpAndSettle();
    final left = tester.getCenter(_textContaining('Deus amou o mundo'));
    final right = tester.getCenter(_textContaining('Deus tanto amou'));
    expect(right.dx, greaterThan(left.dx));
    expect((right.dy - left.dy).abs(), lessThan(40));
  });

  testWidgets('trocar a tradução principal', (tester) async {
    await _openBible(tester);

    await tester.tap(find.byKey(const ValueKey('bible-translation-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('translation-bbb')));
    await tester.pumpAndSettle();
    expect(_textContaining('Deus tanto amou'), findsOneWidget);
    expect(_textContaining('Deus amou o mundo'), findsNothing);
  });

  testWidgets('favoritar e anotar um versículo', (tester) async {
    await _openBible(tester);

    await tester.tap(_textContaining('Deus amou o mundo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('action-favorite')));
    await tester.pumpAndSettle();
    expect(_mark('Favorito'), findsOneWidget);

    await tester.tap(_textContaining('Deus amou o mundo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('action-note')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-field')),
      'Versículo do batismo',
    );
    await tester.tap(find.byKey(const ValueKey('note-save')));
    await tester.pumpAndSettle();
    expect(_mark('Tem anotação'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bible-marks-button')));
    await tester.pumpAndSettle();
    expect(find.text('João 3:16'), findsOneWidget);
    await tester.tap(find.text('Anotações'));
    await tester.pumpAndSettle();
    expect(find.text('Versículo do batismo'), findsOneWidget);

    await tester.tap(find.text('João 3:16'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bible-marks-button')), findsOneWidget);
  });

  testWidgets('busca por palavra sem acento e por referência', (tester) async {
    await _openBible(tester);

    await tester.tap(find.byKey(const ValueKey('bible-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('bible-search-field')),
      'principio',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gênesis 1:1'));
    await tester.pumpAndSettle();
    expect(find.text('Gênesis 1'), findsWidgets);
    expect(_textContaining('No princípio'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bible-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('bible-search-field')),
      'sl 23:1',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-reference')));
    await tester.pumpAndSettle();
    expect(_textContaining('meu pastor'), findsOneWidget);
  });

  testWidgets('lembra onde parou', (tester) async {
    final prefs = await _openBible(tester);
    await tester.tap(find.byKey(const ValueKey('next-chapter')));
    await tester.pumpAndSettle();
    expect(prefs.getString(BibleReaderController.positionKey), '43:4:');
  });
}
