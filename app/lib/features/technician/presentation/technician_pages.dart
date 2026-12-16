import 'package:material_ui/material_ui.dart';

import '../../../app/router/routes.dart';
import '../../../shared/widgets/adaptive_shell.dart';
import '../../../shared/widgets/placeholder_page.dart';

/// Abas do Perfil Técnico/Projeção (cabine completa na Fase 3).
const technicianDestinations = [
  ShellDestination(
    path: Routes.technicianBooth,
    label: 'Cabine',
    icon: Icons.cast_outlined,
    selectedIcon: Icons.cast,
    page: PlaceholderPage(
      title: 'Cabine de projeção',
      icon: Icons.cast_outlined,
      message: 'Acervo, roteiro, prévia e ao vivo chegam na Fase 3.',
    ),
  ),
  ShellDestination(
    path: Routes.technicianBible,
    label: 'Bíblia',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book,
    page: PlaceholderPage(
      title: 'Bíblia',
      icon: Icons.menu_book_outlined,
      message: 'Busca e projeção de versículos.',
    ),
  ),
  ShellDestination(
    path: Routes.technicianSettings,
    label: 'Ajustes',
    icon: Icons.tune_outlined,
    selectedIcon: Icons.tune,
    page: PlaceholderPage(
      title: 'Ajustes',
      icon: Icons.tune_outlined,
      message: 'Telas, temas e rede local.',
    ),
  ),
];
