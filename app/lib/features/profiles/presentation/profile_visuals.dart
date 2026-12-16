import 'package:material_ui/material_ui.dart';

import '../domain/user_profile.dart';
import '../../../core/design_system/app_icons.dart';

/// Ícone de cada perfil (fica na camada de interface, fora do domínio).
extension UserProfileVisuals on UserProfile {
  IconData get icon => switch (this) {
    UserProfile.member => AppIcons.memberProfile,
    UserProfile.team => AppIcons.teamProfile,
    UserProfile.technician => AppIcons.technicianProfile,
  };
}
