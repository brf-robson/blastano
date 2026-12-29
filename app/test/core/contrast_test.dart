import 'dart:math' as math;

import 'package:blastano/app/app.dart';
import 'package:blastano/core/design_system/app_icons.dart';
import 'package:blastano/core/design_system/app_theme.dart';
import 'package:blastano/core/design_system/widgets/large_option_card.dart';
import 'package:blastano/shared/widgets/date_time_pickers.dart';
import 'package:blastano/shared/widgets/message_view.dart';
import 'package:blastano/shared/widgets/notice_card.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Contraste da WCAG 2: de 1 (cores iguais) a 21 (preto e branco).
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

typedef _Pair = ({String name, Color foreground, Color background});

/// Todos os pares de texto (ou ícone) e fundo da paleta que o app pode usar.
List<_Pair> _palettePairs(ThemeData theme) {
  final s = theme.colorScheme;
  final surfaces = {
    'surface': s.surface,
    'surfaceContainerLowest': s.surfaceContainerLowest,
    'surfaceContainerLow': s.surfaceContainerLow,
    'surfaceContainer': s.surfaceContainer,
    'surfaceContainerHigh': s.surfaceContainerHigh,
    'surfaceContainerHighest': s.surfaceContainerHighest,
  };
  final onSurfaces = {
    'onSurface': s.onSurface,
    'onSurfaceVariant': s.onSurfaceVariant,
    'primary': s.primary,
    'secondary': s.secondary,
    'tertiary': s.tertiary,
    'error': s.error,
  };
  _Pair pair(String name, Color foreground, Color background) =>
      (name: name, foreground: foreground, background: background);
  return [
    for (final f in onSurfaces.entries)
      for (final b in surfaces.entries)
        pair('${f.key} em ${b.key}', f.value, b.value),
    pair('onPrimary em primary', s.onPrimary, s.primary),
    pair('onSecondary em secondary', s.onSecondary, s.secondary),
    pair('onTertiary em tertiary', s.onTertiary, s.tertiary),
    pair('onError em error', s.onError, s.error),
    pair(
      'onPrimaryContainer em primaryContainer',
      s.onPrimaryContainer,
      s.primaryContainer,
    ),
    pair(
      'onSecondaryContainer em secondaryContainer',
      s.onSecondaryContainer,
      s.secondaryContainer,
    ),
    pair(
      'onTertiaryContainer em tertiaryContainer',
      s.onTertiaryContainer,
      s.tertiaryContainer,
    ),
    pair(
      'onErrorContainer em errorContainer',
      s.onErrorContainer,
      s.errorContainer,
    ),
    pair(
      'onInverseSurface em inverseSurface',
      s.onInverseSurface,
      s.inverseSurface,
    ),
    pair(
      'inversePrimary em inverseSurface',
      s.inversePrimary,
      s.inverseSurface,
    ),
  ];
}

/// Pares que estão mesmo na tela: a cor de cada trecho de texto ou ícone e a
/// cor do que está pintado atrás dele.
///
/// O ícone da aba selecionada fica fora daqui porque o indicador é pintado ao
/// lado dele, e não atrás, na árvore; ele tem um teste próprio.
List<_Pair> _renderedPairs(WidgetTester tester) {
  final pairs = <_Pair>[];
  final selectedTab = find
      .descendant(
        of: find.byIcon(AppIcons.bible),
        matching: find.byType(RichText),
      )
      .evaluate();
  for (final element in find.byType(RichText).hitTestable().evaluate()) {
    if (selectedTab.contains(element)) continue;
    final background = _backgroundOf(element);
    (element.renderObject! as RenderParagraph).text.visitChildren((span) {
      if (span is TextSpan && (span.text ?? '').trim().isNotEmpty) {
        // Os trechos herdam a cor do texto que os contém.
        final color =
            span.style?.color ??
            (element.widget as RichText).text.style!.color!;
        final icon = element.findAncestorWidgetOfExactType<Icon>()?.icon;
        pairs.add((
          name: icon == null ? '"${span.text}"' : '$icon',
          foreground: Color.alphaBlend(color, background),
          background: background,
        ));
      }
      return true;
    });
  }
  return pairs;
}

Color _backgroundOf(Element element) {
  final layers = <Color>[];
  element.visitAncestorElements((ancestor) {
    final color = switch (ancestor.widget) {
      Material(:final type, :final color)
          when type != MaterialType.transparency =>
        color,
      ColoredBox(:final color) => color,
      DecoratedBox(decoration: BoxDecoration(:final color)) => color,
      DecoratedBox(decoration: ShapeDecoration(:final color)) => color,
      Ink(decoration: BoxDecoration(:final color)) => color,
      Ink(decoration: ShapeDecoration(:final color)) => color,
      _ => null,
    };
    if (color != null && color.a > 0) layers.add(color);
    return color?.a != 1;
  });
  expect(layers.last.a, 1, reason: 'Nenhum fundo opaco atrás do texto.');
  return layers.reversed.reduce((below, above) {
    return Color.alphaBlend(above, below);
  });
}

void _expectContrast(List<_Pair> pairs, double minimum) {
  expect(pairs, isNotEmpty);
  final failures = [
    for (final p in pairs)
      if (contrast(p.foreground, p.background) < minimum)
        '${p.name}: '
            '${contrast(p.foreground, p.background).toStringAsFixed(2)}:1',
  ];
  expect(failures, isEmpty, reason: 'Mínimo de $minimum:1');
}

class _Gallery extends StatelessWidget {
  const _Gallery();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    void nothing() {}
    return Scaffold(
      appBar: AppBar(title: const Text('Barra')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nothing,
        icon: const Icon(AppIcons.add),
        label: const Text('Flutuante'),
      ),
      bottomNavigationBar: NavigationBar(
        destinations: const [
          NavigationDestination(icon: Icon(AppIcons.bible), label: 'Aba 1'),
          NavigationDestination(icon: Icon(AppIcons.notices), label: 'Aba 2'),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            NoticeCard(
              text: 'Aviso',
              actions: [
                TextButton(onPressed: nothing, child: const Text('Ação')),
              ],
            ),
            MessageView(
              text: 'Mensagem',
              action: FilledButton(
                onPressed: nothing,
                child: const Text('Tentar de novo'),
              ),
            ),
            for (final selected in [false, true])
              LargeOptionCard(
                icon: AppIcons.song,
                title: 'Opção $selected',
                description: 'Descrição',
                selected: selected,
                onTap: nothing,
              ),
            FilledButton.tonal(onPressed: nothing, child: const Text('Tonal')),
            OutlinedButton(onPressed: nothing, child: const Text('Contorno')),
            IconButton.filled(
              onPressed: nothing,
              icon: const Icon(AppIcons.save),
            ),
            IconButton.outlined(
              onPressed: nothing,
              icon: const Icon(AppIcons.edit),
            ),
            const ListTile(
              leading: Icon(AppIcons.sermon),
              title: Text('Linha'),
              subtitle: Text('Detalhe'),
            ),
            const TextField(
              decoration: InputDecoration(
                labelText: 'Rótulo',
                helperText: 'Ajuda',
                border: OutlineInputBorder(),
              ),
            ),
            const TextField(
              decoration: InputDecoration(
                labelText: 'Campo com erro',
                errorText: 'Erro',
                border: OutlineInputBorder(),
              ),
            ),
            ColoredBox(
              color: scheme.primaryContainer,
              child: Text(
                'Versículo em destaque',
                style: TextStyle(color: scheme.onPrimaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  test('a conta segue a WCAG', () {
    expect(contrast(Colors.black, Colors.white), closeTo(21, 0.001));
    expect(contrast(Colors.white, Colors.white), 1);
    // Cinza de referência: o mais claro que passa em 4,5:1 sobre branco.
    expect(
      contrast(const Color(0xFF767676), Colors.white),
      closeTo(4.54, 0.01),
    );
  });

  for (final (name, build, minimum) in [
    ('Claro', AppTheme.light, 4.5),
    ('Escuro', AppTheme.dark, 4.5),
    ('Alto Contraste', AppTheme.highContrast, 7.0),
  ]) {
    group('$name, mínimo de $minimum:1', () {
      Future<BuildContext> pumpGallery(WidgetTester tester) async {
        tester.view.physicalSize = const Size(600, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: build(),
            locale: BlastanoApp.locale,
            supportedLocales: const [BlastanoApp.locale],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const _Gallery(),
          ),
        );
        await tester.pumpAndSettle();
        return tester.element(find.byType(SingleChildScrollView).first);
      }

      test('pares da paleta', () {
        _expectContrast(_palettePairs(build()), minimum);
      });

      testWidgets('componentes na tela', (tester) async {
        await pumpGallery(tester);
        _expectContrast(_renderedPairs(tester), minimum);
      });

      testWidgets('aba selecionada', (tester) async {
        final context = await pumpGallery(tester);
        final theme = Theme.of(context);
        final icon = tester.widget<RichText>(
          find
              .descendant(
                of: find.byIcon(AppIcons.bible),
                matching: find.byType(RichText),
              )
              .first,
        );
        _expectContrast([
          (
            name: 'ícone sobre o indicador',
            foreground: icon.text.style!.color!,
            background:
                theme.navigationBarTheme.indicatorColor ??
                theme.colorScheme.secondaryContainer,
          ),
        ], minimum);
      });

      testWidgets('mês e setas do calendário', (tester) async {
        final context = await pumpGallery(tester);
        pickDate(
          context,
          initialDate: DateTime(2027, 1, 3),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        await tester.pumpAndSettle();
        final pairs = _renderedPairs(tester);
        for (final name in [
          '"janeiro de 2027"',
          '${Icons.arrow_drop_down}',
          '${Icons.chevron_left}',
          '${Icons.chevron_right}',
        ]) {
          _expectContrast(
            pairs.where((pair) => pair.name == name).toList(),
            minimum,
          );
        }
      });

      for (final (what, open) in <(String, void Function(BuildContext))>[
        (
          'diálogo',
          (context) => showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Título'),
              content: const Text('Corpo'),
              actions: [
                TextButton(onPressed: () {}, child: const Text('Cancelar')),
              ],
            ),
          ),
        ),
        (
          'folha inferior',
          (context) => showModalBottomSheet<void>(
            context: context,
            builder: (_) => const ListTile(title: Text('Opção')),
          ),
        ),
        (
          'confirmação curta',
          (context) => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Salvo'),
              action: SnackBarAction(label: 'Desfazer', onPressed: () {}),
            ),
          ),
        ),
        (
          'seletor de data',
          (context) => pickDate(
            context,
            initialDate: DateTime(2027, 1, 3),
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          ),
        ),
        (
          'seletor de hora',
          (context) => pickTime(
            context,
            initialTime: const TimeOfDay(hour: 19, minute: 0),
          ),
        ),
      ]) {
        testWidgets(what, (tester) async {
          final context = await pumpGallery(tester);
          open(context);
          await tester.pumpAndSettle();
          _expectContrast(_renderedPairs(tester), minimum);
        });
      }
    });
  }
}
