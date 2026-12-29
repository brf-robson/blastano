// dart format width=80
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:blastano/features/songs/data/songs_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/songs/song_test_data.dart';
import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = SongsDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test('v1 com dados: tudo continua igual, menos o id', () async {
    // Dados inventados. Os ids têm buracos, como depois de apagar músicas, e
    // os blocos entram fora de ordem.
    const songs = [
      v1.SongsData(
        id: 1,
        title: 'Água Viva',
        artist: 'Coral Exemplo',
        originalKey: 'F#m',
        bpm: 72,
        searchKey: 'agua viva coral exemplo',
        sortKey: 'agua viva',
        createdAt: 1700000000,
        updatedAt: 1700000500,
      ),
      v1.SongsData(
        id: 5,
        title: "Semente d'Alva",
        artist: '',
        searchKey: "semente d'alva",
        sortKey: "semente d'alva",
        createdAt: 1710000000,
        updatedAt: 1710000001,
      ),
      v1.SongsData(
        id: 9,
        title: 'Sem Letra',
        artist: 'Autor Exemplo',
        bpm: 120,
        searchKey: 'sem letra autor exemplo',
        sortKey: 'sem letra',
        createdAt: 1720000000,
        updatedAt: 1720000000,
      ),
    ];
    const sections = [
      v1.SongSectionsData(
        songId: 5,
        position: 1,
        type: 'chorus',
        content: '[C]Brota, [G]brota',
      ),
      v1.SongSectionsData(
        songId: 1,
        position: 2,
        type: 'verse',
        content: '[Em]Chuva no\n[C]campo',
      ),
      v1.SongSectionsData(
        songId: 1,
        position: 0,
        type: 'verse',
        content: '[F#m]Lança a [D/F#]semente',
      ),
      v1.SongSectionsData(songId: 5, position: 0, type: 'intro', content: ''),
      v1.SongSectionsData(
        songId: 1,
        position: 1,
        type: 'bridge',
        content: 'Só a letra',
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: SongsDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.songs, songs);
        batch.insertAll(oldDb.songSections, sections);
      },
      validateItems: (newDb) async {
        final newSongs = await newDb.select(newDb.songs).get();
        final newSections = await newDb.select(newDb.songSections).get();

        final ids = {for (final s in newSongs) s.title: s.id};
        expect(ids.values, everyElement(matches(uuidV4)));
        expect(ids.values.toSet(), hasLength(songs.length));

        expect(
          newSongs,
          unorderedEquals([
            for (final s in songs)
              v2.SongsData(
                id: ids[s.title]!,
                title: s.title,
                artist: s.artist,
                originalKey: s.originalKey,
                bpm: s.bpm,
                searchKey: s.searchKey,
                sortKey: s.sortKey,
                createdAt: s.createdAt,
                updatedAt: s.updatedAt,
              ),
          ]),
        );

        final titles = {for (final s in songs) s.id: s.title};
        expect(
          newSections,
          unorderedEquals([
            for (final s in sections)
              v2.SongSectionsData(
                songId: ids[titles[s.songId]]!,
                position: s.position,
                type: s.type,
                content: s.content,
              ),
          ]),
        );
      },
    );
  });
}
