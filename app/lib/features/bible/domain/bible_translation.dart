/// Uma tradução da Bíblia instalada no dispositivo.
///
/// Cada tradução traz a licença e o texto de atribuição que precisam
/// aparecer no app. Traduções livres vêm no próprio app; versões
/// licenciadas (ARC, NVI...) poderão ser instaladas depois, com a mesma
/// estrutura, quando houver contrato com a editora.
class BibleTranslation {
  const BibleTranslation({
    required this.id,
    required this.abbreviation,
    required this.name,
    required this.license,
    required this.attribution,
    required this.sourceUrl,
    required this.contentVersion,
    this.bundled = true,
  });

  /// Identificador estável (`blivre`, `jfaal`...).
  final String id;

  /// Sigla curta mostrada nos botões (BLIVRE, JFAAL...).
  final String abbreviation;
  final String name;

  /// Nome da licença (ex.: "CC BY 3.0 Brasil" ou "Licenciada").
  final String license;

  /// Texto de crédito exigido pela licença.
  final String attribution;
  final String sourceUrl;

  /// Versão do pacote de texto; mudar o número faz o app reimportar.
  final int contentVersion;

  /// Vem dentro do app (licença livre). Falso para versões licenciadas,
  /// que serão instaladas à parte.
  final bool bundled;

  @override
  bool operator ==(Object other) =>
      other is BibleTranslation &&
      other.id == id &&
      other.contentVersion == contentVersion;

  @override
  int get hashCode => Object.hash(id, contentVersion);
}
