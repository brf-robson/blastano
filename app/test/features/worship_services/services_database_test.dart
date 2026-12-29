import 'dart:io';

import 'package:blastano/features/worship_services/data/drift_worship_service_repository.dart';
import 'package:blastano/features/worship_services/data/services_database.dart';
import 'package:blastano/features/worship_services/domain/calendar_date.dart';
import 'package:blastano/features/worship_services/domain/service_item.dart';
import 'package:blastano/features/worship_services/domain/worship_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

// Arquivos de verdade, criados numa pasta temporária. Dados inventados.
void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync("blastano João d'Água ");
    file = File('${dir.path}${Platform.pathSeparator}cultos.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<T> withApp<T>(
    Future<T> Function(DriftWorshipServiceRepository repository) action,
  ) async {
    final db = ServicesDatabase(NativeDatabase(file));
    try {
      return await action(DriftWorshipServiceRepository(db));
    } finally {
      await db.close();
    }
  }

  Future<String> create(DriftWorshipServiceRepository repository) =>
      repository.createService(
        const ServiceDetails(
          title: 'Culto de domingo',
          date: CalendarDate(2027, 3, 7),
          startMinutes: 540,
        ),
      );

  test('culto e itens continuam lá depois de fechar e abrir', () async {
    final id = await withApp((repository) async {
      final id = await create(repository);
      await repository.addItem(id, const NoticeContent(title: 'Primeiro'));
      await repository.addItem(id, const NoticeContent(title: 'Segundo'));
      return id;
    });

    final service = await withApp((r) => r.watchService(id).first);
    expect(service!.details.title, 'Culto de domingo');
    expect(service.details.date, const CalendarDate(2027, 3, 7));
    expect(service.details.startMinutes, 540);
    expect(service.items.map((i) => (i.content as NoticeContent).title), [
      'Primeiro',
      'Segundo',
    ]);
  });

  test('recusa um arquivo de versão mais nova sem gravar nada', () async {
    await withApp(create);
    final raw = sqlite3.open(file.path)..execute('PRAGMA user_version = 2');
    raw.close();
    final before = file.readAsBytesSync();

    await expectLater(
      withApp((r) => r.watchServices().first),
      throwsA(
        isA<ServicesDatabaseException>().having(
          (e) => '$e',
          'mensagem',
          contains('versão mais nova'),
        ),
      ),
    );
    expect(file.readAsBytesSync(), before);
  });
}
