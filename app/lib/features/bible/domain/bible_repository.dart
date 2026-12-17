import 'bible_translation.dart';
import 'verse.dart';
import 'verse_marks.dart';

/// Acesso ao texto bíblico e às marcações pessoais, tudo offline.
abstract interface class BibleRepository {
  /// Traduções instaladas, na ordem em que aparecem no seletor.
  Future<List<BibleTranslation>> translations();

  /// Versículos de um capítulo, incluindo o título (versículo 0) se houver.
  Future<List<Verse>> chapter(String translationId, VerseRef chapter);

  /// Quantidade de versículos de um capítulo (para o seletor em grade).
  Future<int> verseCount(String translationId, VerseRef chapter);

  /// Busca por palavras, sem diferenciar acentos nem maiúsculas.
  Future<List<SearchHit>> search(
    String translationId,
    String query, {
    int limit = 100,
  });

  Stream<List<FavoriteVerse>> watchFavorites();
  Future<void> setFavorite(VerseRef ref, {required bool favorite});

  Stream<List<VerseNote>> watchNotes();

  /// Salva a anotação; texto vazio apaga.
  Future<void> saveNote(VerseRef ref, String text);
}
