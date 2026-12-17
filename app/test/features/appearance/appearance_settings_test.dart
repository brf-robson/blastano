import 'package:blastano/features/appearance/data/shared_prefs_appearance_repository.dart';
import 'package:blastano/features/appearance/domain/appearance_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppearanceSettings', () {
    test('A+ e A- andam pelos degraus e param nas pontas', () {
      var s = const AppearanceSettings();
      expect(s.largerTextScale, 1.15);
      expect(s.smallerTextScale, 0.9);

      s = s.copyWith(textScale: AppearanceSettings.textScaleSteps.last);
      expect(s.canIncreaseText, isFalse);
      expect(s.largerTextScale, s.textScale);

      s = s.copyWith(textScale: AppearanceSettings.textScaleSteps.first);
      expect(s.canDecreaseText, isFalse);
      expect(s.smallerTextScale, s.textScale);
    });

    test('valor salvo fora dos degraus é encaixado no mais próximo', () {
      expect(AppearanceSettings.snapTextScale(1.2), 1.15);
      expect(AppearanceSettings.snapTextScale(9), 2.0);
    });

    test('rótulo em porcentagem', () {
      expect(const AppearanceSettings(textScale: 1.3).textScaleLabel, '130%');
    });
  });

  group('SharedPrefsAppearanceRepository', () {
    test('sem nada salvo, usa o padrão', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SharedPrefsAppearanceRepository(
        await SharedPreferences.getInstance(),
      );
      expect(repo.read(), const AppearanceSettings());
    });

    test('salva e lê texto e tema', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = SharedPrefsAppearanceRepository(
        await SharedPreferences.getInstance(),
      );
      const settings = AppearanceSettings(
        textScale: 1.5,
        theme: ThemeChoice.highContrast,
      );
      await repo.save(settings);
      expect(repo.read(), settings);
    });

    test('tema desconhecido volta para "igual ao aparelho"', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsAppearanceRepository.themeKey: 'roxo',
      });
      final repo = SharedPrefsAppearanceRepository(
        await SharedPreferences.getInstance(),
      );
      expect(repo.read().theme, ThemeChoice.system);
    });
  });
}
