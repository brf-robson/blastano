/// Falha ao abrir ou atualizar o banco do repertório, com texto para a tela.
class SongsDatabaseException implements Exception {
  const SongsDatabaseException(this.message, [this.cause]);

  /// Texto simples, em português, que pode aparecer na tela.
  final String message;

  /// Erro original, para diagnóstico. Não aparece em [toString].
  final Object? cause;

  @override
  String toString() => message;
}
