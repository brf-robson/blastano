import 'package:blastano/app/router/app_router.dart';
import 'package:blastano/app/router/routes.dart';
import 'package:blastano/features/profiles/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveRedirect', () {
    test('sem perfil, tudo leva à seleção', () {
      expect(
        resolveRedirect(profile: null, location: Routes.memberToday),
        Routes.profileSelection,
      );
      expect(
        resolveRedirect(profile: null, location: Routes.profileSelection),
        isNull,
      );
    });

    test('a seleção continua acessível com perfil escolhido', () {
      expect(
        resolveRedirect(
          profile: UserProfile.team,
          location: Routes.profileSelection,
        ),
        isNull,
      );
    });

    test('um perfil não abre a área de outro', () {
      expect(
        resolveRedirect(
          profile: UserProfile.member,
          location: Routes.technicianBooth,
        ),
        Routes.memberToday,
      );
    });

    test('raiz da área vai para a tela inicial do perfil', () {
      expect(
        resolveRedirect(profile: UserProfile.team, location: Routes.teamRoot),
        Routes.teamSongs,
      );
    });

    test('caminho próprio é mantido', () {
      expect(
        resolveRedirect(
          profile: UserProfile.technician,
          location: Routes.technicianSettings,
        ),
        isNull,
      );
    });

    test('prefixo parecido não conta como área do perfil', () {
      expect(Routes.ownerOf('/membros'), isNull);
      expect(Routes.ownerOf(Routes.memberBible), UserProfile.member);
    });
  });
}
