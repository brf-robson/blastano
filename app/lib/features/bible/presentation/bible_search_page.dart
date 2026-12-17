import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/app_icons.dart';
import '../../../core/design_system/tokens.dart';
import '../domain/bible_translation.dart';
import '../domain/reference_parser.dart';
import '../domain/verse.dart';
import 'bible_providers.dart';

/// Abre a busca e devolve o versículo escolhido.
Future<VerseRef?> searchBible(
  BuildContext context, {
  required BibleTranslation translation,
}) => Navigator.of(context, rootNavigator: true).push<VerseRef>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => BibleSearchPage(translation: translation),
  ),
);

/// Busca por referência ("Jo 3:16") ou por palavras ("amou o mundo").
class BibleSearchPage extends ConsumerStatefulWidget {
  const BibleSearchPage({super.key, required this.translation});

  final BibleTranslation translation;

  @override
  ConsumerState<BibleSearchPage> createState() => _BibleSearchPageState();
}

class _BibleSearchPageState extends ConsumerState<BibleSearchPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _query.trim();
    final reference = parseReference(query);
    final searchWords = query.length >= 2;
    final hits = searchWords
        ? ref.watch(bibleSearchProvider((widget.translation.id, query)))
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text('Buscar na ${widget.translation.abbreviation}'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: TextField(
              key: const ValueKey('bible-search-field'),
              autofocus: true,
              textInputAction: TextInputAction.search,
              style: theme.textTheme.titleMedium,
              decoration: const InputDecoration(
                prefixIcon: Icon(AppIcons.search),
                hintText: 'Jo 3:16 ou palavras do versículo',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
              onSubmitted: (_) {
                if (reference != null) Navigator.of(context).pop(reference);
              },
            ),
          ),
          if (reference != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: FilledButton.icon(
                key: const ValueKey('open-reference'),
                onPressed: () => Navigator.of(context).pop(reference),
                icon: const Icon(AppIcons.bible),
                label: Text('Abrir ${reference.label}'),
              ),
            ),
          Expanded(
            child: switch (hits) {
              null => _Hint(
                text:
                    'Digite uma referência (Sl 23, 1 Co 13:4) ou '
                    'palavras. Acentos não importam.',
              ),
              AsyncData(value: final list) when list.isEmpty => _Hint(
                text: 'Nenhum versículo com "$query".',
              ),
              AsyncData(value: final list) => ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final hit = list[index];
                  return ListTile(
                    key: ValueKey('hit-${hit.verse.ref}'),
                    minTileHeight: AppSizes.minTouchTarget,
                    title: Text(
                      hit.verse.ref.label,
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text.rich(
                      highlightSnippet(hit.snippet, theme),
                      style: theme.textTheme.bodyLarge,
                    ),
                    onTap: () => Navigator.of(context).pop(hit.verse.ref),
                  );
                },
              ),
              AsyncError() => const _Hint(text: 'Não foi possível buscar.'),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

/// Destaca em negrito os trechos marcados com `[ ]` pela busca.
TextSpan highlightSnippet(String snippet, ThemeData theme) {
  final spans = <TextSpan>[];
  final pattern = RegExp(r'\[([^\]]*)\]');
  var start = 0;
  for (final match in pattern.allMatches(snippet)) {
    spans.add(TextSpan(text: snippet.substring(start, match.start)));
    spans.add(
      TextSpan(
        text: match.group(1),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: theme.colorScheme.primary,
        ),
      ),
    );
    start = match.end;
  }
  spans.add(TextSpan(text: snippet.substring(start)));
  return TextSpan(children: spans);
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyLarge,
    ),
  );
}
