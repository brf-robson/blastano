import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/app_icons.dart';
import '../../../core/design_system/tokens.dart';
import '../domain/bible_translation.dart';
import '../domain/verse.dart';
import 'bible_marks_page.dart';
import 'bible_providers.dart';
import 'bible_search_page.dart';
import 'passage_picker_page.dart';

/// Leitor bíblico offline: várias traduções, comparação lado a lado,
/// seletor em grade, busca, favoritos e anotações.
///
/// A mesma tela serve ao Membro e ao Técnico (a projeção chega na Fase 3).
class BiblePage extends ConsumerWidget {
  const BiblePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translations = ref.watch(bibleTranslationsProvider);
    return switch (translations) {
      AsyncData(:final value) when value.isNotEmpty => _BibleReader(
        translations: value,
      ),
      AsyncData() => const _Message(
        text: 'Nenhuma tradução da Bíblia instalada.',
      ),
      AsyncError() => _Message(
        text: 'Não foi possível abrir a Bíblia.',
        action: FilledButton(
          onPressed: () => ref.invalidate(bibleTranslationsProvider),
          child: const Text('Tentar de novo'),
        ),
      ),
      _ => const _Message(
        text: 'Preparando a Bíblia para leitura sem internet…',
        busy: true,
      ),
    };
  }
}

class _BibleReader extends ConsumerStatefulWidget {
  const _BibleReader({required this.translations});

  final List<BibleTranslation> translations;

  @override
  ConsumerState<_BibleReader> createState() => _BibleReaderState();
}

class _BibleReaderState extends ConsumerState<_BibleReader> {
  final _scroll = ScrollController();
  final _highlightKey = GlobalKey();
  VerseRef? _scrolledTo;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  BibleReaderController get _controller =>
      ref.read(bibleReaderProvider.notifier);

  /// Depois de abrir outra passagem, rola até o versículo (ou ao topo).
  void _scrollToPosition(VerseRef position) {
    if (_scrolledTo == position) return;
    final sameChapter = _scrolledTo?.chapterRef == position.chapterRef;
    _scrolledTo = position;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _highlightKey.currentContext;
      if (position.verse != null && target != null) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.15,
          duration: sameChapter
              ? const Duration(milliseconds: 250)
              : Duration.zero,
        );
      } else if (!sameChapter && _scroll.hasClients) {
        _scroll.jumpTo(0);
      }
    });
  }

  Future<void> _open(Future<VerseRef?> Function() picker) async {
    final picked = await picker();
    if (picked != null) _controller.goTo(picked);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bibleReaderProvider);
    final translations = widget.translations;
    final primary = state.primaryOf(translations);
    final secondary = state.secondaryOf(translations);
    final position = state.position;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Toolbar(
          position: position,
          translations: translations,
          primary: primary,
          secondary: secondary,
          onPickPassage: () => _open(
            () => pickPassage(
              context,
              translationId: primary.id,
              current: position,
            ),
          ),
          onSearch: () =>
              _open(() => searchBible(context, translation: primary)),
          onMarks: () =>
              _open(() => openBibleMarks(context, translationId: primary.id)),
        ),
        const Divider(height: 1),
        Expanded(
          child: _ChapterView(
            position: position,
            primary: primary,
            secondary: secondary,
            scrollController: _scroll,
            highlightKey: _highlightKey,
            onLoaded: () => _scrollToPosition(position),
          ),
        ),
        const Divider(height: 1),
        _ChapterNavigation(
          position: position,
          onPrevious: _controller.previousChapter,
          onNext: _controller.nextChapter,
        ),
      ],
    );
  }
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({
    required this.position,
    required this.translations,
    required this.primary,
    required this.secondary,
    required this.onPickPassage,
    required this.onSearch,
    required this.onMarks,
  });

  final VerseRef position;
  final List<BibleTranslation> translations;
  final BibleTranslation primary;
  final BibleTranslation? secondary;
  final VoidCallback onPickPassage;
  final VoidCallback onSearch;
  final VoidCallback onMarks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(bibleReaderProvider.notifier);
    final comparing = secondary != null;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            key: const ValueKey('bible-passage-button'),
            onPressed: onPickPassage,
            icon: const Icon(AppIcons.bible),
            label: Text(position.chapterRef.label),
          ),
          _TranslationButton(
            key: const ValueKey('bible-translation-button'),
            title: 'Tradução',
            selected: primary,
            options: translations,
            onSelected: controller.selectTranslation,
          ),
          if (translations.length > 1)
            IconButton.outlined(
              key: const ValueKey('bible-compare-toggle'),
              tooltip: comparing
                  ? 'Parar de comparar'
                  : 'Comparar duas traduções',
              isSelected: comparing,
              onPressed: () => controller.toggleCompare(translations),
              icon: const Icon(AppIcons.compare),
              selectedIcon: const Icon(AppIcons.compare, fill: 1),
            ),
          if (secondary case final secondary?)
            _TranslationButton(
              key: const ValueKey('bible-compare-translation'),
              title: 'Comparar com',
              selected: secondary,
              options: [
                for (final t in translations)
                  if (t.id != primary.id) t,
              ],
              onSelected: controller.selectCompareTranslation,
            ),
          IconButton.outlined(
            key: const ValueKey('bible-search-button'),
            tooltip: 'Buscar',
            onPressed: onSearch,
            icon: const Icon(AppIcons.search),
          ),
          IconButton.outlined(
            key: const ValueKey('bible-marks-button'),
            tooltip: 'Favoritos e anotações',
            onPressed: onMarks,
            icon: const Icon(AppIcons.marks),
          ),
        ],
      ),
    );
  }
}

/// Botão com a sigla da tradução; abre a lista para trocar.
class _TranslationButton extends StatelessWidget {
  const _TranslationButton({
    super.key,
    required this.title,
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  final String title;
  final BibleTranslation selected;
  final List<BibleTranslation> options;
  final ValueChanged<String> onSelected;

  Future<void> _choose(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final t in options)
              ListTile(
                key: ValueKey('translation-${t.id}'),
                minTileHeight: AppSizes.minTouchTarget,
                selected: t.id == selected.id,
                leading: Icon(
                  t.id == selected.id ? AppIcons.selected : AppIcons.bible,
                  fill: t.id == selected.id ? 1 : 0,
                ),
                title: Text('${t.abbreviation} · ${t.name}'),
                subtitle: Text(t.license),
                onTap: () => Navigator.of(context).pop(t.id),
              ),
          ],
        ),
      ),
    );
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => _choose(context),
    icon: const Icon(AppIcons.translation),
    label: Text(selected.abbreviation),
  ).withTooltip('$title: ${selected.name}');
}

extension on Widget {
  Widget withTooltip(String message) => Tooltip(message: message, child: this);
}

class _ChapterView extends ConsumerWidget {
  const _ChapterView({
    required this.position,
    required this.primary,
    required this.secondary,
    required this.scrollController,
    required this.highlightKey,
    required this.onLoaded,
  });

  final VerseRef position;
  final BibleTranslation primary;
  final BibleTranslation? secondary;
  final ScrollController scrollController;
  final GlobalKey highlightKey;
  final VoidCallback onLoaded;

  /// Largura a partir da qual as duas traduções ficam em colunas.
  static const sideBySideWidth = 600.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chapter = position.chapterRef;
    final main = ref.watch(chapterProvider((primary.id, chapter)));
    final other = secondary == null
        ? null
        : ref.watch(chapterProvider((secondary!.id, chapter)));
    final favorites = {
      for (final f in ref.watch(favoritesProvider).value ?? const []) f.ref,
    };
    final notes = {
      for (final n in ref.watch(notesProvider).value ?? const []) n.ref: n,
    };

    if (main.hasError || (other?.hasError ?? false)) {
      return const _Message(text: 'Não foi possível ler este capítulo.');
    }
    final verses = main.value;
    final otherVerses = other?.value;
    if (verses == null || (other != null && otherVerses == null)) {
      return const Center(child: CircularProgressIndicator());
    }
    onLoaded();

    final byNumber = {
      for (final v in otherVerses ?? const <Verse>[]) v.number: v,
    };
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            secondary != null && constraints.maxWidth >= sideBySideWidth;
        return SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: columns ? 1200 : AppSizes.readableWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      chapter.label,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (columns) ...[
                    _ColumnHeaders(primary: primary, secondary: secondary!),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (verses.isEmpty)
                    Text(
                      'Este capítulo não está nesta tradução.',
                      style: theme.textTheme.bodyLarge,
                    ),
                  for (final verse in verses)
                    _VerseTile(
                      key: verse.number == position.verse
                          ? highlightKey
                          : ValueKey('verse-${verse.number}'),
                      verse: verse,
                      other: byNumber[verse.number],
                      otherTranslation: secondary,
                      columns: columns,
                      highlighted: verse.number == position.verse,
                      favorite: favorites.contains(verse.ref),
                      hasNote: notes.containsKey(verse.ref),
                      onTap: verse.isTitle
                          ? null
                          : () => _showVerseActions(
                              context,
                              ref,
                              verse: verse,
                              translation: primary,
                              favorite: favorites.contains(verse.ref),
                              note: notes[verse.ref]?.text,
                            ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  _Credits(primary: primary, secondary: secondary),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ColumnHeaders extends StatelessWidget {
  const _ColumnHeaders({required this.primary, required this.secondary});

  final BibleTranslation primary;
  final BibleTranslation secondary;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: Theme.of(context).colorScheme.primary);
    return Row(
      children: [
        Expanded(child: Text(primary.name, style: style)),
        const SizedBox(width: AppSpacing.lg),
        Expanded(child: Text(secondary.name, style: style)),
      ],
    );
  }
}

class _VerseTile extends StatelessWidget {
  const _VerseTile({
    super.key,
    required this.verse,
    required this.other,
    required this.otherTranslation,
    required this.columns,
    required this.highlighted,
    required this.favorite,
    required this.hasNote,
    required this.onTap,
  });

  final Verse verse;
  final Verse? other;
  final BibleTranslation? otherTranslation;
  final bool columns;
  final bool highlighted;
  final bool favorite;
  final bool hasNote;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textStyle = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 20,
      height: 1.5,
      color: highlighted ? scheme.onPrimaryContainer : null,
      fontStyle: verse.isTitle ? FontStyle.italic : null,
    );

    Widget text(Verse? v, {bool marks = false}) {
      if (v == null) {
        return Text(
          '—',
          style: textStyle?.copyWith(color: scheme.onSurfaceVariant),
        );
      }
      return Text.rich(
        TextSpan(
          children: [
            if (!v.isTitle)
              TextSpan(
                text: '${v.number} ',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: highlighted ? null : scheme.primary,
                ),
              ),
            if (marks && favorite)
              _iconSpan(AppIcons.favorite, 'Favorito', scheme, highlighted),
            if (marks && hasNote)
              _iconSpan(AppIcons.note, 'Tem anotação', scheme, highlighted),
            TextSpan(text: v.text),
          ],
        ),
        style: textStyle,
      );
    }

    final Widget body;
    if (otherTranslation == null) {
      body = text(verse, marks: true);
    } else if (columns) {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: text(verse, marks: true)),
          const SizedBox(width: AppSpacing.lg),
          Expanded(child: text(other)),
        ],
      );
    } else {
      // Tela estreita: a segunda tradução logo abaixo, em destaque.
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          text(verse, marks: true),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
              border: Border(left: BorderSide(color: scheme.primary, width: 4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  otherTranslation!.abbreviation,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
                text(other),
              ],
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        color: highlighted ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: body,
          ),
        ),
      ),
    );
  }

  static InlineSpan _iconSpan(
    IconData icon,
    String label,
    ColorScheme scheme,
    bool highlighted,
  ) => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: Icon(
        icon,
        size: 20,
        fill: 1,
        semanticLabel: label,
        color: highlighted ? scheme.onPrimaryContainer : scheme.tertiary,
      ),
    ),
  );
}

/// Crédito exigido pelas licenças, sempre no fim do capítulo.
class _Credits extends StatelessWidget {
  const _Credits({required this.primary, required this.secondary});

  final BibleTranslation primary;
  final BibleTranslation? secondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = [primary, ?secondary];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final t in shown)
          Text(
            '${t.name} (${t.abbreviation}) · ${t.license}',
            style: theme.textTheme.bodySmall,
          ),
        TextButton.icon(
          key: const ValueKey('bible-credits'),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Créditos das traduções'),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final t in shown) ...[
                      Text(t.name, style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Text(t.attribution),
                      Text(t.sourceUrl, style: theme.textTheme.bodySmall),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Fechar'),
                ),
              ],
            ),
          ),
          icon: const Icon(AppIcons.info),
          label: const Text('Créditos e licença'),
        ),
      ],
    );
  }
}

class _ChapterNavigation extends StatelessWidget {
  const _ChapterNavigation({
    required this.position,
    required this.onPrevious,
    required this.onNext,
  });

  final VerseRef position;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final previous = position.previousChapter;
    final next = position.nextChapter;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const ValueKey('previous-chapter'),
              onPressed: previous == null ? null : onPrevious,
              icon: const Icon(AppIcons.previous),
              label: Text(
                previous?.shortLabel ?? 'Início',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: FilledButton.tonalIcon(
              key: const ValueKey('next-chapter'),
              onPressed: next == null ? null : onNext,
              iconAlignment: IconAlignment.end,
              icon: const Icon(AppIcons.next),
              label: Text(
                next?.shortLabel ?? 'Fim',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showVerseActions(
  BuildContext context,
  WidgetRef ref, {
  required Verse verse,
  required BibleTranslation translation,
  required bool favorite,
  required String? note,
}) async {
  ref.read(bibleReaderProvider.notifier).goTo(verse.ref);
  final repository = ref.read(bibleRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);

  final action = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              '${verse.ref.label} (${translation.abbreviation})',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final (key, icon, label) in [
            (
              'favorite',
              AppIcons.favorite,
              favorite ? 'Remover dos favoritos' : 'Favoritar',
            ),
            (
              'note',
              AppIcons.note,
              note == null ? 'Anotar' : 'Editar anotação',
            ),
            ('copy', AppIcons.copy, 'Copiar versículo'),
          ])
            ListTile(
              key: ValueKey('action-$key'),
              minTileHeight: AppSizes.minTouchTarget,
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.of(context).pop(key),
            ),
        ],
      ),
    ),
  );
  if (!context.mounted) return;

  switch (action) {
    case 'favorite':
      await repository.setFavorite(verse.ref, favorite: !favorite);
    case 'note':
      final text = await showDialog<String>(
        context: context,
        useRootNavigator: true,
        builder: (_) => _NoteDialog(ref: verse.ref, initial: note),
      );
      if (text != null) await repository.saveNote(verse.ref, text);
    case 'copy':
      await Clipboard.setData(
        ClipboardData(
          text:
              '“${verse.text}” ${verse.ref.label} (${translation.abbreviation})',
        ),
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Versículo copiado')),
      );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.ref, required this.initial});

  final VerseRef ref;
  final String? initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Anotação em ${widget.ref.label}'),
    content: TextField(
      key: const ValueKey('note-field'),
      controller: _text,
      autofocus: true,
      minLines: 3,
      maxLines: 8,
      decoration: const InputDecoration(
        hintText: 'Escreva sua anotação',
        border: OutlineInputBorder(),
      ),
    ),
    actions: [
      if (widget.initial != null)
        TextButton(
          key: const ValueKey('note-delete'),
          onPressed: () => Navigator.of(context).pop(''),
          child: const Text('Apagar'),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        key: const ValueKey('note-save'),
        onPressed: () => Navigator.of(context).pop(_text.text),
        child: const Text('Salvar'),
      ),
    ],
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action, this.busy = false});

  final String text;
  final Widget? action;
  final bool busy;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.md),
            action!,
          ],
        ],
      ),
    ),
  );
}
