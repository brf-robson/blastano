import 'package:drift/isolate.dart' show DriftRemoteException;

/// O erro como foi lançado, sem o embrulho que o Drift põe no que passa pelo
/// isolate do banco.
///
/// No app o banco roda em segundo plano, e um erro da migração vai e volta
/// entre os isolates: chega dentro de um ou mais [DriftRemoteException]. Use
/// antes de olhar o tipo de um erro do banco. Testes com o banco no mesmo
/// isolate não mostram a diferença: use `createBackgroundConnection`.
Object originalError(Object error) {
  var original = error;
  while (original is DriftRemoteException) {
    original = original.remoteCause;
  }
  return original;
}
