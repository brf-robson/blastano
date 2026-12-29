import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/brand/brand.dart';
import '../core/design_system/app_theme.dart';
import '../features/appearance/domain/appearance_settings.dart';
import '../features/appearance/presentation/appearance_controller.dart';
import 'router/app_router.dart';

/// Widget raiz do Blastáno.
class BlastanoApp extends ConsumerWidget {
  const BlastanoApp({super.key});

  /// Teto do tamanho final do texto (aparelho × A+/A-), para a interface
  /// continuar utilizável mesmo com tudo no máximo.
  static const maxTextScale = 3.0;

  /// O app existe só em português do Brasil, seja qual for o idioma do
  /// aparelho: datas, seletores e rótulos automáticos (como "Voltar") seguem
  /// este idioma.
  static const locale = Locale('pt', 'BR');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final appearance = ref.watch(appearanceControllerProvider);

    final highContrast = AppTheme.highContrast();
    final (light, dark, mode) = switch (appearance.theme) {
      ThemeChoice.system => (
        AppTheme.light(),
        AppTheme.dark(),
        ThemeMode.system,
      ),
      ThemeChoice.light => (AppTheme.light(), AppTheme.dark(), ThemeMode.light),
      ThemeChoice.dark => (AppTheme.light(), AppTheme.dark(), ThemeMode.dark),
      ThemeChoice.highContrast => (highContrast, highContrast, ThemeMode.dark),
    };

    return MaterialApp.router(
      title: Brand.appName,
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: light,
      darkTheme: dark,
      // Usados quando o próprio aparelho pede alto contraste.
      highContrastTheme: highContrast,
      highContrastDarkTheme: highContrast,
      themeMode: mode,
      routerConfig: router,
      builder: (context, child) {
        // O A+/A- multiplica o tamanho de texto já escolhido no aparelho.
        final device = MediaQuery.textScalerOf(context).scale(1);
        final scale = (device * appearance.textScale).clamp(0.5, maxTextScale);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            // Relógio de 24 h mesmo que o aparelho use AM/PM.
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );
  }
}
