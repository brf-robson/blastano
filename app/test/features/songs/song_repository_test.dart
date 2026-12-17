import 'package:blastano/features/songs/data/drift_song_repository.dart';
import 'package:blastano/features/songs/data/songs_database.dart';
import 'package:blastano/features/songs/domain/chord.dart';
import 'package:blastano/features/songs/domain/song.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

// Músicas inventadas para os testes.
const _semente = Song(
  title: 'Semente da Palavra',
  artist: 'Ministério Exemplo',
  originalKey: MusicalKey(7),
  bpm: 72,
  sections: [
    SongSection(type: SectionType.verse, content: '[G]Lança a se[D]mente'),
    SongSection(type: SectionType.chorus, content: '[C]Brota, [G]brota'),
    SongSection(type: SectionType.verse, content: '[Em]Chuva no [C]campo'),
  ],
);

void main() {
  late SongsDatabase db;
  late DriftSongRepository repository;

  setUp(() {
    db = SongsDatabase(NativeDatabase.memory());
    repository = DriftSongRepository(db);
  });

  tearDown(() => db.close());

  test('salva e lê a música com os blocos na ordem', () async {
    final id = await repository.save(_semente);
    final song = (await repository.watchSong(id).first)!;
    expect(song.title, 'Semente da Palavra');
    expect(song.originalKey, const MusicalKey(7));
    expect(song.bpm, 72);
    expect(song.sections.map((s) => s.type), [
      SectionType.verse,
      SectionType.chorus,
      SectionType.verse,
    ]);
    expect(song.sectionLabels, ['Verso 1', 'Refrão', 'Verso 2']);
  });

  test('atualiza trocando os blocos', () async {
    final id = await repository.save(_semente);
    await repository.save(
      const Song(
        title: 'Semente',
        sections: [
          SongSection(type: SectionType.bridge, content: '[D]Nova ponte'),
        ],
      ).copyWith(id: id),
    );
    final song = (await repository.watchSong(id).first)!;
    expect(song.title, 'Semente');
    expect(song.originalKey, isNull);
    expect(song.sections.single.type, SectionType.bridge);
  });

  test(
    'busca sem acentos por título ou artista, em ordem alfabética',
    () async {
      await repository.save(_semente);
      await repository.save(const Song(title: 'Água Viva', artist: 'Coral'));
      await repository.save(const Song(title: 'Brisa', artist: 'Água Clara'));

      final all = await repository.watchSongs().first;
      expect(all.map((s) => s.title), [
        'Água Viva',
        'Brisa',
        'Semente da Palavra',
      ]);

      final agua = await repository.watchSongs(query: 'agua').first;
      expect(agua.map((s) => s.title), ['Água Viva', 'Brisa']);

      final two = await repository.watchSongs(query: 'semente exemplo').first;
      expect(two.single.title, 'Semente da Palavra');

      expect(await repository.watchSongs(query: '%').first, isEmpty);
    },
  );

  test('apagar remove a música e os blocos', () async {
    final id = await repository.save(_semente);
    await repository.delete(id);
    expect(await repository.watchSong(id).first, isNull);
    expect(await db.select(db.songSections).get(), isEmpty);
  });
}
