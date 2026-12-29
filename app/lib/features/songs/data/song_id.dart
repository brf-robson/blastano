import 'package:uuid/data.dart';
import 'package:uuid/rng.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid(goptions: GlobalOptions(CryptoRNG()));

/// Id de uma música nova: UUID v4, sorteado pelo gerador seguro do sistema.
///
/// Serve só para identificar. Não é segredo nem autoriza acesso.
String newSongId() => _uuid.v4();
