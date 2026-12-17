/// Tema escolhido pela pessoa.
enum ThemeChoice {
  system(id: 'sistema', label: 'Igual ao aparelho'),
  light(id: 'claro', label: 'Claro'),
  dark(id: 'escuro', label: 'Escuro (cabine)'),
  highContrast(id: 'alto-contraste', label: 'Alto contraste');

  const ThemeChoice({required this.id, required this.label});

  /// Identificador estável, usado para salvar a escolha.
  final String id;
  final String label;

  static ThemeChoice fromId(String? id) =>
      values.firstWhere((c) => c.id == id, orElse: () => ThemeChoice.system);
}

/// Preferências de aparência deste dispositivo.
class AppearanceSettings {
  const AppearanceSettings({
    this.textScale = defaultTextScale,
    this.theme = ThemeChoice.system,
  });

  /// Degraus do A+/A-. O valor multiplica o tamanho de texto do aparelho.
  static const textScaleSteps = [0.9, 1.0, 1.15, 1.3, 1.5, 1.75, 2.0];
  static const defaultTextScale = 1.0;

  final double textScale;
  final ThemeChoice theme;

  bool get canIncreaseText => textScale < textScaleSteps.last;
  bool get canDecreaseText => textScale > textScaleSteps.first;

  /// Próximo degrau acima (A+), ou o mesmo valor se já é o maior.
  double get largerTextScale => textScaleSteps.firstWhere(
    (step) => step > textScale,
    orElse: () => textScaleSteps.last,
  );

  /// Próximo degrau abaixo (A-), ou o mesmo valor se já é o menor.
  double get smallerTextScale => textScaleSteps.lastWhere(
    (step) => step < textScale,
    orElse: () => textScaleSteps.first,
  );

  /// Encaixa um valor salvo no degrau mais próximo.
  static double snapTextScale(double value) => textScaleSteps.reduce(
    (a, b) => (a - value).abs() <= (b - value).abs() ? a : b,
  );

  /// Texto curto para leitores de tela e para a tela de ajustes.
  String get textScaleLabel => '${(textScale * 100).round()}%';

  AppearanceSettings copyWith({double? textScale, ThemeChoice? theme}) =>
      AppearanceSettings(
        textScale: textScale ?? this.textScale,
        theme: theme ?? this.theme,
      );

  @override
  bool operator ==(Object other) =>
      other is AppearanceSettings &&
      other.textScale == textScale &&
      other.theme == theme;

  @override
  int get hashCode => Object.hash(textScale, theme);
}
