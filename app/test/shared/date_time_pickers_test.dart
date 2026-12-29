import 'dart:io';

import 'package:blastano/features/appearance/data/shared_prefs_appearance_repository.dart';
import 'package:blastano/shared/widgets/date_time_pickers.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

const _smallPhone = Size(320, 640);

/// Espaço que o teclado do celular ocupa.
const _keyboard = 260.0;

/// A fonte padrão dos testes desenha toda letra como um quadrado, bem mais
/// larga que a real. Para saber o que cabe, usa a Roboto que vem no Flutter.
Future<void> _loadRoboto() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium']) {
    final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<BuildContext> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(400, 800),
  double textScale = 1,
}) async {
  await pumpApp(
    tester,
    size: size,
    storedValues: {SharedPrefsAppearanceRepository.textScaleKey: textScale},
  );
  return tester.element(find.byType(Scaffold).first);
}

Future<DateTime?> _openDate(BuildContext context) => pickDate(
  context,
  initialDate: DateTime(2027, 9, 29),
  firstDate: DateTime(2000),
  lastDate: DateTime(2100, 12, 31),
);

Future<TimeOfDay?> _openTime(BuildContext context) =>
    pickTime(context, initialTime: const TimeOfDay(hour: 19, minute: 30));

Finder _inDialog(Finder finder) =>
    find.descendant(of: find.byType(Dialog), matching: finder);

/// Nada estoura, nenhum texto é cortado e os botões ficam dentro da janela.
void _expectFits(WidgetTester tester, {double keyboard = 0}) {
  expect(tester.takeException(), isNull);

  final view = tester.view.physicalSize;
  final visible = Rect.fromLTRB(0, 0, view.width, view.height - keyboard);
  final dialog = tester.getRect(_inDialog(find.byType(Material)).first);
  expect(visible.expandToInclude(dialog), visible);

  for (final element in _inDialog(find.byType(RichText)).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    final text = paragraph.text.toPlainText();
    expect(paragraph.didExceedMaxLines, isFalse, reason: '"$text" cortado');
    // Números de dois dígitos não quebram em duas linhas ("11" vira "1").
    if (text.length <= 2) {
      expect(
        paragraph.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(paragraph.size.width + 0.5),
        reason: '"$text" não cabe',
      );
    }
  }
  for (final label in ['Cancelar', 'OK']) {
    final button = tester.getRect(find.text(label));
    expect(dialog.expandToInclude(button), dialog, reason: label);
  }
}

void main() {
  setUpAll(_loadRoboto);

  testWidgets('calendário em português', (tester) async {
    final context = await _pumpApp(tester);
    final result = _openDate(context);
    await tester.pumpAndSettle();

    expect(find.text('setembro de 2027'), findsOneWidget);
    expect(find.text('qua., 29 de set.'), findsOneWidget);
    // A semana começa no domingo.
    final sunday = tester.getCenter(find.text('D')).dx;
    expect(tester.getCenter(find.text('5')).dx, closeTo(sunday, 1));
    _expectFits(tester);

    await tester.tap(find.text('12'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await result, DateTime(2027, 9, 12));
  });

  testWidgets('relógio em português e em 24 h, mesmo com o aparelho em AM/PM', (
    tester,
  ) async {
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = false;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final context = await _pumpApp(tester);
    final result = _openTime(context);
    await tester.pumpAndSettle();

    expect(find.text('Selecione o horário'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    expect(find.text('AM'), findsNothing);
    expect(find.text('PM'), findsNothing);
    _expectFits(tester);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await result, const TimeOfDay(hour: 19, minute: 30));
  });

  testWidgets('o aparelho em inglês não muda o idioma', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final context = await _pumpApp(tester);

    final strings = MaterialLocalizations.of(context);
    expect(strings.backButtonTooltip, 'Voltar');
    expect(
      strings.formatFullDate(DateTime(2027, 1, 3)),
      'domingo, 3 de janeiro de 2027',
    );
    expect(MediaQuery.alwaysUse24HourFormatOf(context), isTrue);
    expect(const TimeOfDay(hour: 19, minute: 5).format(context), '19:05');
  });

  testWidgets('cancelar não devolve nada', (tester) async {
    final context = await _pumpApp(tester);
    final result = _openDate(context);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  group('cabem em 320 x 640', () {
    for (final scale in [1.0, 1.15, 1.3, 1.5, 2.0]) {
      final percent = '${(scale * 100).round()}%';

      testWidgets('data, texto em $percent', (tester) async {
        final context = await _pumpApp(
          tester,
          size: _smallPhone,
          textScale: scale,
        );
        _openDate(context);
        await tester.pumpAndSettle();
        _expectFits(tester);
      });

      testWidgets('hora, texto em $percent', (tester) async {
        final context = await _pumpApp(
          tester,
          size: _smallPhone,
          textScale: scale,
        );
        _openTime(context);
        await tester.pumpAndSettle();
        _expectFits(tester);
      });
    }

    testWidgets('data digitada, com erro e teclado aberto, em 200%', (
      tester,
    ) async {
      final context = await _pumpApp(tester, size: _smallPhone, textScale: 2);
      final result = _openDate(context);
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDatePicker), findsNothing);
      tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard);
      await tester.pumpAndSettle();
      _expectFits(tester, keyboard: _keyboard);

      final field = _inDialog(find.byType(EditableText));
      await tester.enterText(field, '31/02/2027');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Data inválida.'), findsOneWidget);
      _expectFits(tester, keyboard: _keyboard);

      await tester.enterText(field, '01/01/1999');
      await tester.pumpAndSettle();
      expect(find.text('Fora do período.'), findsOneWidget);
      _expectFits(tester, keyboard: _keyboard);

      // Dia antes do mês.
      await tester.enterText(field, '03/01/2027');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(await result, DateTime(2027, 1, 3));
    });

    testWidgets('hora digitada, com erro e teclado aberto, em 200%', (
      tester,
    ) async {
      final context = await _pumpApp(tester, size: _smallPhone, textScale: 2);
      final result = _openTime(context);
      await tester.pumpAndSettle();
      expect(find.text('Insira o horário'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard);
      await tester.pumpAndSettle();
      _expectFits(tester, keyboard: _keyboard);

      final hour = _inDialog(find.byType(EditableText)).first;
      await tester.enterText(hour, '25');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Insira um horário válido'), findsOneWidget);
      _expectFits(tester, keyboard: _keyboard);

      await tester.enterText(hour, '20');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(await result, const TimeOfDay(hour: 20, minute: 30));
    });
  });
}
