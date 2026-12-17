import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design_system/tokens.dart';
import '../domain/appearance_settings.dart';
import 'appearance_controller.dart';
import 'widgets/text_size_controls.dart';
import '../../../core/design_system/app_icons.dart';

/// Botão "Aparência" da barra superior: abre os ajustes de texto e tema.
class AppearanceButton extends StatelessWidget {
  const AppearanceButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const ValueKey('appearance-button'),
      tooltip: 'Aparência: tamanho do texto e tema',
      icon: const Icon(AppIcons.appearance),
      onPressed: () => showAppearanceSheet(context),
    );
  }
}

Future<void> showAppearanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const AppearanceSheet(),
  );
}

/// Ajustes de aparência: tamanho do texto (A+/A-) e tema.
class AppearanceSheet extends ConsumerWidget {
  const AppearanceSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(appearanceControllerProvider);
    final controller = ref.read(appearanceControllerProvider.notifier);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Aparência', style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.lg),
            Text('Tamanho do texto', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            const Center(child: TextSizeControls(showValue: true)),
            Text(
              'Assim fica o texto no app.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (settings.textScale != AppearanceSettings.defaultTextScale)
              Center(
                child: TextButton(
                  onPressed: controller.resetText,
                  child: const Text('Voltar ao tamanho normal'),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Text('Tema', style: theme.textTheme.titleLarge),
            RadioGroup<ThemeChoice>(
              groupValue: settings.theme,
              onChanged: (choice) {
                if (choice != null) controller.setTheme(choice);
              },
              child: Column(
                children: [
                  for (final choice in ThemeChoice.values)
                    RadioListTile<ThemeChoice>(
                      key: ValueKey('theme-${choice.id}'),
                      value: choice,
                      title: Text(choice.label),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
