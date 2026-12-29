import '../../../shared/music/chord.dart';

/// O que o roteiro precisa saber de uma música do repertório.
class SongLink {
  const SongLink({
    required this.id,
    required this.title,
    this.artist = '',
    this.originalKey,
  });

  final String id;
  final String title;
  final String artist;
  final MusicalKey? originalKey;
}

/// Consulta ao repertório, sem conhecer a feature de músicas.
abstract interface class SongCatalog {
  /// Todas as músicas, por id. Um id ausente é uma música apagada, mas só
  /// depois que o catálogo carregou: se ele falhar, não dá para saber.
  Stream<Map<String, SongLink>> watchAll();
}
