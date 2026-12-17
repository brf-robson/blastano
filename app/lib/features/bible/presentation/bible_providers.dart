import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/bible_database.dart';
import '../data/bible_importer.dart';
import '../data/drift_bible_repository.dart';
import '../domain/bible_repository.dart';
import '../domain/bible_translation.dart';
import '../domain/verse.dart';
import '../domain/verse_marks.dart';

/// Banco local. Nos testes, sobrescreva com um banco em memória.
final bibleDatabaseProvider = Provider<BibleDatabase>((ref) {
  final db = BibleDatabase.open();
  ref.onDispose(db.close);
  return db;
});

/// De onde vêm os pacotes das traduções (assets do app).
final biblePackageSourceProvider = Provider<BiblePackageSource>(
  (ref) => AssetBiblePackageSource(),
);

/// Instala no banco as traduções que vêm no app.
final bibleImporterProvider = Provider<BibleImporter>(
  (ref) => BibleImporter(
    ref.watch(bibleDatabaseProvider),
    ref.watch(biblePackageSourceProvider),
  ),
);

final bibleRepositoryProvider = Provider<BibleRepository>(
  (ref) => DriftBibleRepository(ref.watch(bibleDatabaseProvider)),
);

/// Traduções prontas para leitura. Na primeira abertura, importa os textos
/// para o banco (leva poucos segundos); depois só confere as versões.
final bibleTranslationsProvider = FutureProvider<List<BibleTranslation>>((
  ref,
) async {
  await ref.watch(bibleImporterProvider).ensureInstalled();
  return ref.watch(bibleRepositoryProvider).translations();
});

/// Versículos de um capítulo numa tradução.
final chapterProvider = FutureProvider.autoDispose
    .family<List<Verse>, (String, VerseRef)>(
      (ref, args) =>
          ref.watch(bibleRepositoryProvider).chapter(args.$1, args.$2),
    );

/// Quantos versículos tem um capítulo (para a grade de versículos).
final verseCountProvider = FutureProvider.autoDispose
    .family<int, (String, VerseRef)>(
      (ref, args) =>
          ref.watch(bibleRepositoryProvider).verseCount(args.$1, args.$2),
    );

/// Busca por palavras numa tradução.
final bibleSearchProvider = FutureProvider.autoDispose
    .family<List<SearchHit>, (String, String)>(
      (ref, args) =>
          ref.watch(bibleRepositoryProvider).search(args.$1, args.$2),
    );

final favoritesProvider = StreamProvider<List<FavoriteVerse>>(
  (ref) => ref.watch(bibleRepositoryProvider).watchFavorites(),
);

final notesProvider = StreamProvider<List<VerseNote>>(
  (ref) => ref.watch(bibleRepositoryProvider).watchNotes(),
);

/// Onde a pessoa está lendo, em qual tradução e com qual comparação.
class BibleReaderState {
  const BibleReaderState({
    this.position = defaultPosition,
    this.translationId,
    this.compareId,
  });

  /// João 3 na primeira abertura.
  static const defaultPosition = VerseRef(43, 3);

  /// Capítulo aberto; [VerseRef.verse] é o versículo destacado, se houver.
  final VerseRef position;

  /// Tradução principal escolhida (nulo: a primeira instalada).
  final String? translationId;

  /// Segunda tradução, mostrada ao lado. Nulo: sem comparação.
  final String? compareId;

  bool get comparing => compareId != null;

  /// Tradução principal entre as instaladas.
  BibleTranslation primaryOf(List<BibleTranslation> available) => available
      .firstWhere((t) => t.id == translationId, orElse: () => available.first);

  /// Tradução de comparação entre as instaladas (diferente da principal).
  BibleTranslation? secondaryOf(List<BibleTranslation> available) {
    if (compareId == null || available.length < 2) return null;
    final primary = primaryOf(available);
    final others = available.where((t) => t.id != primary.id);
    return others.firstWhere(
      (t) => t.id == compareId,
      orElse: () => others.first,
    );
  }
}

final bibleReaderProvider =
    NotifierProvider<BibleReaderController, BibleReaderState>(
      BibleReaderController.new,
    );

/// Guarda a posição de leitura e as traduções escolhidas no dispositivo.
class BibleReaderController extends Notifier<BibleReaderState> {
  static const positionKey = 'bible.position';
  static const translationKey = 'bible.translation';
  static const compareKey = 'bible.compare';

  @override
  BibleReaderState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return BibleReaderState(
      position:
          _decode(prefs.getString(positionKey)) ??
          BibleReaderState.defaultPosition,
      translationId: prefs.getString(translationKey),
      compareId: prefs.getString(compareKey),
    );
  }

  /// Abre um capítulo (e destaca o versículo, se vier).
  void goTo(VerseRef ref) {
    _set(
      BibleReaderState(
        position: ref,
        translationId: state.translationId,
        compareId: state.compareId,
      ),
    );
  }

  void nextChapter() {
    final next = state.position.nextChapter;
    if (next != null) goTo(next);
  }

  void previousChapter() {
    final previous = state.position.previousChapter;
    if (previous != null) goTo(previous);
  }

  void selectTranslation(String id) {
    _set(
      BibleReaderState(
        position: state.position,
        translationId: id,
        // Comparar com a mesma tradução não faz sentido: troca de lugar.
        compareId: state.compareId == id
            ? state.translationId
            : state.compareId,
      ),
    );
  }

  void selectCompareTranslation(String? id) {
    _set(
      BibleReaderState(
        position: state.position,
        translationId: state.translationId,
        compareId: id,
      ),
    );
  }

  /// Liga a comparação com a primeira outra tradução, ou desliga.
  void toggleCompare(List<BibleTranslation> available) {
    if (state.comparing) return selectCompareTranslation(null);
    final primary = state.primaryOf(available);
    final other = available.where((t) => t.id != primary.id).firstOrNull;
    if (other != null) selectCompareTranslation(other.id);
  }

  void _set(BibleReaderState next) {
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setString(positionKey, _encode(next.position));
    _store(translationKey, next.translationId);
    _store(compareKey, next.compareId);
  }

  void _store(String key, String? value) {
    final prefs = ref.read(sharedPreferencesProvider);
    if (value == null) {
      prefs.remove(key);
    } else {
      prefs.setString(key, value);
    }
  }

  static String _encode(VerseRef ref) =>
      '${ref.book}:${ref.chapter}:${ref.verse ?? ''}';

  static VerseRef? _decode(String? value) {
    final parts = value?.split(':');
    if (parts == null || parts.length != 3) return null;
    final book = int.tryParse(parts[0]);
    final chapter = int.tryParse(parts[1]);
    if (book == null || chapter == null || book < 1 || book > 66) return null;
    return VerseRef(book, chapter, int.tryParse(parts[2]));
  }
}
