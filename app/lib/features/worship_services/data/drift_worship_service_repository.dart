import 'package:drift/drift.dart';
import 'package:uuid/data.dart';
import 'package:uuid/rng.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/music/song_usage_count.dart';
import '../domain/calendar_date.dart';
import '../domain/service_exceptions.dart';
import '../domain/service_item.dart';
import '../domain/service_limits.dart';
import '../domain/worship_service.dart';
import '../domain/worship_service_repository.dart';
import 'service_item_codec.dart';
import 'services_database.dart';

const _uuid = Uuid(goptions: GlobalOptions(CryptoRNG()));

/// [WorshipServiceRepository] sobre o banco SQLite local.
class DriftWorshipServiceRepository implements WorshipServiceRepository {
  DriftWorshipServiceRepository(this._db);

  final ServicesDatabase _db;

  $WorshipServicesTable get _services => _db.worshipServices;
  $ServiceItemsTable get _items => _db.serviceItems;

  @override
  Stream<List<WorshipServiceSummary>> watchServices() {
    final itemCount = _items.id.count();
    final query =
        _db.select(_services).join([
            leftOuterJoin(
              _items,
              _items.serviceId.equalsExp(_services.id),
              useColumns: false,
            ),
          ])
          ..addColumns([itemCount])
          ..groupBy([_services.id])
          ..orderBy([
            OrderingTerm.asc(_services.serviceDate),
            OrderingTerm.asc(_services.startMinutes),
            OrderingTerm.asc(_services.createdAt),
            OrderingTerm.asc(_services.id),
          ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          WorshipServiceSummary(
            id: row.readTable(_services).id,
            details: _details(row.readTable(_services)),
            itemCount: row.read(itemCount)!,
          ),
      ],
    );
  }

  @override
  Stream<WorshipService?> watchService(String id) {
    // Uma consulta só para as duas tabelas: mudar qualquer uma atualiza a
    // tela, e culto e itens são sempre do mesmo momento.
    final query =
        _db.select(_services).join([
            leftOuterJoin(_items, _items.serviceId.equalsExp(_services.id)),
          ])
          ..where(_services.id.equals(id))
          ..orderBy([
            OrderingTerm.asc(_items.position),
            OrderingTerm.asc(_items.id),
          ]);
    return query.watch().map((rows) {
      if (rows.isEmpty) return null;
      return WorshipService(
        id: id,
        details: _details(rows.first.readTable(_services)),
        items: [
          for (final row in rows)
            if (row.readTableOrNull(_items) case final item?)
              ServiceItem(id: item.id, content: decodeContent(item)),
        ],
      );
    });
  }

  @override
  Future<String> createService(ServiceDetails details) async {
    final valid = validateDetails(details);
    final id = _uuid.v4();
    final now = DateTime.now();
    await _db
        .into(_services)
        .insert(
          WorshipServicesCompanion.insert(
            id: id,
            title: valid.title,
            serviceDate: valid.date.iso,
            startMinutes: valid.startMinutes,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  @override
  Future<void> updateService(String id, ServiceDetails details) async {
    final valid = validateDetails(details);
    await _writeService(
      id,
      WorshipServicesCompanion(
        title: Value(valid.title),
        serviceDate: Value(valid.date.iso),
        startMinutes: Value(valid.startMinutes),
      ),
    );
  }

  @override
  Future<void> deleteService(String id) async {
    final deleted = await (_db.delete(
      _services,
    )..where((s) => s.id.equals(id))).go();
    if (deleted == 0) throw const ServiceNotFoundException();
  }

  @override
  Future<String> addItem(String serviceId, ServiceItemContent content) async {
    final valid = validateContent(content);
    return _db.transaction(() async {
      await _touch(serviceId);

      final count = _items.id.count();
      final last = _items.position.max();
      final row =
          await (_db.selectOnly(_items)
                ..addColumns([count, last])
                ..where(_items.serviceId.equals(serviceId)))
              .getSingle();
      if (row.read(count)! >= ServiceLimits.items) {
        throw const ServiceItemLimitException(ServiceLimits.items);
      }

      final id = _uuid.v4();
      await _db
          .into(_items)
          .insert(
            encodeContent(valid).copyWith(
              id: Value(id),
              serviceId: Value(serviceId),
              position: Value((row.read(last) ?? -1) + 1),
            ),
          );
      return id;
    });
  }

  @override
  Future<void> updateItem(String itemId, ServiceItemContent content) async {
    final valid = validateContent(content);
    await _db.transaction(() async {
      final item = await _item(itemId);
      if (decodeContent(item) is InvalidContent) {
        throw const InvalidServiceFieldException(ServiceField.itemType);
      }
      await _writeItem(itemId, encodeContent(valid));
      await _touch(item.serviceId);
    });
  }

  @override
  Future<void> moveItem(String itemId, MoveDirection direction) =>
      _db.transaction(() async {
        final item = await _item(itemId);
        // A ordem é lida aqui dentro: num toque seguido do outro, o segundo
        // parte do resultado do primeiro.
        final order =
            await (_db.select(_items)
                  ..where((i) => i.serviceId.equals(item.serviceId))
                  ..orderBy([
                    (i) => OrderingTerm.asc(i.position),
                    (i) => OrderingTerm.asc(i.id),
                  ]))
                .get();
        final from = order.indexWhere((i) => i.id == itemId);
        final to = direction == MoveDirection.up ? from - 1 : from + 1;
        if (to < 0 || to >= order.length) return;

        final neighbor = order[to];
        if (neighbor.position != item.position) {
          await _setPosition(itemId, neighbor.position);
          await _setPosition(neighbor.id, item.position);
        } else {
          // O banco aceita posições repetidas, e trocá-las não mudaria nada.
          order[to] = item;
          order[from] = neighbor;
          for (final (position, row) in order.indexed) {
            await _setPosition(row.id, position);
          }
        }
        await _touch(item.serviceId);
      });

  @override
  Future<void> removeItem(String itemId) => _db.transaction(() async {
    final item = await _item(itemId);
    await (_db.delete(_items)..where((i) => i.id.equals(itemId))).go();
    await _touch(item.serviceId);
  });

  @override
  Future<SongUsageCount> countServicesUsing(
    String songId,
    CalendarDate today,
  ) async {
    final upcoming = _services.id.count(
      distinct: true,
      filter: _services.serviceDate.isBiggerOrEqualValue(today.iso),
    );
    final past = _services.id.count(
      distinct: true,
      filter: _services.serviceDate.isSmallerThanValue(today.iso),
    );
    final row =
        await (_db.selectOnly(_items).join([
                innerJoin(
                  _services,
                  _services.id.equalsExp(_items.serviceId),
                  useColumns: false,
                ),
              ])
              ..addColumns([upcoming, past])
              ..where(_usesSong(_items, songId)))
            .getSingle();
    return SongUsageCount(upcoming: row.read(upcoming)!, past: row.read(past)!);
  }

  @override
  Future<void> updateSongTitle(String songId, String title) async {
    validateSongId(songId);
    final newTitle = cutSongTitle(title);
    await _db.transaction(() async {
      final changed =
          await (_db.update(_items)..where(
                (i) => _usesSong(i, songId) & i.title.equals(newTitle).not(),
              ))
              .writeReturning(ServiceItemsCompanion(title: Value(newTitle)));
      for (final serviceId in {for (final item in changed) item.serviceId}) {
        await _touch(serviceId);
      }
    });
  }

  Expression<bool> _usesSong($ServiceItemsTable items, String songId) =>
      items.songId.equals(songId) & items.type.equals(ServiceItemTypes.song);

  Future<ServiceItemRow> _item(String id) async {
    final item = await (_db.select(
      _items,
    )..where((i) => i.id.equals(id))).getSingleOrNull();
    if (item == null) throw const ServiceItemNotFoundException();
    return item;
  }

  Future<void> _writeItem(String id, ServiceItemsCompanion values) =>
      (_db.update(_items)..where((i) => i.id.equals(id))).write(values);

  Future<void> _setPosition(String id, int position) =>
      _writeItem(id, ServiceItemsCompanion(position: Value(position)));

  /// Marca o culto como alterado agora.
  Future<void> _touch(String id) =>
      _writeService(id, const WorshipServicesCompanion());

  Future<void> _writeService(String id, WorshipServicesCompanion values) async {
    final updated = await (_db.update(_services)..where((s) => s.id.equals(id)))
        .write(values.copyWith(updatedAt: Value(DateTime.now())));
    if (updated == 0) throw const ServiceNotFoundException();
  }
}

ServiceDetails _details(WorshipServiceRow row) => ServiceDetails(
  title: row.title,
  date:
      CalendarDate.tryParse(row.serviceDate) ??
      (throw FormatException('Data de culto inválida', row.serviceDate)),
  startMinutes: row.startMinutes,
);
