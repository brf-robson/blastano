import 'chord.dart';

/// Tipos de bloco da letra.
enum SectionType {
  intro('Introdução'),
  verse('Verso'),
  preChorus('Pré-refrão'),
  chorus('Refrão'),
  bridge('Ponte'),
  instrumental('Instrumental'),
  ending('Final');

  const SectionType(this.label);

  final String label;

  static SectionType fromName(String name) => SectionType.values.firstWhere(
    (t) => t.name == name,
    orElse: () => SectionType.verse,
  );
}

/// Um bloco da música (Verso, Refrão, Ponte…), com letra e cifra juntas.
class SongSection {
  const SongSection({required this.type, required this.content});

  final SectionType type;

  /// Letra com os acordes entre colchetes (ver `ChordSheet`).
  final String content;

  SongSection copyWith({SectionType? type, String? content}) =>
      SongSection(type: type ?? this.type, content: content ?? this.content);
}

/// Música do repertório.
class Song {
  const Song({
    this.id,
    required this.title,
    this.artist = '',
    this.originalKey,
    this.bpm,
    this.sections = const [],
    this.updatedAt,
  });

  /// UUID da música; nulo enquanto não foi salva.
  final String? id;
  final String title;
  final String artist;

  /// Tom original (`G`, `Em`); nulo se não informado.
  final MusicalKey? originalKey;
  final int? bpm;
  final List<SongSection> sections;
  final DateTime? updatedAt;

  /// Menor e maior BPM aceitos.
  static const minBpm = 20;
  static const maxBpm = 300;

  /// Nome de cada bloco, numerando os repetidos: "Verso 1", "Verso 2",
  /// mas só "Refrão" se houver um refrão.
  List<String> get sectionLabels {
    final totals = <SectionType, int>{};
    for (final s in sections) {
      totals[s.type] = (totals[s.type] ?? 0) + 1;
    }
    final seen = <SectionType, int>{};
    return [
      for (final s in sections)
        if (totals[s.type]! > 1)
          '${s.type.label} ${seen[s.type] = (seen[s.type] ?? 0) + 1}'
        else
          s.type.label,
    ];
  }

  Song copyWith({String? id, DateTime? updatedAt}) => Song(
    id: id ?? this.id,
    title: title,
    artist: artist,
    originalKey: originalKey,
    bpm: bpm,
    sections: sections,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// Linha da lista do repertório (sem a letra).
class SongSummary {
  const SongSummary({
    required this.id,
    required this.title,
    required this.artist,
    this.originalKey,
    this.bpm,
  });

  final String id;
  final String title;
  final String artist;
  final MusicalKey? originalKey;
  final int? bpm;
}
