import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'app_icons.dart';

/// Temas do Blastáno: Claro, Escuro (cabine técnica) e Alto Contraste.
///
/// Todos partem da mesma base ([_build]) para que componentes, tamanhos e
/// tipografia sejam iguais; muda só a paleta.
abstract final class AppTheme {
  /// Verde "broto": remete a germinar, o significado de Blastáno.
  static const seed = Color(0xFF2E7D32);

  /// Amarelo do alto contraste (sobre preto, contraste acima de 15:1).
  static const highContrastAccent = Color(0xFFFFD600);

  static ThemeData light() => _build(
    ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light),
  );

  /// Escuro com pouco brilho, para a cabine de projeção no escuro.
  static ThemeData dark() => _build(
    ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF0F1310),
    ),
  );

  /// Preto, branco e amarelo, com bordas visíveis em tudo que é clicável.
  static ThemeData highContrast() => _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: highContrastAccent,
      onPrimary: Colors.black,
      primaryContainer: highContrastAccent,
      onPrimaryContainer: Colors.black,
      secondary: Colors.white,
      onSecondary: Colors.black,
      secondaryContainer: Color(0xFF333333),
      onSecondaryContainer: Colors.white,
      tertiary: Color(0xFF80D8FF),
      onTertiary: Colors.black,
      error: Color(0xFFFF8A80),
      onError: Colors.black,
      surface: Colors.black,
      onSurface: Colors.white,
      onSurfaceVariant: Colors.white,
      surfaceContainerLowest: Colors.black,
      surfaceContainerLow: Colors.black,
      surfaceContainer: Colors.black,
      surfaceContainerHigh: Color(0xFF1A1A1A),
      surfaceContainerHighest: Color(0xFF1A1A1A),
      outline: Colors.white,
      outlineVariant: Colors.white,
      inverseSurface: Colors.white,
      onInverseSurface: Colors.black,
      inversePrimary: Colors.black,
    ),
    highContrast: true,
  );

  static ThemeData _build(ColorScheme scheme, {bool highContrast = false}) {
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = _textTheme(base.textTheme);

    final border = highContrast
        ? BorderSide(color: scheme.outline, width: AppSizes.highContrastBorder)
        : BorderSide.none;
    const minButton = Size(AppSizes.minTouchTarget, AppSizes.minTouchTarget);
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    );

    return base.copyWith(
      textTheme: text,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      scaffoldBackgroundColor: scheme.surface,
      // Peso dos ícones (Material Symbols); mais grosso no alto contraste.
      iconTheme: base.iconTheme.copyWith(
        weight: highContrast ? AppIcons.highContrastWeight : AppIcons.weight,
        grade: highContrast ? AppIcons.highContrastGrade : 0,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
        shape: highContrast ? Border(bottom: border) : null,
      ),
      cardTheme: CardThemeData(
        elevation: highContrast ? 0 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: border,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: minButton,
          padding: buttonPadding,
          textStyle: text.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: minButton,
          padding: buttonPadding,
          textStyle: text.titleMedium,
          side: highContrast ? border : null,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: minButton,
          textStyle: text.titleMedium,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: minButton),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: AppSpacing.md,
        titleTextStyle: text.titleMedium?.copyWith(color: scheme.onSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(
          text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        indicatorColor: highContrast ? scheme.primary : null,
        iconTheme: highContrast
            ? WidgetStateProperty.resolveWith(
                (states) => IconThemeData(
                  color: states.contains(WidgetState.selected)
                      ? scheme.onPrimary
                      : scheme.onSurface,
                  weight: AppIcons.highContrastWeight,
                  grade: AppIcons.highContrastGrade,
                ),
              )
            : null,
      ),
      navigationRailTheme: NavigationRailThemeData(
        labelType: NavigationRailLabelType.all,
        indicatorColor: highContrast ? scheme.primary : null,
        selectedIconTheme: highContrast
            ? IconThemeData(
                color: scheme.onPrimary,
                weight: AppIcons.highContrastWeight,
                grade: AppIcons.highContrastGrade,
              )
            : null,
      ),
      // Mês e setas do calendário: a cor padrão do Material (onSurface a 60%)
      // fica abaixo do contraste mínimo.
      datePickerTheme: DatePickerThemeData(
        subHeaderForegroundColor: scheme.onSurfaceVariant,
      ),
      dividerTheme: DividerThemeData(
        color: highContrast ? scheme.outline : null,
        thickness: highContrast ? AppSizes.highContrastBorder : null,
      ),
    );
  }

  /// Tipografia um pouco maior que o padrão Material: o corpo de texto
  /// parte de 18 px (em vez de 16), pensando em leitura à distância e em
  /// pessoas idosas. O controle A+/A- multiplica esses tamanhos.
  static TextTheme _textTheme(TextTheme base) => base.copyWith(
    bodyLarge: base.bodyLarge?.copyWith(fontSize: 18, height: 1.5),
    bodyMedium: base.bodyMedium?.copyWith(fontSize: 16, height: 1.5),
    bodySmall: base.bodySmall?.copyWith(fontSize: 14),
    labelLarge: base.labelLarge?.copyWith(fontSize: 16),
    labelMedium: base.labelMedium?.copyWith(fontSize: 14),
    titleMedium: base.titleMedium?.copyWith(fontSize: 18),
    titleLarge: base.titleLarge?.copyWith(fontSize: 22),
  );
}
