import 'package:blastano/features/profiles/data/shared_prefs_profile_repository.dart';
import 'package:blastano/features/profiles/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('salva, lê e apaga o perfil', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = SharedPrefsProfileRepository(
      await SharedPreferences.getInstance(),
    );

    expect(repo.read(), isNull);
    await repo.save(UserProfile.technician);
    expect(repo.read(), UserProfile.technician);
    await repo.clear();
    expect(repo.read(), isNull);
  });

  test('valor desconhecido é tratado como sem perfil', () async {
    SharedPreferences.setMockInitialValues({
      SharedPrefsProfileRepository.storageKey: 'pastor',
    });
    final repo = SharedPrefsProfileRepository(
      await SharedPreferences.getInstance(),
    );
    expect(repo.read(), isNull);
  });
}
