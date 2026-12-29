import 'song.dart';

/// Repertório de músicas, guardado no aparelho.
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
