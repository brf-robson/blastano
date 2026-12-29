import 'package:material_ui/material_ui.dart';

import '../../core/design_system/app_icons.dart';
import '../../core/design_system/tokens.dart';

/// Aviso fixo dentro do conteúdo: ícone, texto e ações opcionais.
///
/// Rola junto com a tela e não tem botão de fechar. Serve para o que a pessoa
/// precisa saber enquanto usa a tela, como "Os roteiros ficam só neste
/// aparelho". Para confirmações que somem sozinhas, use `SnackBar`.
class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.text, this.actions = const []});

  final String text;

  /// Botões abaixo do texto, na ordem de leitura. Quebram de linha quando não
  /// cabem lado a lado.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.info, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
              ],
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
