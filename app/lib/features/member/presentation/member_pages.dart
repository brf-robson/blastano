import 'package:material_ui/material_ui.dart';

import '../../../app/router/routes.dart';
import '../../../shared/widgets/adaptive_shell.dart';
import '../../../shared/widgets/placeholder_page.dart';

/// Abas do Perfil Membro: no máximo 3, grandes e com rótulo (Etapa 1.2).
const memberDestinations = [
  ShellDestination(
    path: Routes.memberToday,
    label: 'Culto Hoje',
    icon: Icons.event_outlined,
    selectedIcon: Icons.event,
    page: PlaceholderPage(
      title: 'Culto Hoje',
      icon: Icons.event_outlined,
      message: 'O roteiro do culto de hoje aparece aqui.',
    ),
  ),
  ShellDestination(
    path: Routes.memberBible,
    label: 'Bíblia',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book,
    page: PlaceholderPage(
      title: 'Bíblia',
      icon: Icons.menu_book_outlined,
      message: 'Leitura com várias traduções chega na Etapa 1.3.',
    ),
  ),
  ShellDestination(
    path: Routes.memberNotices,
    label: 'Avisos',
    icon: Icons.campaign_outlined,
    selectedIcon: Icons.campaign,
    page: PlaceholderPage(
      title: 'Avisos',
      icon: Icons.campaign_outlined,
      message: 'Os avisos da igreja aparecem aqui.',
    ),
  ),
];
