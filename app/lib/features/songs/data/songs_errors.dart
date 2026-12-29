import 'dart:io';

import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter/foundation.dart';

import '../domain/songs_database_exception.dart';

/// Conferência que falhou durante a cópia ou a migração.
///
/// [message] vai para o registro de diagnóstico: escreva só texto fixo, sem
/// dados das músicas nem caminhos.
class SongsCheckException implements Exception {
  const SongsCheckException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// O erro original, sem o embrulho que o Drift põe no que vem do isolate.
Object originalError(Object error) {
  var original = error;
  while (original is DriftRemoteException) {
    original = original.remoteCause;
  }
  return original;
}

/// O erro foi falta de espaço no aparelho?
bool isOutOfSpace(Object error) => switch (originalError(error)) {
  // SQLITE_FULL.
  SqliteException(:final resultCode) => resultCode == 13,
  FileSystemException(:final osError?) =>
    Platform.isWindows
        // ERROR_HANDLE_DISK_FULL e ERROR_DISK_FULL.
        ? const {39, 112}.contains(osError.errorCode)
        // ENOSPC.
        : osError.errorCode == 28,
  _ => false,
};

/// Registra a causa de uma falha no console, só em modo de depuração.
void logSongsFailure(String step, Object error) {
  if (kDebugMode) debugPrint('Repertório: $step: ${describeForLog(error)}');
}

/// Descrição de [error] sem letra de música nem caminho de arquivo.
///
/// O texto de um erro do SQLite ou do sistema pode trazer o comando, os
/// parâmetros (a letra) e o caminho (com o nome do usuário). Por isso, daqui
/// só saem o tipo, os códigos e as mensagens fixas de [SongsCheckException].
@visibleForTesting
String describeForLog(Object error) => switch (originalError(error)) {
  SongsDatabaseException(:final cause?) => describeForLog(cause),
  SongsCheckException(:final message) => message,
  SqliteException(:final extendedResultCode) =>
    'erro do SQLite, código $extendedResultCode',
  FileSystemException(:final osError) =>
    'erro de arquivo, código do sistema ${osError?.errorCode}',
  final other => 'erro do tipo ${other.runtimeType}',
};
