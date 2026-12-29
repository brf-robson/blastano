import 'song.dart';

/// Repertório de músicas, guardado no aparelho.
///
/// Se o banco não abrir por um motivo conhecido, as operações falham com
/// `SongsDatabaseException`, cujo texto pode ir para a tela. O texto de
/// qualquer outro erro não pode.
abstract interface class SongRepository {
  /// Músicas em ordem alfabética. [query] filtra por título ou artista,
  /// sem diferenciar acentos nem maiúsculas.
  Stream<List<SongSummary>> watchSongs({String query = ''});

  /// Música completa, ou `null` se foi apagada.
  Stream<Song?> watchSong(String id);

  /// Cria (sem id) ou atualiza a música. Devolve o id, um UUID.
  Future<String> save(Song song);

  Future<void> delete(String id);
}
