import 'dart:io';

import 'package:blastano/shared/database/original_error.dart';
import 'package:drift/drift.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _Recusa implements Exception {
  const _Recusa(this.message);
  final String message;
}

/// Recusa a abertura, como uma migração que falha.
class _User extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      throw const _Recusa('mensagem para a tela');
}

void main() {
  Future<Object> errorOf(Future<Object?> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      return error;
    }
    fail('Não falhou.');
  }

  test('sem embrulho, devolve o próprio erro', () {
    final error = StateError('x');
    expect(originalError(error), same(error));
  });

  test('erro de abertura em segundo plano volta ao tipo original', () async {
    final dir = Directory.systemTemp.createTempSync('blastano_remoto_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final connection = NativeDatabase.createBackgroundConnection(
      File('${dir.path}/m.sqlite'),
    );
    final error = await errorOf(() => connection.ensureOpen(_User()));
    expect(error, isA<DriftRemoteException>());
    expect(
      originalError(error),
      isA<_Recusa>().having((e) => e.message, 'texto', 'mensagem para a tela'),
    );
    await connection.close();
  });
}
