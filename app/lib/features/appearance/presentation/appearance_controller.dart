import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/shared_prefs_appearance_repository.dart';
import '../domain/appearance_repository.dart';
import '../domain/appearance_settings.dart';

final appearanceRepositoryProvider = Provider<AppearanceRepository>(
  (ref) =>
      SharedPrefsAppearanceRepository(ref.watch(sharedPreferencesProvider)),
);

/// Aparência atual (tamanho do texto e tema), aplicada ao app inteiro.
final appearanceControllerProvider =
    NotifierProvider<AppearanceController, AppearanceSettings>(
      AppearanceController.new,
    );

class AppearanceController extends Notifier<AppearanceSettings> {
  @override
  AppearanceSettings build() => ref.watch(appearanceRepositoryProvider).read();

  /// A+
  Future<void> increaseText() =>
      _update(state.copyWith(textScale: state.largerTextScale));

  /// A-
  Future<void> decreaseText() =>
      _update(state.copyWith(textScale: state.smallerTextScale));

  Future<void> resetText() =>
      _update(state.copyWith(textScale: AppearanceSettings.defaultTextScale));

  Future<void> setTheme(ThemeChoice theme) =>
      _update(state.copyWith(theme: theme));

  Future<void> _update(AppearanceSettings next) async {
    if (next == state) return;
    state = next;
    await ref.read(appearanceRepositoryProvider).save(next);
  }
}
