import 'user_profile.dart';

/// Guarda o perfil escolhido neste dispositivo.
///
/// Contrato do domínio: a implementação concreta fica em `data/`, para que
/// a regra de negócio não dependa de como o dado é armazenado.
abstract interface class ProfileRepository {
  /// Perfil salvo, ou `null` se nenhum foi escolhido ainda.
  UserProfile? read();

  Future<void> save(UserProfile profile);

  Future<void> clear();
}
