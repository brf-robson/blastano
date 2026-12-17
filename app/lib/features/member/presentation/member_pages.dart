import '../../../app/router/routes.dart';
import '../../../core/design_system/app_icons.dart';
import '../../../shared/widgets/adaptive_shell.dart';
import '../../../shared/widgets/placeholder_page.dart';

/// Abas do Perfil Membro: no máximo 3, grandes e com rótulo (Etapa 1.2).
const memberDestinations = [
  ShellDestination(
    path: Routes.memberToday,
    label: 'Culto Hoje',
    icon: AppIcons.serviceToday,
    page: PlaceholderPage(
      title: 'Culto Hoje',
      icon: AppIcons.serviceToday,
      message: 'O roteiro do culto de hoje aparece aqui.',
    ),
  ),
  ShellDestination(
    path: Routes.memberBible,
    label: 'Bíblia',
    icon: AppIcons.bible,
    page: PlaceholderPage(
      title: 'Bíblia',
      icon: AppIcons.bible,
      message: 'Leitura com várias traduções chega na Etapa 1.3.',
    ),
  ),
  ShellDestination(
    path: Routes.memberNotices,
    label: 'Avisos',
    icon: AppIcons.notices,
    page: PlaceholderPage(
      title: 'Avisos',
      icon: AppIcons.notices,
      message: 'Os avisos da igreja aparecem aqui.',
    ),
  ),
];
