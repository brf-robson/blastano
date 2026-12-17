import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../appearance_controller.dart';
import '../../../../core/design_system/app_icons.dart';

/// Botões A- e A+ que mudam o tamanho do texto do app inteiro.
///
/// Os próprios botões não crescem com o texto, para não empurrar o resto da
/// barra para fora da tela quando o texto está no máximo.
class TextSizeControls extends ConsumerWidget {
  const TextSizeControls({super.key, this.showValue = false});

  /// Mostra o tamanho atual (ex.: "130%") entre os botões.
  final bool showValue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appearanceControllerProvider);
    final controller = ref.read(appearanceControllerProvider.notifier);

    return MediaQuery.withNoTextScaling(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const ValueKey('text-decrease'),
            tooltip: 'Diminuir texto (A-)',
            icon: const Icon(AppIcons.textSmaller),
            onPressed: settings.canDecreaseText
                ? controller.decreaseText
                : null,
          ),
          if (showValue)
            Semantics(
              label: 'Tamanho do texto: ${settings.textScaleLabel}',
              excludeSemantics: true,
              child: SizedBox(
                width: 64,
                child: Text(
                  settings.textScaleLabel,
                  key: const ValueKey('text-scale-value'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          IconButton(
            key: const ValueKey('text-increase'),
            tooltip: 'Aumentar texto (A+)',
            icon: const Icon(AppIcons.textLarger),
            onPressed: settings.canIncreaseText
                ? controller.increaseText
                : null,
          ),
        ],
      ),
    );
  }
}
