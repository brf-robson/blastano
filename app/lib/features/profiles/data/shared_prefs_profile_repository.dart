import 'package:shared_preferences/shared_preferences.dart';

import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

/// [ProfileRepository] local, em [SharedPreferences].
class SharedPrefsProfileRepository implements ProfileRepository {
  SharedPrefsProfileRepository(this._preferences);

  static const storageKey = 'blastano.profile';

  final SharedPreferences _preferences;

  @override
  UserProfile? read() => UserProfile.fromId(_preferences.getString(storageKey));

  @override
  Future<void> save(UserProfile profile) =>
      _preferences.setString(storageKey, profile.id);

  @override
  Future<void> clear() => _preferences.remove(storageKey);
}
