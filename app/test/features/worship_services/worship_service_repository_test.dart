import 'package:blastano/features/worship_services/data/drift_worship_service_repository.dart';
import 'package:blastano/features/worship_services/data/services_database.dart';
import 'package:blastano/features/worship_services/domain/calendar_date.dart';
import 'package:blastano/features/worship_services/domain/service_exceptions.dart';
import 'package:blastano/features/worship_services/domain/service_item.dart';
import 'package:blastano/features/worship_services/domain/service_key.dart';
import 'package:blastano/features/worship_services/domain/worship_service.dart';
import 'package:blastano/features/worship_services/domain/worship_service_repository.dart';
import 'package:blastano/shared/bible/passage_ref.dart';
import 'package:blastano/shared/music/chord.dart';
import 'package:blastano/shared/music/song_usage_count.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../songs/song_test_data.dart';
import 'service_test_data.dart';

const _today = CalendarDate(2027, 3, 7);
const _unknownId = 'f0000000-0000-4000-8000-00000000000f';

// Cultos, músicas e avisos inventados para os testes.
void main() {
  late ServicesDatabase db;
  late DriftWorshipServiceRepository repository;

  setUp(() {
    db = ServicesDatabase(NativeDatabase.memory());
    repository = DriftWorshipServiceRepository(db);
  });

  tearDown(() => db.close());

  Future<String> createService({
    String title = 'Culto',
    CalendarDate date = _today,
    int startMinutes = 540,
  }) => repository.createService(
    ServiceDetails(title: title, date: date, startMinutes: startMinutes),
  );

  Future<String> addNotice(String serviceId, String title) =>
      repository.addItem(serviceId, NoticeContent(title: title));

  Future<WorshipService> read(String id) async =>
      (await repository.watchService(id).first)!;

  /// Títulos dos avisos, na ordem do roteiro.
  Future<String> order(String id) async => [
    for (final item in (await read(id)).items)
      (item.content as NoticeContent).title,
  ].join();

  Future<List<int>> positions(String id) async {
    final rows =
        await (db.select(db.serviceItems)
              ..where((i) => i.serviceId.equals(id))
              ..orderBy([(i) => OrderingTerm.asc(i.position)]))
            .get();
    return [for (final row in rows) row.position];
  }

  Future<void> insertRaw(
    String serviceId,
    String id,
    int position,
    ServiceItemsCompanion values,
  ) => db
      .into(db.serviceItems)
      .insert(
        values.copyWith(
          id: Value(id),
          serviceId: Value(serviceId),
          position: Value(position),
        ),
      );

  group('culto', () {
    test('cria com UUID, edita e apaga', () async {
      final id = await createService(title: ' Culto de domingo ');
      expect(id, matches(uuidV4));
      expect((await read(id)).details.title, 'Culto de domingo');
      expect((await read(id)).items, isEmpty);

      await repository.updateService(
        id,
        const ServiceDetails(
          title: 'Vigília',
          date: CalendarDate(2027, 3, 12),
          startMinutes: 1380,
        ),
      );
      final service = await read(id);
      expect(service.details.title, 'Vigília');
      expect(service.details.date.iso, '2027-03-12');
      expect(service.details.startMinutes, 1380);

      await repository.deleteService(id);
      expect(await repository.watchService(id).first, isNull);
    });

    test('lista por data e hora, com a quantidade de itens', () async {
      final night = await createService(title: 'Noite', startMinutes: 1140);
      await createService(title: 'Manhã');
      await createService(
        title: 'Anterior',
        date: const CalendarDate(2026, 12, 27),
        startMinutes: 1200,
      );
      await addNotice(night, 'A');
      await addNotice(night, 'B');

      final list = await repository.watchServices().first;
      expect(list.map((s) => (s.details.title, s.itemCount)), [
        ('Anterior', 0),
        ('Manhã', 0),
        ('Noite', 2),
      ]);
    });

    test('valores fora dos limites não são gravados', () async {
      await expectLater(createService(title: ' '), refuses(ServiceField.title));
      expect(await repository.watchServices().first, isEmpty);

      final id = await createService();
      await expectLater(
        repository.updateService(
          id,
          const ServiceDetails(title: 'X', date: _today, startMinutes: 1440),
        ),
        refuses(ServiceField.startTime),
      );
      expect((await read(id)).details.title, 'Culto');
    });
  });

  group('itens', () {
    test('grava e lê os quatro tipos com todos os campos', () async {
      final id = await createService();
      final itemIds = [
        await repository.addItem(
          id,
          const SongContent(
            songId: songA,
            title: 'Semente',
            key: MusicalKey(10),
          ),
        ),
        await repository.addItem(
          id,
          const ReadingContent(PassageRef.verses(43, 3, 16, 18)),
        ),
        await repository.addItem(
          id,
          const NoticeContent(title: 'Mutirão', text: 'Sábado às 8h'),
        ),
        await repository.addItem(
          id,
          const SermonContent(
            theme: 'A boa terra',
            preacher: 'Pessoa Exemplo',
            passage: PassageRef.chapter(40, 13),
          ),
        ),
        await repository.addItem(id, const SermonContent()),
      ];
      expect(itemIds, everyElement(matches(uuidV4)));

      final items = (await read(id)).items;
      expect(items.map((i) => i.id), itemIds);
      final [song, reading, notice, sermon, empty] = [
        for (final item in items) item.content,
      ];
      song as SongContent;
      expect((song.songId, song.title), (songA, 'Semente'));
      expect(song.key, const MusicalKey(10));
      expect(
        (reading as ReadingContent).passage,
        const PassageRef.verses(43, 3, 16, 18),
      );
      notice as NoticeContent;
      expect((notice.title, notice.text), ('Mutirão', 'Sábado às 8h'));
      sermon as SermonContent;
      expect(
        (sermon.theme, sermon.preacher),
        ('A boa terra', 'Pessoa Exemplo'),
      );
      expect(sermon.passage, const PassageRef.chapter(40, 13));
      expect((empty as SermonContent).passage, isNull);

      final keys = await db.select(db.serviceItems).map((r) => r.songKey).get();
      expect(keys.nonNulls, ['Bb']);
    });

    test('editar mantém id e posição e não deixa sobras', () async {
      final id = await createService();
      final itemId = await repository.addItem(
        id,
        const SermonContent(
          theme: 'Tema',
          preacher: 'Pessoa Exemplo',
          passage: PassageRef.verses(43, 3, 16, 18),
        ),
      );
      await addNotice(id, 'B');

      await repository.updateItem(itemId, const SermonContent(theme: 'Novo'));
      final first = (await read(id)).items.first;
      expect(first.id, itemId);
      final sermon = first.content as SermonContent;
      expect(sermon.theme, 'Novo');
      expect(sermon.preacher, isEmpty);
      expect(sermon.passage, isNull);
    });

    test('aceita 100 itens e recusa o seguinte', () async {
      final id = await createService();
      final ids = [for (var i = 0; i < 100; i++) await addNotice(id, '$i')];
      await expectLater(
        addNotice(id, 'a mais'),
        throwsA(
          isA<ServiceItemLimitException>().having(
            (e) => e.limit,
            'limite',
            100,
          ),
        ),
      );
      expect((await read(id)).items, hasLength(100));

      // O limite é por culto e conta os itens, não a última posição.
      await addNotice(await createService(), 'outro culto');
      await repository.removeItem(ids.first);
      await addNotice(id, 'cabe');
      expect((await read(id)).items, hasLength(100));
    });

    test('conteúdo inválido não é gravado', () async {
      final id = await createService();
      final itemId = await addNotice(id, 'A');
      await expectLater(addNotice(id, ''), refuses(ServiceField.noticeTitle));
      await expectLater(
        repository.addItem(id, const InvalidContent('outro')),
        refuses(ServiceField.itemType),
      );
      await expectLater(
        repository.updateItem(
          itemId,
          const ReadingContent(PassageRef.chapter(43, 22)),
        ),
        refuses(ServiceField.passage),
      );
      expect(await order(id), 'A');
    });
  });

  group('ordem', () {
    late String id;
    late String a, b, c, d;

    setUp(() async {
      id = await createService();
      a = await addNotice(id, 'A');
      b = await addNotice(id, 'B');
      c = await addNotice(id, 'C');
      d = await addNotice(id, 'D');
    });

    test('mover troca só com o vizinho e mantém os ids', () async {
      await repository.moveItem(c, MoveDirection.up);
      expect(await order(id), 'ACBD');
      await repository.moveItem(a, MoveDirection.down);
      expect(await order(id), 'CABD');
      expect((await read(id)).items.map((i) => i.id), [c, a, b, d]);
    });

    test('toques seguidos, sem esperar, contam todos', () async {
      await Future.wait([
        repository.moveItem(d, MoveDirection.up),
        repository.moveItem(d, MoveDirection.up),
        repository.moveItem(d, MoveDirection.up),
        repository.moveItem(a, MoveDirection.down),
      ]);
      expect(await order(id), 'DBAC');
    });

    test('nas pontas, não muda nada nem marca o culto', () async {
      final old = DateTime(2020);
      await db
          .update(db.worshipServices)
          .write(WorshipServicesCompanion(updatedAt: Value(old)));
      await repository.moveItem(a, MoveDirection.up);
      await repository.moveItem(d, MoveDirection.down);
      expect(await order(id), 'ABCD');
      final row = await db.select(db.worshipServices).getSingle();
      expect(row.updatedAt, old);
    });

    test('remover deixa buracos, e mover e adicionar seguem certos', () async {
      await repository.removeItem(b);
      await repository.removeItem(c);
      expect(await positions(id), [0, 3]);

      await repository.moveItem(d, MoveDirection.up);
      expect(await order(id), 'DA');
      expect(await positions(id), [0, 3]);

      await addNotice(id, 'E');
      expect(await order(id), 'DAE');
    });

    test('posições repetidas no banco não travam o mover', () async {
      await db
          .update(db.serviceItems)
          .write(const ServiceItemsCompanion(position: Value(0)));
      final before = [for (final i in (await read(id)).items) i.id];
      await repository.moveItem(before[2], MoveDirection.up);
      expect((await read(id)).items.map((i) => i.id), [
        before[0],
        before[2],
        before[1],
        before[3],
      ]);
      expect(await positions(id), [0, 1, 2, 3]);
    });

    test('mover não mexe em outro culto', () async {
      final other = await createService(title: 'Outro');
      final x = await addNotice(other, 'X');
      await addNotice(other, 'Y');
      await repository.moveItem(x, MoveDirection.down);
      expect(await order(other), 'YX');
      expect(await order(id), 'ABCD');
    });
  });

  group('músicas', () {
    Future<String> addSong(
      String serviceId, {
      String songId = songA,
      MusicalKey? key,
    }) => repository.addItem(
      serviceId,
      SongContent(songId: songId, title: 'Semente', key: key),
    );

    test('a mesma música duas vezes mantém um tom em cada item', () async {
      final id = await createService();
      final inG = await addSong(id, key: const MusicalKey(7));
      final inA = await addSong(id, key: const MusicalKey(9));
      final follows = await addSong(id);

      Future<Map<String, MusicalKey?>> keys() async => {
        for (final item in (await read(id)).items)
          item.id: (item.content as SongContent).key,
      };
      expect(await keys(), {
        inG: const MusicalKey(7),
        inA: const MusicalKey(9),
        follows: null,
      });

      await repository.updateItem(
        inG,
        const SongContent(songId: songA, title: 'Semente', key: MusicalKey(0)),
      );
      await repository.moveItem(inA, MoveDirection.up);
      expect(await keys(), {
        inG: const MusicalKey(0),
        inA: const MusicalKey(9),
        follows: null,
      });
    });

    test('R12 a R16 com o tom gravado no item', () async {
      final id = await createService();
      final chosen = await addSong(id, key: const MusicalKey(9));
      await addSong(id);

      Future<List<ServiceKey>> resolve(MusicalKey? original) async => [
        for (final item in (await read(id)).items)
          resolveServiceKey((item.content as SongContent).key, original),
      ];

      // R12: o original passa de G para D.
      for (final original in const [MusicalKey(7), MusicalKey(2)]) {
        final [fixed, follows] = await resolve(original);
        expect(fixed.key, const MusicalKey(9));
        expect(follows.key, original);
      }
      // R16: o original some ou muda de modo.
      for (final original in const [null, MusicalKey(7, minor: true)]) {
        final [toCheck, follows] = await resolve(original);
        expect(toCheck, isA<ServiceKeyToCheck>());
        expect(toCheck.key, original);
        expect(follows, isA<FollowsOriginalKey>());
      }
      // "Remover o tom do culto" volta a acompanhar o original.
      await repository.updateItem(
        chosen,
        const SongContent(songId: songA, title: 'Semente'),
      );
      expect(
        await resolve(const MusicalKey(2)),
        everyElement(isA<FollowsOriginalKey>()),
      );
    });

    test('conta cultos distintos: hoje e futuros, e passados', () async {
      Future<String> on(CalendarDate date, [int startMinutes = 540]) =>
          createService(date: date, startMinutes: startMinutes);

      final past = await on(const CalendarDate(2027, 3, 6));
      final todayEarly = await on(_today, 0);
      final future = await on(const CalendarDate(2028, 1, 1));
      final withoutIt = await on(_today);
      await addSong(past);
      await addSong(past, key: const MusicalKey(9));
      await addSong(todayEarly);
      await addSong(future);
      await addSong(future);
      await addSong(withoutIt, songId: songB);

      final usage = await repository.countServicesUsing(songA, _today);
      expect(usage, const SongUsageCount(upcoming: 2, past: 1));
      expect(usage.total, 3);
      expect(
        await repository.countServicesUsing(_unknownId, _today),
        const SongUsageCount(upcoming: 0, past: 0),
      );
    });

    test('atualiza o título em todos os itens da música, e só neles', () async {
      final first = await createService();
      final second = await createService(startMinutes: 1140);
      await addSong(first, key: const MusicalKey(9));
      await addSong(first, songId: songB);
      await addSong(second);
      await addNotice(second, 'Semente');

      await repository.updateSongTitle(songA, ' ${'N' * 201}');

      final newTitle = 'N' * 200;
      final [renamed, other] = [
        for (final i in (await read(first)).items) i.content as SongContent,
      ];
      expect((renamed.title, renamed.key), (newTitle, const MusicalKey(9)));
      expect(other.title, 'Semente');
      final items = (await read(second)).items;
      expect((items[0].content as SongContent).title, newTitle);
      expect((items[1].content as NoticeContent).title, 'Semente');
    });
  });

  group('linhas que esta versão não entende', () {
    test(
      'não derrubam o roteiro; dá para mover e remover, não editar',
      () async {
        final id = await createService();
        await addNotice(id, 'A');
        final strange = <String, ServiceItemsCompanion>{
          'tipo': const ServiceItemsCompanion(type: Value('momento')),
          'sem-musica': const ServiceItemsCompanion(type: Value('song')),
          'tom': const ServiceItemsCompanion(
            type: Value('song'),
            songId: Value(songA),
            songKey: Value('H'),
          ),
          'leitura': const ServiceItemsCompanion(
            type: Value('reading'),
            book: Value(67),
            chapter: Value(1),
          ),
          'pregacao': const ServiceItemsCompanion(
            type: Value('sermon'),
            book: Value(43),
          ),
        };
        for (final (i, MapEntry(:key, :value)) in strange.entries.indexed) {
          await insertRaw(id, key, 10 + i, value);
        }
        await addNotice(id, 'Z');

        final items = (await read(id)).items;
        expect(items, hasLength(strange.length + 2));
        expect(items.first.content, isA<NoticeContent>());
        expect(items.last.content, isA<NoticeContent>());
        expect(
          {
            for (final item in items)
              if (item.content case InvalidContent(:final type)) item.id: type,
          },
          {for (final e in strange.entries) e.key: e.value.type.value},
        );

        for (final itemId in strange.keys) {
          await expectLater(
            repository.updateItem(itemId, const NoticeContent(title: 'Novo')),
            refuses(ServiceField.itemType),
          );
        }
        await repository.moveItem('tipo', MoveDirection.up);
        expect((await read(id)).items.first.id, 'tipo');
        for (final itemId in strange.keys) {
          await repository.removeItem(itemId);
        }
        expect(await order(id), 'AZ');
      },
    );
  });

  test('apagar o culto apaga os itens dele, e só os dele', () async {
    final id = await createService();
    final other = await createService(title: 'Outro');
    await addNotice(id, 'A');
    await addNotice(id, 'B');
    await addNotice(other, 'C');
    await repository.deleteService(id);
    final rows = await db.select(db.serviceItems).get();
    expect(rows.map((r) => r.serviceId), [other]);
  });

  test('culto ou item que não existe gera erro próprio', () async {
    const notice = NoticeContent(title: 'A');
    const details = ServiceDetails(title: 'X', date: _today, startMinutes: 0);
    for (final action in [
      () => repository.updateService(_unknownId, details),
      () => repository.deleteService(_unknownId),
      () => repository.addItem(_unknownId, notice),
    ]) {
      await expectLater(action(), throwsA(isA<ServiceNotFoundException>()));
    }
    for (final action in [
      () => repository.updateItem(_unknownId, notice),
      () => repository.moveItem(_unknownId, MoveDirection.up),
      () => repository.removeItem(_unknownId),
    ]) {
      await expectLater(action(), throwsA(isA<ServiceItemNotFoundException>()));
    }
    expect(await db.select(db.serviceItems).get(), isEmpty);
  });

  test('toda escrita marca o culto como alterado', () async {
    final id = await createService();
    final first = await repository.addItem(
      id,
      const SongContent(songId: songA, title: 'Semente'),
    );
    await addNotice(id, 'B');

    final old = DateTime(2020);
    for (final (name, action) in <(String, Future<Object?> Function())>[
      ('adicionar', () => addNotice(id, 'C')),
      ('título', () => repository.updateSongTitle(songA, 'Outro título')),
      ('mover', () => repository.moveItem(first, MoveDirection.down)),
      (
        'editar',
        () => repository.updateItem(first, const NoticeContent(title: 'A')),
      ),
      ('remover', () => repository.removeItem(first)),
      (
        'dados do culto',
        () => repository.updateService(
          id,
          const ServiceDetails(title: 'X', date: _today, startMinutes: 0),
        ),
      ),
    ]) {
      await db
          .update(db.worshipServices)
          .write(WorshipServicesCompanion(updatedAt: Value(old)));
      await action();
      final row = await db.select(db.worshipServices).getSingle();
      expect(row.updatedAt.isAfter(old), isTrue, reason: name);
    }
  });

  group('streams', () {
    test('o roteiro aberto atualiza quando muda só um item', () async {
      final id = await createService();
      final itemId = await addNotice(id, 'A');
      final titles = repository
          .watchService(id)
          .map((s) => (s!.items.single.content as NoticeContent).title);
      final done = expectLater(titles, emitsInOrder(['A', 'B', 'C']));
      await pumpEventQueue();

      await repository.updateItem(itemId, const NoticeContent(title: 'B'));
      await pumpEventQueue();
      // Direto na tabela de itens, sem tocar na linha do culto.
      await (db.update(db.serviceItems)..where((i) => i.id.equals(itemId)))
          .write(const ServiceItemsCompanion(title: Value('C')));
      await done;
    });

    test('a contagem da lista acompanha os itens', () async {
      final id = await createService();
      final counts = repository.watchServices().map((s) => s.single.itemCount);
      final done = expectLater(counts, emitsInOrder([0, 1, 0]));
      await pumpEventQueue();
      final itemId = await addNotice(id, 'A');
      await pumpEventQueue();
      await repository.removeItem(itemId);
      await done;
    });

    test('apagar o culto avisa quem está com ele aberto', () async {
      final id = await createService();
      final open = repository.watchService(id).map((s) => s == null);
      final done = expectLater(open, emitsInOrder([false, true]));
      await pumpEventQueue();
      await repository.deleteService(id);
      await done;
    });
  });
}
