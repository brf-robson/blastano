import 'package:material_ui/material_ui.dart';

import '../../../app/router/routes.dart';
import '../../../shared/widgets/adaptive_shell.dart';
import '../../../shared/widgets/placeholder_page.dart';

/// Abas do Perfil Equipe/Louvor (conteúdo na Fase 2).
const teamDestinations = [
  ShellDestination(
    path: Routes.teamSongs,
    label: 'Repertório',
    icon: Icons.library_music_outlined,
    selectedIcon: Icons.library_music,
    page: PlaceholderPage(
      title: 'Repertório',
      icon: Icons.library_music_outlined,
      message: 'Músicas, letras e cifras chegam na Etapa 2.1.',
    ),
  ),
  ShellDestination(
    path: Routes.teamSchedules,
    label: 'Escalas',
    icon: Icons.calendar_month_outlined,
    selectedIcon: Icons.calendar_month,
    page: PlaceholderPage(
      title: 'Escalas',
      icon: Icons.calendar_month_outlined,
      message: 'Escalas da equipe chegam na Etapa 2.2.',
    ),
  ),
  ShellDestination(
    path: Routes.teamSetlist,
    label: 'Roteiro',
    icon: Icons.format_list_numbered,
    selectedIcon: Icons.format_list_numbered,
    page: PlaceholderPage(
      title: 'Roteiro do culto',
      icon: Icons.format_list_numbered,
      message: 'A montagem do roteiro chega na Etapa 2.2.',
    ),
  ),
];
