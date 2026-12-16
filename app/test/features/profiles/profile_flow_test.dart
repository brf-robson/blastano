import 'package:blastano/features/profiles/data/shared_prefs_profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  testWidgets('primeira abertura mostra a escolha de perfil', (tester) async {
    await pumpApp(tester);

    expect(find.text('Como você vai usar o app?'), findsOneWidget);
    expect(find.text('Membro'), findsOneWidget);
    expect(find.text('Equipe'), findsOneWidget);
    expect(find.text('Técnico'), findsOneWidget);
  });

  testWidgets('escolher Membro abre Culto Hoje e salva o perfil', (
    tester,
  ) async {
    final prefs = await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('profile-option-membro')));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Culto Hoje'), findsWidgets);
    expect(find.text('Avisos'), findsOneWidget);
    expect(prefs.getString(SharedPrefsProfileRepository.storageKey), 'membro');
  });

  testWidgets('perfil salvo abre direto na área dele', (tester) async {
    await pumpApp(
      tester,
      storedValues: {SharedPrefsProfileRepository.storageKey: 'equipe'},
    );

    expect(find.text('Blastáno · Equipe'), findsOneWidget);
    expect(find.text('Repertório'), findsWidgets);
  });

  testWidgets('trocar de perfil pelo menu leva à área do novo perfil', (
    tester,
  ) async {
    final prefs = await pumpApp(
      tester,
      storedValues: {SharedPrefsProfileRepository.storageKey: 'membro'},
    );

    await tester.tap(find.byKey(const ValueKey('profile-switcher')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('switch-to-tecnico')));
    await tester.pumpAndSettle();

    expect(find.text('Blastáno · Técnico'), findsOneWidget);
    expect(find.text('Cabine de projeção'), findsOneWidget);
    expect(prefs.getString(SharedPrefsProfileRepository.storageKey), 'tecnico');
  });

  testWidgets('abas do Membro alternam entre as telas', (tester) async {
    await pumpApp(
      tester,
      storedValues: {SharedPrefsProfileRepository.storageKey: 'membro'},
    );

    await tester.tap(find.text('Bíblia'));
    await tester.pumpAndSettle();
    expect(
      find.text('Leitura com várias traduções chega na Etapa 1.3.'),
      findsOneWidget,
    );
  });

  testWidgets('tela larga usa navegação lateral', (tester) async {
    await pumpApp(
      tester,
      size: const Size(1280, 800),
      storedValues: {SharedPrefsProfileRepository.storageKey: 'tecnico'},
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
