import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/routes.dart';
import '../../domain/user_profile.dart';
import '../profile_controller.dart';
import '../profile_visuals.dart';
import '../../../../core/design_system/app_icons.dart';

/// Botão da barra superior para trocar de perfil sem sair da tela.
///
/// Ao escolher outro perfil, o roteador leva à área dele sozinho.
class ProfileSwitcher extends ConsumerWidget {
  const ProfileSwitcher({super.key});

  static const _otherOptions = '_mais';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(profileControllerProvider);

    return PopupMenuButton<String>(
      key: const ValueKey('profile-switcher'),
      tooltip: 'Trocar perfil',
      icon: Icon(current?.icon ?? AppIcons.person),
      onSelected: (value) {
        final profile = UserProfile.fromId(value);
        if (profile != null) {
          ref.read(profileControllerProvider.notifier).select(profile);
        } else {
          context.go(Routes.profileSelection);
        }
      },
      itemBuilder: (context) => [
        for (final profile in UserProfile.values)
          CheckedPopupMenuItem<String>(
            key: ValueKey('switch-to-${profile.id}'),
            value: profile.id,
            checked: profile == current,
            child: Text(profile.label),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: _otherOptions,
          child: Text('Tela de perfis'),
        ),
      ],
    );
  }
}
