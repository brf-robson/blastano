import 'verse.dart';

/// Versículo marcado como favorito.
class FavoriteVerse {
  const FavoriteVerse({required this.ref, required this.createdAt});

  final VerseRef ref;
  final DateTime createdAt;
}

/// Anotação pessoal num versículo. Fica só no dispositivo.
class VerseNote {
  const VerseNote({
    required this.ref,
    required this.text,
    required this.updatedAt,
  });

  final VerseRef ref;
  final String text;
  final DateTime updatedAt;
}

/// Resultado da busca por palavras.
class SearchHit {
  const SearchHit({required this.verse, required this.snippet});

  final Verse verse;

  /// Trecho do versículo com os termos encontrados entre colchetes
  /// (`[assim]`), para o destaque na tela.
  final String snippet;
}
