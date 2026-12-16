import 'package:blastano/core/design_system/app_theme.dart';
import 'package:blastano/features/appearance/data/shared_prefs_appearance_repository.dart';
import 'package:blastano/features/profiles/data/shared_prefs_profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

const _member = {SharedPrefsProfileRepository.storageKey: 'membro'};

double _appTextScale(WidgetTester tester) =>
    MediaQuery.textScalerOf(tester.element(find.text('Culto Hoje').last))
        .scale(1);

void main() {
  testWidgets('A+ aumenta o texto do app e a escolha fica salva', (
    tester,
  ) async {
    final prefs = await pumpApp(tester, storedValues: _member);
    expect(_appTextScale(tester), 1.0);

    await tester.tap(find.byKey(const ValueKey('text-increase')));
    await tester.pumpAndSettle();

    expect(_appTextScale(tester), closeTo(1.15, 0.001));
    expect(prefs.getDouble(SharedPrefsAppearanceRepository.textScaleKey), 1.15);

    await tester.tap(find.byKey(const ValueKey('text-decrease')));
    await tester.tap(find.byKey(const ValueKey('text-decrease')));
    await tester.pumpAndSettle();
    expect(_appTextScale(tester), closeTo(0.9, 0.001));
  });

  testWidgets('A- fica desativado no menor tamanho', (tester) async {
    await pumpApp(
      tester,
      storedValues: {
        ..._member,
        SharedPrefsAppearanceRepository.textScaleKey: 0.9,
      },
    );
    final button = tester.widget<IconButton>(
      find.byKey(const ValueKey('text-decrease')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('escolher alto contraste troca o tema na hora', (tester) async {
    final prefs = await pumpApp(tester, storedValues: _member);

    await tester.tap(find.byKey(const ValueKey('appearance-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-alto-contraste')));
    await tester.pumpAndSettle();

    final scheme = Theme.of(tester.element(find.byType(Scaffold).first))
        .colorScheme;
    expect(scheme.primary, AppTheme.highContrastAccent);
    expect(scheme.surface, Colors.black);
    expect(
      prefs.getString(SharedPrefsAppearanceRepository.themeKey),
      'alto-contraste',
    );
  });

  testWidgets('Membro usa barra inferior grande mesmo em tela larga', (
    tester,
  ) async {
    await pumpApp(tester, storedValues: _member, size: const Size(1280, 800));

    expect(find.byKey(const ValueKey('large-navigation-bar')), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    final bar = tester.getSize(find.byType(NavigationBar));
    expect(bar.height, greaterThanOrEqualTo(88));
  });

  group('texto no máximo não quebra a tela', () {
    const maxText = {SharedPrefsAppearanceRepository.textScaleKey: 2.0};
    const phone = Size(360, 690);

    testWidgets('escolha de perfil', (tester) async {
      await pumpApp(tester, storedValues: maxText, size: phone);
      expect(tester.takeException(), isNull);
    });

    for (final profile in ['membro', 'equipe', 'tecnico']) {
      testWidgets('área $profile, todas as abas', (tester) async {
        await pumpApp(
          tester,
          size: phone,
          storedValues: {
            ...maxText,
            SharedPrefsProfileRepository.storageKey: profile,
          },
        );
        final bar = find.byType(NavigationBar);
        final tabs = find.descendant(
          of: bar,
          matching: find.byType(NavigationDestination),
        );
        for (var i = 0; i < 3; i++) {
          await tester.tap(tabs.at(i));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }

    testWidgets('folha de aparência', (tester) async {
      await pumpApp(
        tester,
        size: phone,
        storedValues: {...maxText, ..._member},
      );
      await tester.tap(find.byKey(const ValueKey('appearance-button')));
      await tester.pumpAndSettle();
      expect(find.text('Tamanho do texto'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
