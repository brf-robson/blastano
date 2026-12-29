import 'package:blastano/features/worship_services/domain/service_key.dart';
import 'package:blastano/shared/music/chord.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  MusicalKey key(String name) => MusicalKey.tryParse(name)!;

  group('R12: sem escolha acompanha o original; com escolha fica fixo', () {
    test('sem escolha, muda junto com o original', () {
      for (final original in ['G', 'D', 'Em']) {
        final resolved = resolveServiceKey(null, key(original));
        expect(resolved, isA<FollowsOriginalKey>());
        expect(resolved.key, key(original));
        expect(resolved.semitones, 0);
      }
    });

    test('com escolha, o tom fica e só a distância muda', () {
      final fromG = resolveServiceKey(key('A'), key('G'));
      expect(fromG, isA<FixedServiceKey>());
      expect(fromG.key, key('A'));
      expect(fromG.semitones, 2);

      final fromD = resolveServiceKey(key('A'), key('D'));
      expect(fromD, isA<FixedServiceKey>());
      expect(fromD.key, key('A'));
      expect(fromD.semitones, -5);
    });

    test('escolher o tom original também fixa', () {
      expect(resolveServiceKey(key('G'), key('G')), isA<FixedServiceKey>());
      expect(resolveServiceKey(key('G'), key('D')).key, key('G'));
    });
  });

  test('R13: as opções são os 12 tons do mesmo modo', () {
    for (final original in [key('G'), key('Em')]) {
      final options = serviceKeyOptions(original);
      expect(options.toSet(), hasLength(12));
      expect(
        options,
        everyElement(predicate<MusicalKey>((k) => k.minor == original.minor)),
      );
      expect(options, contains(original));
      for (final option in options) {
        final resolved = resolveServiceKey(option, original);
        expect(resolved, isA<FixedServiceKey>());
        expect(original.transpose(resolved.semitones), option);
      }
    }
  });

  test('R14: o ajuste da tela soma ao tom do culto, sem mudá-lo', () {
    final original = key('G');
    final opened = resolveServiceKey(key('A'), original);
    const localAdjustment = 1;
    expect(original.transpose(opened.semitones + localAdjustment), key('Bb'));
    // Reabrir parte de novo do tom do culto.
    final reopened = resolveServiceKey(key('A'), original);
    expect(original.transpose(reopened.semitones), key('A'));
  });

  test('R15: sem tom original não há opções nem transposição', () {
    expect(serviceKeyOptions(null), isEmpty);
    final resolved = resolveServiceKey(null, null);
    expect(resolved, isA<FollowsOriginalKey>());
    expect(resolved.key, isNull);
    expect(resolved.semitones, 0);
  });

  group('R16: a escolha que não serve mais abre como cadastrada', () {
    test('o original foi removido', () {
      final resolved = resolveServiceKey(key('A'), null) as ServiceKeyToCheck;
      expect(resolved.reason, KeyCheckReason.originalMissing);
      expect(resolved.chosen, key('A'));
      expect(resolved.key, isNull);
      expect(resolved.semitones, 0);
    });

    test('o original mudou de modo, nos dois sentidos', () {
      for (final (chosen, original) in [('A', 'Gm'), ('Am', 'G')]) {
        final resolved =
            resolveServiceKey(key(chosen), key(original)) as ServiceKeyToCheck;
        expect(resolved.reason, KeyCheckReason.modeChanged);
        expect(resolved.key, key(original));
        expect(resolved.semitones, 0);
      }
    });
  });
}
