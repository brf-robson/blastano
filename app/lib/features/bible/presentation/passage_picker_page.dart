import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/app_icons.dart';
import '../../../core/design_system/tokens.dart';
import '../domain/bible_book.dart';
import '../domain/verse.dart';
import 'bible_providers.dart';

/// Abre o seletor de passagem e devolve o endereço escolhido.
Future<VerseRef?> pickPassage(
  BuildContext context, {
  required String translationId,
  required VerseRef current,
}) => Navigator.of(context, rootNavigator: true).push<VerseRef>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) =>
        PassagePickerPage(translationId: translationId, current: current),
  ),
);

/// Seletor de Livro → Capítulo → Versículo em grades de botões grandes.
///
/// Três toques levam a qualquer versículo; o versículo é opcional
/// ("Capítulo inteiro").
class PassagePickerPage extends StatefulWidget {
  const PassagePickerPage({
    super.key,
    required this.translationId,
    required this.current,
  });

  final String translationId;
  final VerseRef current;

  @override
  State<PassagePickerPage> createState() => _PassagePickerPageState();
}

class _PassagePickerPageState extends State<PassagePickerPage> {
  BibleBook? _book;
  int? _chapter;

  void _back() {
    setState(() {
      if (_chapter != null) {
        _chapter = null;
      } else {
        _book = null;
      }
    });
  }

  void _pickBook(BibleBook book) {
    setState(() => _book = book);
    // Livro de um capítulo só (Obadias, Judas...): pula para os versículos.
    if (book.chapterCount == 1) setState(() => _chapter = 1);
  }

  void _done(VerseRef ref) => Navigator.of(context).pop(ref);

  @override
  Widget build(BuildContext context) {
    final book = _book;
    final chapter = _chapter;
    final title = switch ((book, chapter)) {
      (null, _) => 'Escolha o livro',
      (final b?, null) => '${b.name}: capítulo',
      (final b?, final c?) => '${b.name} $c: versículo',
    };

    return PopScope(
      canPop: book == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          leading: IconButton(
            tooltip: book == null ? 'Fechar' : 'Voltar',
            icon: Icon(book == null ? AppIcons.close : AppIcons.previous),
            onPressed: book == null ? () => Navigator.of(context).pop() : _back,
          ),
        ),
        body: switch ((book, chapter)) {
          (null, _) => _BookGrid(current: widget.current, onPick: _pickBook),
          (final b?, null) => _NumberGrid(
            count: b.chapterCount,
            keyPrefix: 'chapter',
            highlighted: widget.current.book == b.id
                ? widget.current.chapter
                : null,
            semanticPrefix: 'Capítulo',
            onPick: (c) => setState(() => _chapter = c),
          ),
          (final b?, final c?) => _VersePicker(
            translationId: widget.translationId,
            chapter: VerseRef(b.id, c),
            onPick: _done,
          ),
        },
      ),
    );
  }
}

class _BookGrid extends StatelessWidget {
  const _BookGrid({required this.current, required this.onPick});

  final VerseRef current;
  final ValueChanged<BibleBook> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomScrollView(
      slivers: [
        for (final testament in Testament.values) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: Semantics(
                header: true,
                child: Text(testament.label, style: theme.textTheme.titleLarge),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            sliver: SliverGrid.builder(
              gridDelegate: _gridDelegate(context, extent: 112),
              itemCount: BibleBooks.of(testament).length,
              itemBuilder: (context, index) {
                final book = BibleBooks.of(testament).elementAt(index);
                return _GridButton(
                  key: ValueKey('book-${book.id}'),
                  label: book.abbreviation,
                  caption: book.name,
                  semanticLabel: book.name,
                  selected: book.id == current.book,
                  onTap: () => onPick(book),
                );
              },
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
      ],
    );
  }
}

class _VersePicker extends ConsumerWidget {
  const _VersePicker({
    required this.translationId,
    required this.chapter,
    required this.onPick,
  });

  final String translationId;
  final VerseRef chapter;
  final ValueChanged<VerseRef> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(verseCountProvider((translationId, chapter)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: FilledButton.icon(
            key: const ValueKey('whole-chapter'),
            onPressed: () => onPick(chapter),
            icon: const Icon(AppIcons.bible),
            label: const Text('Ler o capítulo inteiro'),
          ),
        ),
        Expanded(
          child: switch (count) {
            AsyncData(:final value) => _NumberGrid(
              count: value,
              keyPrefix: 'verse',
              semanticPrefix: 'Versículo',
              onPick: (v) => onPick(chapter.withVerse(v)),
            ),
            AsyncError() => const Center(
              child: Text('Não foi possível contar os versículos.'),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ],
    );
  }
}

/// Grade de números (capítulos ou versículos).
class _NumberGrid extends StatelessWidget {
  const _NumberGrid({
    required this.count,
    required this.keyPrefix,
    required this.semanticPrefix,
    required this.onPick,
    this.highlighted,
  });

  final int count;
  final String keyPrefix;
  final String semanticPrefix;
  final int? highlighted;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      gridDelegate: _gridDelegate(context, extent: 72),
      itemCount: count,
      itemBuilder: (context, index) {
        final number = index + 1;
        return _GridButton(
          key: ValueKey('$keyPrefix-$number'),
          label: '$number',
          semanticLabel: '$semanticPrefix $number',
          selected: number == highlighted,
          onTap: () => onPick(number),
        );
      },
    );
  }
}

/// Grade que cresce junto com o texto (A+), mantendo botões grandes.
SliverGridDelegate _gridDelegate(
  BuildContext context, {
  required double extent,
}) {
  final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
  final side = extent * scale;
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: side,
    mainAxisExtent: (extent < 100 ? 64 : 76) * scale,
    mainAxisSpacing: AppSpacing.sm,
    crossAxisSpacing: AppSpacing.sm,
  );
}

class _GridButton extends StatelessWidget {
  const _GridButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
    this.caption,
    this.selected = false,
  });

  final String label;
  final String? caption;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: foreground,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
