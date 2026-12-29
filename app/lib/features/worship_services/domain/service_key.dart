import '../../../shared/music/chord.dart';

/// Como abrir a cifra de uma música do roteiro.
sealed class ServiceKey {
  const ServiceKey();

  /// Tom em que a cifra abre; nulo se a música não tem tom informado.
  MusicalKey? get key;

  /// Quanto transpor a partir da cifra cadastrada. O ajuste feito na tela é
  /// somado a este valor e não é guardado.
  int get semitones;
}

/// Nenhum tom foi escolhido: vale o original e acompanha as mudanças dele.
class FollowsOriginalKey extends ServiceKey {
  const FollowsOriginalKey(this.key);

  @override
  final MusicalKey? key;

  @override
  int get semitones => 0;
}

/// Há um tom escolhido, do mesmo modo do original.
class FixedServiceKey extends ServiceKey {
  const FixedServiceKey({required this.key, required this.original});

  @override
  final MusicalKey key;
  final MusicalKey original;

  @override
  int get semitones => key.semitonesFrom(original);
}

/// Por que o tom escolhido não serve mais.
enum KeyCheckReason {
  /// A música ficou sem tom original.
  originalMissing,

  /// O original passou de maior para menor, ou o contrário.
  modeChanged,
}

/// O tom escolhido precisa ser conferido; a cifra abre como cadastrada.
class ServiceKeyToCheck extends ServiceKey {
  const ServiceKeyToCheck({
    required this.chosen,
    required this.original,
    required this.reason,
  });

  final MusicalKey chosen;
  final MusicalKey? original;
  final KeyCheckReason reason;

  @override
  MusicalKey? get key => original;

  @override
  int get semitones => 0;
}

/// Decide o tom a partir do escolhido para o culto e do original da música.
ServiceKey resolveServiceKey(MusicalKey? chosen, MusicalKey? original) {
  if (chosen == null) return FollowsOriginalKey(original);
  if (original != null && original.minor == chosen.minor) {
    return FixedServiceKey(key: chosen, original: original);
  }
  return ServiceKeyToCheck(
    chosen: chosen,
    original: original,
    reason: original == null
        ? KeyCheckReason.originalMissing
        : KeyCheckReason.modeChanged,
  );
}

/// Os 12 tons que o culto pode usar, no mesmo modo do original.
///
/// Vazio se a música não tem tom original: primeiro é preciso informá-lo.
List<MusicalKey> serviceKeyOptions(MusicalKey? original) => [
  if (original != null)
    for (final key in MusicalKey.all)
      if (key.minor == original.minor) key,
];
