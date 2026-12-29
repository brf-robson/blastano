import 'package:material_ui/material_ui.dart';

import '../../core/design_system/tokens.dart';

/// Mensagem no centro da tela, no lugar do conteúdo: carregando, vazio ou
/// erro.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.text,
    this.action,
    this.busy = false,
  });

  final String text;

  /// O que a pessoa pode fazer, como um botão "Tentar de novo".
  final Widget? action;

  /// Mostra o indicador de progresso acima do texto.
  final bool busy;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) ...[
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.md),
            action!,
          ],
        ],
      ),
    ),
  );
}
