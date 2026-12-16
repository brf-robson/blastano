import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/brand/brand.dart';
import '../../features/profiles/domain/user_profile.dart';
import '../../features/profiles/presentation/widgets/profile_switcher.dart';

/// Uma aba da área de um perfil.
class ShellDestination {
  const ShellDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.page,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}

/// Moldura da área de um perfil: barra inferior no celular e trilho
/// lateral em telas largas (desktop/tablet).
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.profile,
    required this.navigationShell,
    required this.destinations,
  });

  /// Largura a partir da qual a navegação vai para a lateral.
  static const wideBreakpoint = 840.0;

  final UserProfile profile;
  final StatefulNavigationShell navigationShell;
  final List<ShellDestination> destinations;

  void _goTo(int index) => navigationShell.goBranch(
    index,
    // Tocar de novo na aba atual volta ao início dela.
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= wideBreakpoint;
    final index = navigationShell.currentIndex;

    final appBar = AppBar(
      title: Text('${Brand.appName} · ${profile.label}'),
      actions: const [ProfileSwitcher(), SizedBox(width: 8)],
    );

    if (wide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: _goTo,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: Text(d.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: _goTo,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}
