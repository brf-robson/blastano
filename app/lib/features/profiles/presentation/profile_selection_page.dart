import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/routes.dart';
import '../../../core/brand/brand.dart';
import '../domain/user_profile.dart';
import 'profile_controller.dart';
import 'profile_visuals.dart';

/// Primeira tela: escolha de perfil, com botões grandes e textos claros.
class ProfileSelectionPage extends ConsumerWidget {
  const ProfileSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final current = ref.watch(profileControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.spa_outlined,
                    size: 56,
                    color: theme.colorScheme.primary,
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
                    _ProfileOption(
                      profile: profile,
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

class _ProfileOption extends StatelessWidget {
  const _ProfileOption({
    required this.profile,
    required this.selected,
    required this.onTap,
  });

  final UserProfile profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Perfil ${profile.label}. ${profile.description}',
      excludeSemantics: true,
      child: Card(
        key: ValueKey('profile-option-${profile.id}'),
        clipBehavior: Clip.antiAlias,
        color: selected ? scheme.primaryContainer : null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // Alvo de toque bem maior que o mínimo de 48 px.
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(profile.icon, size: 40, color: scheme.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.label, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          profile.description,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                  if (selected) Icon(Icons.check_circle, color: scheme.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
