import 'package:drift/drift.dart';

import '../../../shared/database/original_error.dart';
import '../domain/chord.dart';
import '../domain/song.dart';
import '../domain/song_repository.dart';
import '../domain/songs_database_exception.dart';
import 'song_id.dart';
import 'songs_database.dart';
import 'songs_errors.dart';

/// [SongRepository] sobre o banco SQLite local.
class DriftSongRepository implements SongRepository {
  DriftSongRepository(this._db);

  final SongsDatabase _db;

  @override
  Stream<List<SongSummary>> watchSongs({String query = ''}) =>
      _watchSongs(query).handleError(_rethrowOriginal);

  @override
  Stream<Song?> watchSong(String id) =>
      _watchSong(id).handleError(_rethrowOriginal);

  @override
  Future<String> save(Song song) => _save(song).onError(_rethrowOriginal);

  @override
  Future<void> delete(String id) => _delete(id).onError(_rethrowOriginal);

  /// Entrega o erro sem o embrulho do Drift, para a tela reconhecer
  /// [SongsDatabaseException]. Os outros erros vão para o registro; os dela
  /// já foram registrados onde aconteceram.
  static Never _rethrowOriginal(Object error, StackTrace stackTrace) {
    final original = originalError(error);
    if (original is! SongsDatabaseException) {
      logSongsFailure('leitura ou gravação', original);
    }
    Error.throwWithStackTrace(original, stackTrace);
  }

  Stream<List<SongSummary>> _watchSongs(String query) {
    final words = foldText(query).split(' ').where((w) => w.isNotEmpty);
    final select = _db.select(_db.songs)
      ..orderBy([(s) => OrderingTerm.asc(s.sortKey)]);
    for (final word in words) {
      select.where(
        (s) => s.searchKey.like('%${_escapeLike(word)}%', escapeChar: r'\'),
      );
    }
    return select.watch().map(
      (rows) => [
        for (final row in rows)
          SongSummary(
            id: row.id,
            title: row.title,
            artist: row.artist,
            originalKey: MusicalKey.tryParse(row.originalKey),
            bpm: row.bpm,
          ),
      ],
    );
  }

  Stream<Song?> _watchSong(String id) {
    final song = (_db.select(
      _db.songs,
    )..where((s) => s.id.equals(id))).watchSingleOrNull();
    // Salvar sempre atualiza `updatedAt` da música, então observar só a
    // linha da música basta para saber quando os blocos mudaram.
    return song.asyncMap((row) async {
      if (row == null) return null;
      final blocks =
          await (_db.select(_db.songSections)
                ..where((s) => s.songId.equals(id))
                ..orderBy([(s) => OrderingTerm.asc(s.position)]))
              .get();
      return Song(
        id: row.id,
        title: row.title,
        artist: row.artist,
        originalKey: MusicalKey.tryParse(row.originalKey),
        bpm: row.bpm,
        updatedAt: row.updatedAt,
        sections: [
          for (final b in blocks)
            SongSection(type: SectionType.fromName(b.type), content: b.content),
        ],
      );
    });
  }

  Future<String> _save(Song song) => _db.transaction(() async {
    final now = DateTime.now();
    final title = song.title.trim();
    final artist = song.artist.trim();
    final values = SongsCompanion(
      title: Value(title),
      artist: Value(artist),
      originalKey: Value(song.originalKey?.name),
      bpm: Value(song.bpm),
      searchKey: Value(foldText('$title $artist')),
      sortKey: Value(foldText(title)),
      updatedAt: Value(now),
    );
    final String id;
    if (song.id == null) {
      id = newSongId();
      await _db
          .into(_db.songs)
          .insert(values.copyWith(id: Value(id), createdAt: Value(now)));
    } else {
      id = song.id!;
      await (_db.update(
        _db.songs,
      )..where((s) => s.id.equals(id))).write(values);
      await (_db.delete(
        _db.songSections,
      )..where((s) => s.songId.equals(id))).go();
    }
    await _db.batch((batch) {
      batch.insertAll(_db.songSections, [
        for (final (i, section) in song.sections.indexed)
          SongSectionsCompanion.insert(
            songId: id,
            position: i,
            type: section.type.name,
            content: section.content,
          ),
      ]);
    });
    return id;
  });

  Future<void> _delete(String id) =>
      (_db.delete(_db.songs)..where((s) => s.id.equals(id))).go();

  static String _escapeLike(String text) =>
      text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m.group(0)}');
}

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ç': 'c', 'ñ': 'n', //
};

/// Texto em minúsculas, sem acentos e com espaços simples.
String foldText(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
