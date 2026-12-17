import '../../../app/router/routes.dart';
import '../../../core/design_system/app_icons.dart';
import '../../../shared/widgets/adaptive_shell.dart';
import '../../../shared/widgets/placeholder_page.dart';

/// Abas do Perfil Técnico/Projeção (cabine completa na Fase 3).
const technicianDestinations = [
  ShellDestination(
    path: Routes.technicianBooth,
    label: 'Cabine',
    icon: AppIcons.projectionBooth,
    page: PlaceholderPage(
      title: 'Cabine de projeção',
      icon: AppIcons.projectionBooth,
      message: 'Acervo, roteiro, prévia e ao vivo chegam na Fase 3.',
    ),
  ),
  ShellDestination(
    path: Routes.technicianBible,
    label: 'Bíblia',
    icon: AppIcons.bible,
    page: PlaceholderPage(
      title: 'Bíblia',
      icon: AppIcons.bible,
      message: 'Busca e projeção de versículos.',
    ),
  ),
  ShellDestination(
    path: Routes.technicianSettings,
    label: 'Ajustes',
    icon: AppIcons.settings,
    page: PlaceholderPage(
      title: 'Ajustes',
      icon: AppIcons.settings,
      message: 'Telas, temas e rede local.',
    ),
  ),
];
