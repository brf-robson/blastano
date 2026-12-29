import 'package:blastano/core/design_system/app_icons.dart';
import 'package:blastano/core/design_system/app_theme.dart';
import 'package:blastano/core/design_system/tokens.dart';
import 'package:blastano/shared/widgets/message_view.dart';
import 'package:blastano/shared/widgets/notice_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  group('NoticeCard', () {
    testWidgets('mostra ícone e texto, sem botão de fechar', (tester) async {
      await _pump(tester, const NoticeCard(text: 'Só neste aparelho.'));
      expect(find.byIcon(AppIcons.info), findsOneWidget);
      expect(find.text('Só neste aparelho.'), findsOneWidget);
      expect(find.byType(IconButton), findsNothing);
      expect(find.byType(Wrap), findsNothing);
    });

    testWidgets('com ações em 320 px e texto em 200%, nada é cortado', (
      tester,
    ) async {
      var tapped = '';
      await _pump(
        tester,
        SingleChildScrollView(
          child: NoticeCard(
            text: 'Confira o tom deste culto.',
            actions: [
              for (final label in ['Outro tom', 'Remover tom'])
                OutlinedButton(
                  onPressed: () => tapped = label,
                  child: Text(label),
                ),
            ],
          ),
        ),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      for (final label in ['Outro tom', 'Remover tom']) {
        final button = find.widgetWithText(OutlinedButton, label);
        expect(
          tester.getSize(button).height,
          greaterThanOrEqualTo(AppSizes.minTouchTarget),
        );
        await tester.ensureVisible(button);
        await tester.tap(button);
        expect(tapped, label);
      }
    });
  });

  group('MessageView', () {
    testWidgets('carregando', (tester) async {
      await _pump(tester, const MessageView(text: 'Abrindo…', busy: true));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Abrindo…'), findsOneWidget);
    });

    testWidgets('erro com ação', (tester) async {
      var retried = false;
      await _pump(
        tester,
        MessageView(
          text: 'Não foi possível abrir.',
          action: FilledButton(
            onPressed: () => retried = true,
            child: const Text('Tentar de novo'),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.tap(find.text('Tentar de novo'));
      expect(retried, isTrue);
    });
  });
}
