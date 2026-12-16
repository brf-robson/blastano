/// Medidas do design system Blastáno.
///
/// Use estes valores em vez de números soltos, para manter a interface
/// coerente e fácil de ajustar.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class AppSizes {
  /// Alvo de toque mínimo do app. Maior que os 48 px do Material, pensando
  /// em pessoas idosas e em toques rápidos na cabine.
  static const minTouchTarget = 56.0;

  /// Altura da barra de abas grande do Perfil Membro.
  static const largeNavigationBarHeight = 88.0;

  /// Ícones da barra de abas grande.
  static const largeNavigationIcon = 32.0;

  /// Largura máxima de conteúdo de leitura (linhas longas cansam).
  static const readableWidth = 640.0;

  /// Espessura das bordas no tema de alto contraste.
  static const highContrastBorder = 2.0;
}
