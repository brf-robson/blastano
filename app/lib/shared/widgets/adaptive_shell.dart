import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/brand/brand.dart';
import '../../core/design_system/tokens.dart';
import '../../features/appearance/presentation/appearance_sheet.dart';
import '../../features/appearance/presentation/widgets/text_size_controls.dart';
import '../../features/profiles/domain/user_profile.dart';
import '../../features/profiles/presentation/widgets/profile_switcher.dart';

/// Uma aba da área de um perfil.
class ShellDestination {
  const ShellDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.page,
  });

  final String path;
  final String label;

  /// Desenhado vazado; a aba selecionada mostra o mesmo ícone preenchido.
  final IconData icon;
  final Widget page;
}

/// Moldura da área de um perfil: barra inferior no celular e trilho
/// lateral em telas largas (desktop/tablet).
///
/// O Perfil Membro usa sempre a barra inferior grande, em qualquer tela,
/// e tem o A+/A- sempre visível no topo.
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
    final simplified = profile == UserProfile.member;
    final wide =
        !simplified && MediaQuery.sizeOf(context).width >= wideBreakpoint;
    final index = navigationShell.currentIndex;

    final appBar = AppBar(
      title: Text(
        '${Brand.appName} · ${profile.label}',
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        if (simplified) const TextSizeControls(),
        const AppearanceButton(),
        const ProfileSwitcher(),
        const SizedBox(width: AppSpacing.sm),
      ],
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
                    selectedIcon: Icon(d.icon, fill: 1),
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
      bottomNavigationBar: _BottomBar(
        large: simplified,
        selectedIndex: index,
        onSelected: _goTo,
        destinations: destinations,
      ),
    );
  }
}

/// Barra de abas inferior. Na versão grande (Perfil Membro), ícones e
/// rótulos ficam maiores e a barra mais alta, com alvos de toque generosos.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.large,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
  });

  final bool large;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<ShellDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconSize = large ? AppSizes.largeNavigationIcon : null;

    final bar = NavigationBar(
      key: ValueKey(large ? 'large-navigation-bar' : 'navigation-bar'),
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      height: large ? AppSizes.largeNavigationBarHeight : null,
      destinations: [
        for (final d in destinations)
          NavigationDestination(
            icon: Icon(d.icon, size: iconSize),
            selectedIcon: Icon(d.icon, size: iconSize, fill: 1),
            label: d.label,
          ),
      ],
    );
    // Linha separando a barra do conteúdo (grossa no alto contraste).
    final line = theme.dividerTheme.thickness ?? 1;
    final separated = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Divider(height: line, thickness: line),
        bar,
      ],
    );
    if (!large) return separated;

    // Rótulos maiores; o texto da barra acompanha o A+/A- só até 1,5x para
    // os três rótulos continuarem cabendo lado a lado.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: NavigationBarTheme(
        data: theme.navigationBarTheme.copyWith(
          labelTextStyle: WidgetStatePropertyAll(
            theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        child: separated,
      ),
    );
  }
}
