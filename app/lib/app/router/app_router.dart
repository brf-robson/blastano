import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/member/presentation/member_pages.dart';
import '../../features/profiles/domain/user_profile.dart';
import '../../features/profiles/presentation/profile_controller.dart';
import '../../features/profiles/presentation/profile_selection_page.dart';
import '../../features/team/presentation/team_pages.dart';
import '../../features/technician/presentation/technician_pages.dart';
import '../../shared/widgets/adaptive_shell.dart';
import 'routes.dart';

/// Decide para onde redirecionar, dado o perfil ativo e o caminho pedido.
///
/// Função pura, separada do [GoRouter] para ser testada sem widgets.
String? resolveRedirect({
  required UserProfile? profile,
  required String location,
}) {
  // Sem perfil escolhido: só a tela de seleção é acessível.
  if (profile == null) {
    return location == Routes.profileSelection ? null : Routes.profileSelection;
  }

  // A tela de seleção continua acessível para trocar de perfil.
  if (location == Routes.profileSelection) return null;

  // Área de outro perfil (ou raiz/caminho desconhecido): vai para a
  // tela inicial do perfil ativo.
  final owner = Routes.ownerOf(location);
  if (owner != profile) return Routes.homeOf(profile);

  // Raiz da área sem tela específica: vai para a tela inicial.
  if (location == Routes.rootOf(profile)) return Routes.homeOf(profile);

  return null;
}

/// Roteador do app. Criado uma vez e reavaliado quando o perfil muda.
final appRouterProvider = Provider<GoRouter>((ref) {
  // Notifica o GoRouter a cada troca de perfil, para reexecutar o redirect
  // sem recriar o roteador (o que perderia o estado de navegação).
  final profileChanges = ValueNotifier<UserProfile?>(
    ref.read(profileControllerProvider),
  );
  ref.listen(profileControllerProvider, (_, next) {
    profileChanges.value = next;
  });

  final router = GoRouter(
    // Com perfil salvo, abre direto na área dele; senão, na seleção.
    initialLocation: switch (profileChanges.value) {
      final profile? => Routes.homeOf(profile),
      null => Routes.profileSelection,
    },
    refreshListenable: profileChanges,
    redirect: (context, state) => resolveRedirect(
      profile: profileChanges.value,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(
        path: Routes.profileSelection,
        builder: (context, state) => const ProfileSelectionPage(),
      ),
      _profileShell(
        profile: UserProfile.member,
        destinations: memberDestinations,
      ),
      _profileShell(profile: UserProfile.team, destinations: teamDestinations),
      _profileShell(
        profile: UserProfile.technician,
        destinations: technicianDestinations,
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    profileChanges.dispose();
  });

  return router;
});

/// Monta a área de um perfil: um [StatefulShellRoute] com uma aba por
/// destino, preservando o estado de cada aba ao alternar entre elas.
StatefulShellRoute _profileShell({
  required UserProfile profile,
  required List<ShellDestination> destinations,
}) {
  return StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) => AdaptiveShell(
      profile: profile,
      navigationShell: navigationShell,
      destinations: destinations,
    ),
    branches: [
      for (final destination in destinations)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: destination.path,
              builder: (context, state) => destination.page,
            ),
          ],
        ),
    ],
  );
}
