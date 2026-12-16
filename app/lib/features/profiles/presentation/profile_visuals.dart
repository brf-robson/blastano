import 'package:material_ui/material_ui.dart';

import '../domain/user_profile.dart';

/// Ícone de cada perfil (fica na camada de interface, fora do domínio).
extension UserProfileVisuals on UserProfile {
  IconData get icon => switch (this) {
    UserProfile.member => Icons.people_alt_outlined,
    UserProfile.team => Icons.queue_music_outlined,
    UserProfile.technician => Icons.cast_outlined,
  };
}
