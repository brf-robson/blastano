import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/shared_prefs_profile_repository.dart';
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SharedPrefsProfileRepository(ref.watch(sharedPreferencesProvider)),
);

/// Perfil ativo. `null` enquanto nenhum foi escolhido.
///
/// Trocar o estado aqui faz o roteador levar o usuário à área do novo
/// perfil automaticamente.
final profileControllerProvider =
    NotifierProvider<ProfileController, UserProfile?>(ProfileController.new);

class ProfileController extends Notifier<UserProfile?> {
  @override
  UserProfile? build() => ref.watch(profileRepositoryProvider).read();

  Future<void> select(UserProfile profile) async {
    state = profile;
    await ref.read(profileRepositoryProvider).save(profile);
  }

  /// Esquece o perfil e volta para a tela de seleção.
  Future<void> clear() async {
    state = null;
    await ref.read(profileRepositoryProvider).clear();
  }
}
