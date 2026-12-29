import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'services_database.g.dart';

/// Cultos.
@DataClassName('WorshipServiceRow')
class WorshipServices extends Table {
  /// UUID v4 em texto.
  TextColumn get id => text()();
  TextColumn get title => text()();

  /// `AAAA-MM-DD`, no local do culto: não muda com o fuso do aparelho.
  TextColumn get serviceDate => text()();

  /// Minutos desde a meia-noite, de 0 a 1439.
  IntColumn get startMinutes => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Itens dos roteiros, na ordem de [position].
@DataClassName('ServiceItemRow')
@TableIndex(name: 'service_items_order', columns: {#serviceId, #position})
@TableIndex(name: 'service_items_song', columns: {#songId})
class ServiceItems extends Table {
  /// UUID v4 em texto. Não muda ao mover nem ao editar.
  TextColumn get id => text()();
  TextColumn get serviceId =>
      text().references(WorshipServices, #id, onDelete: KeyAction.cascade)();

  /// Só a ordem importa: remover itens deixa buracos.
  IntColumn get position => integer()();

  /// `song`, `reading`, `notice` ou `sermon`. Sem CHECK, para um tipo novo
  /// não exigir migração.
  TextColumn get type => text()();

  /// Último título da música, título do aviso ou tema da pregação.
  TextColumn get title => text().withDefault(const Constant(''))();

  /// Texto do aviso ou nome do pregador.
  TextColumn get details => text().withDefault(const Constant(''))();

  /// UUID da música, que fica em outro banco: não há chave estrangeira.
  TextColumn get songId => text().nullable()();

  /// Tom do culto (`G`, `Em`); nulo para acompanhar o original.
  TextColumn get songKey => text().nullable()();

  /// Leitura ou texto-base. Versículos nulos: capítulo inteiro.
  IntColumn get book => integer().nullable()();
  IntColumn get chapter => integer().nullable()();
  IntColumn get verseStart => integer().nullable()();
  IntColumn get verseEnd => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Banco dos roteiros de culto (SQLite, via Drift).
///
/// Fica separado do repertório porque o roteiro sobrevive à música apagada.
@DriftDatabase(tables: [WorshipServices, ServiceItems])
class ServicesDatabase extends _$ServicesDatabase {
  ServicesDatabase(super.executor);

  factory ServicesDatabase.open() => ServicesDatabase(
    driftDatabase(
      name: 'blastano_cultos',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    ),
  );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      // A versão 1 é a primeira: só chega aqui um arquivo mais novo que o
      // app. Sem esta falha, o Drift gravaria a versão menor por cima.
      throw const ServicesDatabaseException(
        'Os roteiros deste aparelho foram gravados por uma versão mais nova '
        'do app. Atualize o app para abri-los. Nada foi alterado.',
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

/// Falha ao abrir o banco dos roteiros, com texto para a tela.
class ServicesDatabaseException implements Exception {
  const ServicesDatabaseException(this.message);

  final String message;

  @override
  String toString() => message;
}
