import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/drift_song_repository.dart';
import '../data/songs_database.dart';
import '../domain/chord.dart';
import '../domain/song.dart';
import '../domain/song_repository.dart';

/// Banco do repertório. Nos testes, sobrescreva com um banco em memória.
final songsDatabaseProvider = Provider<SongsDatabase>((ref) {
  final db = SongsDatabase.open();
  ref.onDispose(db.close);
  return db;
});

/// Fecha o banco e abre outra vez, e com ele as listas e músicas na tela.
///
/// O Drift guarda o erro de abertura e o devolve a cada consulta: repetir só
/// a consulta falharia sempre, mesmo com a causa já resolvida.
void reopenSongsDatabase(WidgetRef ref) =>
    ref.invalidate(songsDatabaseProvider);

final songRepositoryProvider = Provider<SongRepository>(
  (ref) => DriftSongRepository(ref.watch(songsDatabaseProvider)),
);

/// Músicas do repertório, filtradas pelo texto da busca.
final songListProvider = StreamProvider.autoDispose
    .family<List<SongSummary>, String>(
      (ref, query) =>
          ref.watch(songRepositoryProvider).watchSongs(query: query),
    );

/// Uma música completa.
final songProvider = StreamProvider.autoDispose.family<Song?, String>(
  (ref, id) => ref.watch(songRepositoryProvider).watchSong(id),
);

/// Transposição (em semitons) de cada música aberta nesta sessão.
///
/// Fica só na memória: transpor para ensaiar não muda o tom salvo.
final transpositionProvider =
    NotifierProvider.family<TranspositionController, int, String>(
      TranspositionController.new,
    );

class TranspositionController extends Notifier<int> {
  TranspositionController(this.songId);

  final String songId;

  @override
  int build() => 0;

  /// Sobe (+1) ou desce (-1) meio tom. Fica entre -11 e +11.
  void step(int semitones) {
    final next = state + semitones;
    state = next.abs() >= 12 ? 0 : next;
  }

  /// Vai direto para um tom, pelo caminho mais curto a partir do original.
  void toKey(MusicalKey original, MusicalKey target) =>
      state = target.semitonesFrom(original);

  void reset() => state = 0;
}

/// Mostrar a cifra (acordes) ou só a letra.
final showChordsProvider = NotifierProvider<ShowChordsController, bool>(
  ShowChordsController.new,
);

class ShowChordsController extends Notifier<bool> {
  @override
  bool build() => true;

  void toggle() => state = !state;
}
