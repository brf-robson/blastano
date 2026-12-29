import 'dart:io';

import 'package:drift/drift.dart';

import '../domain/songs_database_exception.dart';
import 'songs_errors.dart';

/// Cópia do arquivo do banco, feita antes de uma migração.
///
/// Fica ao lado do banco e só é apagada depois que ele abre na versão nova.
/// Se a migração falhar, a cópia continua lá.
class MigrationBackup {
  MigrationBackup._(this._db, String databasePath)
    : file = File('$databasePath.copia-migracao');

  final GeneratedDatabase _db;

  /// A cópia pronta e conferida.
  final File file;

  /// A cópia em andamento: só vira [file] depois de conferida.
  File get _partial => File('${file.path}.tmp');

  /// `null` quando o banco está só na memória e não há arquivo a proteger.
  static Future<MigrationBackup?> of(GeneratedDatabase db) async {
    final databases = await db.customSelect('PRAGMA database_list').get();
    final path = databases
        .firstWhere((row) => row.read<String>('name') == 'main')
        .readNullable<String>('file');
    return path == null || path.isEmpty ? null : MigrationBackup._(db, path);
  }

  /// Copia o banco, que está na versão [version]. Chame fora de transação.
  ///
  /// Uma cópia de uma tentativa anterior só é trocada depois que a nova está
  /// completa e conferida. Se algo falhar, lança [SongsDatabaseException]:
  /// o banco e a cópia anterior ficam como estavam.
  Future<void> create(int version) async {
    try {
      // Resto de uma cópia interrompida: o VACUUM INTO não grava por cima.
      if (_partial.existsSync()) _partial.deleteSync();
      await _db.customStatement('VACUUM INTO ?', [_partial.path]);
      await _verify(version);
      _flush();
      _partial.renameSync(file.path);
    } on Object catch (error) {
      _tryDelete(_partial);
      logSongsFailure('cópia antes da migração', error);
      throw SongsDatabaseException(
        'Não foi possível fazer a cópia de segurança do repertório, então ele '
        'não foi atualizado. As músicas continuam guardadas. '
        '${isOutOfSpace(error) ? 'Falta espaço livre no aparelho: libere '
                  'espaço e tente de novo.' : 'Tente de novo.'}',
        error,
      );
    }
  }

  /// Apaga a cópia. Chame só com o banco já aberto na versão nova.
  ///
  /// Se o arquivo estiver preso (antivírus, por exemplo), a próxima abertura
  /// tenta de novo.
  void discard() {
    _tryDelete(_partial);
    _tryDelete(file);
  }

  /// Guarda as cópias com outro nome quando o banco está sem músicas.
  ///
  /// Nesse caso o banco original sumiu e a cópia, mesmo a parcial, pode ser o
  /// único registro das músicas: [create] e [discard] não podem apagá-la.
  void keepAsOrphan() {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    if (file.existsSync()) file.renameSync('${file.path}-$stamp');
    if (_partial.existsSync()) {
      _partial.renameSync('${file.path}-parcial-$stamp');
    }
  }

  Future<void> _verify(int version) async {
    await _db.customStatement('ATTACH DATABASE ? AS copia', [_partial.path]);
    try {
      Future<Object?> value(String sql) async =>
          (await _db.customSelect(sql).getSingle()).data.values.single;

      if (await value('PRAGMA copia.user_version') != version ||
          await value('PRAGMA copia.quick_check(1)') != 'ok') {
        throw const SongsCheckException('A cópia do banco está incompleta.');
      }
      for (final table in ['songs', 'song_sections']) {
        if (await value('SELECT COUNT(*) FROM copia.$table') !=
            await value('SELECT COUNT(*) FROM main.$table')) {
          throw SongsCheckException(
            'A cópia não tem todas as linhas de $table.',
          );
        }
      }
    } finally {
      await _db.customStatement('DETACH DATABASE copia');
    }
  }

  /// O VACUUM INTO não garante que os dados já saíram da memória do sistema.
  void _flush() {
    final handle = _partial.openSync(mode: FileMode.append);
    try {
      handle.flushSync();
    } finally {
      handle.closeSync();
    }
  }

  static void _tryDelete(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException {
      // Sobrar um arquivo não impede o uso do repertório.
    }
  }
}
