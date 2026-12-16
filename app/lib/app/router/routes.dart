import '../../features/profiles/domain/user_profile.dart';

/// Caminhos de todas as rotas do app, num só lugar.
///
/// Cada perfil tem sua própria área com prefixo próprio (`/membro`,
/// `/equipe`, `/tecnico`). O guarda do roteador usa esse prefixo para
/// impedir que um perfil abra a área de outro.
abstract final class Routes {
  static const profileSelection = '/perfil';

  // Membro
  static const memberRoot = '/membro';
  static const memberToday = '$memberRoot/culto-hoje';
  static const memberBible = '$memberRoot/biblia';
  static const memberNotices = '$memberRoot/avisos';

  // Equipe / Louvor
  static const teamRoot = '/equipe';
  static const teamSongs = '$teamRoot/repertorio';
  static const teamSchedules = '$teamRoot/escalas';
  static const teamSetlist = '$teamRoot/roteiro';

  // Técnico / Projeção
  static const technicianRoot = '/tecnico';
  static const technicianBooth = '$technicianRoot/cabine';
  static const technicianBible = '$technicianRoot/biblia';
  static const technicianSettings = '$technicianRoot/ajustes';

  /// Prefixo da área de um perfil.
  static String rootOf(UserProfile profile) => switch (profile) {
    UserProfile.member => memberRoot,
    UserProfile.team => teamRoot,
    UserProfile.technician => technicianRoot,
  };

  /// Tela inicial de um perfil.
  static String homeOf(UserProfile profile) => switch (profile) {
    UserProfile.member => memberToday,
    UserProfile.team => teamSongs,
    UserProfile.technician => technicianBooth,
  };

  /// Perfil dono de um caminho, ou `null` se o caminho é neutro.
  static UserProfile? ownerOf(String location) {
    for (final profile in UserProfile.values) {
      final root = rootOf(profile);
      if (location == root || location.startsWith('$root/')) return profile;
    }
    return null;
  }
}
