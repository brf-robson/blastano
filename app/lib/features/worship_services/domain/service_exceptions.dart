/// Campos conferidos ao gravar, para a tela indicar onde está o problema.
enum ServiceField {
  title,
  date,
  startTime,
  itemType,
  songId,
  songKey,
  passage,
  noticeTitle,
  noticeText,
  sermonTheme,
  sermonPreacher,
}

/// Uma gravação de roteiro recusada. Nada foi alterado.
sealed class ServiceException implements Exception {
  const ServiceException();
}

/// O culto não existe mais.
class ServiceNotFoundException extends ServiceException {
  const ServiceNotFoundException();

  @override
  String toString() => 'Este culto foi apagado.';
}

/// O item não existe mais: foi removido, ou o culto foi apagado.
class ServiceItemNotFoundException extends ServiceException {
  const ServiceItemNotFoundException();

  @override
  String toString() => 'Este item não está mais no roteiro.';
}

/// O roteiro já tem o máximo de itens.
class ServiceItemLimitException extends ServiceException {
  const ServiceItemLimitException(this.limit);

  final int limit;

  @override
  String toString() => 'Este roteiro chegou ao limite de $limit itens.';
}

/// Um valor fora dos limites de `ServiceLimits`.
class InvalidServiceFieldException extends ServiceException {
  const InvalidServiceFieldException(this.field);

  final ServiceField field;

  @override
  String toString() => 'Valor inválido no roteiro: ${field.name}.';
}
