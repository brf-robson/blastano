import '../../../app/router/routes.dart';
import '../../../core/design_system/app_icons.dart';
import '../../../shared/widgets/adaptive_shell.dart';
import '../../../shared/widgets/placeholder_page.dart';

/// Abas do Perfil Equipe/Louvor (conteúdo na Fase 2).
const teamDestinations = [
  ShellDestination(
    path: Routes.teamSongs,
    label: 'Repertório',
    icon: AppIcons.repertoire,
    page: PlaceholderPage(
      title: 'Repertório',
      icon: AppIcons.repertoire,
      message: 'Músicas, letras e cifras chegam na Etapa 2.1.',
    ),
  ),
  ShellDestination(
    path: Routes.teamSchedules,
    label: 'Escalas',
    icon: AppIcons.schedules,
    page: PlaceholderPage(
      title: 'Escalas',
      icon: AppIcons.schedules,
      message: 'Escalas da equipe chegam na Etapa 2.2.',
    ),
  ),
  ShellDestination(
    path: Routes.teamSetlist,
    label: 'Roteiro',
    icon: AppIcons.serviceOrder,
    page: PlaceholderPage(
      title: 'Roteiro do culto',
      icon: AppIcons.serviceOrder,
      message: 'A montagem do roteiro chega na Etapa 2.2.',
    ),
  ),
];
