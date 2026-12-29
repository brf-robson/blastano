import '../../../shared/bible/verse_ref.dart';

export '../../../shared/bible/verse_ref.dart';

/// Um versículo de uma tradução.
class Verse {
  const Verse({
    required this.translationId,
    required this.ref,
    required this.text,
  });

  final String translationId;

  /// Endereço completo; [VerseRef.verse] é 0 no título do capítulo (os
  /// títulos dos Salmos, quando a tradução os tem).
  final VerseRef ref;
  final String text;

  int get number => ref.verse!;
  bool get isTitle => number == 0;

  @override
  bool operator ==(Object other) =>
      other is Verse &&
      other.translationId == translationId &&
      other.ref == ref &&
      other.text == text;

  @override
  int get hashCode => Object.hash(translationId, ref, text);
}
