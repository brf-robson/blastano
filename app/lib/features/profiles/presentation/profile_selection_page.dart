import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/routes.dart';
import '../../../core/brand/brand.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/widgets/large_option_card.dart';
import '../../appearance/presentation/appearance_sheet.dart';
import '../../appearance/presentation/widgets/text_size_controls.dart';
import '../domain/user_profile.dart';
import 'profile_controller.dart';
import 'profile_visuals.dart';
import '../../../core/design_system/app_icons.dart';

/// Primeira tela: escolha de perfil, com botões grandes e textos claros.
class ProfileSelectionPage extends ConsumerWidget {
  const ProfileSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final current = ref.watch(profileControllerProvider);

    return Scaffold(
      appBar: AppBar(
        // Ajustes de leitura antes mesmo de escolher o perfil.
        actions: const [
          TextSizeControls(),
          AppearanceButton(),
          SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: BrandMark(
                      size: 72,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    Brand.appName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall,
                  ),
                  Text(
                    '${Brand.church} · ${Brand.motto}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Como você vai usar o app?',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  for (final profile in UserProfile.values) ...[
                    LargeOptionCard(
                      key: ValueKey('profile-option-${profile.id}'),
                      icon: profile.icon,
                      title: profile.label,
                      description: profile.description,
                      selected: profile == current,
                      onTap: () async {
                        await ref
                            .read(profileControllerProvider.notifier)
                            .select(profile);
                        if (context.mounted) {
                          context.go(Routes.homeOf(profile));
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Você pode trocar de perfil quando quiser.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
