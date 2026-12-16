import 'package:material_ui/material_ui.dart';

/// Tema base do Blastáno.
///
/// Ponto de partida mínimo: a Etapa 1.2 (design system inclusivo) traz
/// tipografia escalável (A+/A-), alto contraste e o tema da cabine técnica.
abstract final class AppTheme {
  /// Verde "broto": remete a germinar, o significado de Blastáno.
  static const seed = Color(0xFF2E7D32);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      visualDensity: VisualDensity.standard,
    );
  }
}
