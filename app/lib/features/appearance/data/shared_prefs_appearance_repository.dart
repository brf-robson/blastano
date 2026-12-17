import 'package:shared_preferences/shared_preferences.dart';

import '../domain/appearance_repository.dart';
import '../domain/appearance_settings.dart';

/// [AppearanceRepository] local, em [SharedPreferences].
class SharedPrefsAppearanceRepository implements AppearanceRepository {
  SharedPrefsAppearanceRepository(this._preferences);

  static const textScaleKey = 'blastano.appearance.textScale';
  static const themeKey = 'blastano.appearance.theme';

  final SharedPreferences _preferences;

  @override
  AppearanceSettings read() {
    final scale = _preferences.getDouble(textScaleKey);
    return AppearanceSettings(
      textScale: scale == null
          ? AppearanceSettings.defaultTextScale
          : AppearanceSettings.snapTextScale(scale),
      theme: ThemeChoice.fromId(_preferences.getString(themeKey)),
    );
  }

  @override
  Future<void> save(AppearanceSettings settings) async {
    await _preferences.setDouble(textScaleKey, settings.textScale);
    await _preferences.setString(themeKey, settings.theme.id);
  }
}
