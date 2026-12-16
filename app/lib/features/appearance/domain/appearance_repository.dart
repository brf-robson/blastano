import 'appearance_settings.dart';

/// Guarda as preferências de aparência neste dispositivo.
abstract interface class AppearanceRepository {
  AppearanceSettings read();

  Future<void> save(AppearanceSettings settings);
}
