import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/app_icons.dart';
import '../../../core/design_system/tokens.dart';
import '../domain/verse.dart';
import 'bible_providers.dart';

/// Abre favoritos e anotações; devolve o versículo tocado.
Future<VerseRef?> openBibleMarks(
  BuildContext context, {
  required String translationId,
}) => Navigator.of(context, rootNavigator: true).push<VerseRef>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => BibleMarksPage(translationId: translationId),
  ),
);

/// Favoritos e anotações pessoais, guardados só neste dispositivo.
class BibleMarksPage extends ConsumerWidget {
  const BibleMarksPage({super.key, required this.translationId});

  final String translationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);
    final notes = ref.watch(notesProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Favoritos e anotações'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(AppIcons.favorite), text: 'Favoritos'),
              Tab(icon: Icon(AppIcons.note), text: 'Anotações'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _MarkList(
              empty:
                  'Toque num versículo e escolha "Favoritar" para '
                  'guardá-lo aqui.',
              items: [
                for (final favorite in favorites.value ?? const [])
                  _Mark(
                    ref: favorite.ref,
                    body: _VerseText(
                      translationId: translationId,
                      ref: favorite.ref,
                    ),
                    onRemove: () => ref
                        .read(bibleRepositoryProvider)
                        .setFavorite(favorite.ref, favorite: false),
                    removeLabel: 'Remover dos favoritos',
                  ),
              ],
            ),
            _MarkList(
              empty:
                  'Toque num versículo e escolha "Anotar" para '
                  'escrever uma anotação.',
              items: [
                for (final note in notes.value ?? const [])
                  _Mark(
                    ref: note.ref,
                    body: Text(note.text),
                    onRemove: () => ref
                        .read(bibleRepositoryProvider)
                        .saveNote(note.ref, ''),
                    removeLabel: 'Apagar anotação',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Mark {
  const _Mark({
    required this.ref,
    required this.body,
    required this.onRemove,
    required this.removeLabel,
  });

  final VerseRef ref;
  final Widget body;
  final VoidCallback onRemove;
  final String removeLabel;
}

class _MarkList extends StatelessWidget {
  const _MarkList({required this.items, required this.empty});

  final List<_Mark> items;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          empty,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = items[index];
        return ListTile(
          key: ValueKey('mark-${item.ref}'),
          minTileHeight: AppSizes.minTouchTarget,
          title: Text(item.ref.label, style: theme.textTheme.titleMedium),
          subtitle: DefaultTextStyle.merge(
            style: theme.textTheme.bodyLarge,
            child: item.body,
          ),
          trailing: IconButton(
            tooltip: item.removeLabel,
            icon: const Icon(AppIcons.delete),
            onPressed: item.onRemove,
          ),
          onTap: () => Navigator.of(context).pop(item.ref),
        );
      },
    );
  }
}

/// Texto de um versículo na tradução atual.
class _VerseText extends ConsumerWidget {
  const _VerseText({required this.translationId, required this.ref});

  final String translationId;
  final VerseRef ref;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final chapter = widgetRef.watch(
      chapterProvider((translationId, ref.chapterRef)),
    );
    final text = chapter.value
        ?.where((v) => v.ref == ref)
        .map((v) => v.text)
        .firstOrNull;
    return Text(text ?? '…');
  }
}
