/// Acordes e tons: leitura, escrita e transposição por semitons.
///
/// Aceita a escrita usual das cifras brasileiras: `G`, `Em7`, `C7M`,
/// `D/F#`, `Bb`, `F#m7(b5)`, `A(9)`, `Dsus4`, `E°`. Bemol com `b` ou `♭`,
/// sustenido com `#` ou `♯`.
library;

/// Nomes das 12 notas com sustenido e com bemol, a partir de Dó.
const _sharpNames = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
];
const _flatNames = [
  'C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B', //
];

const _letterPitch = {
  'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11, //
};

/// Altura (0 = Dó … 11 = Si) de uma nota escrita, ou `null`.
int? pitchOf(String note) {
  if (note.isEmpty) return null;
  final base = _letterPitch[note[0]];
  if (base == null) return null;
  var pitch = base;
  for (final c in note.substring(1).split('')) {
    switch (c) {
      case '#' || '♯':
        pitch++;
      case 'b' || '♭':
        pitch--;
      default:
        return null;
    }
  }
  return pitch % 12;
}

/// Nome de uma altura, com sustenido ou bemol.
String noteName(int pitch, {required bool flats}) =>
    (flats ? _flatNames : _sharpNames)[pitch % 12];

// Nota: letra + até dois acidentes.
const _notePattern = r'[A-G](?:[#b♯♭]{0,2})';

// O que pode vir depois da nota: m, maj, 7M, sus4, add9, dim, °, +, (b5)…
const _qualityPattern =
    r'(?:maj|min|dim|aug|sus|add|m|M|º|°|ø|\+|-|\d+|\(|\)|[#b♯♭]|,|/(?=\d))*';

final _chordRegex = RegExp(
  '^($_notePattern)($_qualityPattern)(?:/($_notePattern))?\$',
);

/// Um acorde: nota fundamental, qualidade (o resto do nome) e baixo.
class Chord {
  const Chord({required this.root, this.quality = '', this.bass});

  /// Nota fundamental como foi escrita (`C#`, `Bb`).
  final String root;

  /// Tudo entre a fundamental e a barra: `m7`, `7M`, `sus4`, `(9)`.
  final String quality;

  /// Baixo depois da barra (`D/F#` → `F#`), se houver.
  final String? bass;

  /// Lê um acorde; `null` se o texto não parece acorde.
  static Chord? tryParse(String text) {
    final match = _chordRegex.firstMatch(text.trim());
    if (match == null) return null;
    return Chord(
      root: match.group(1)!,
      quality: match.group(2)!,
      bass: match.group(3),
    );
  }

  /// Acorde menor? (`m`, `m7`, `min`), mas não `maj`/`M`.
  bool get isMinor => quality.startsWith('m') && !quality.startsWith('maj');

  /// Sobe ([semitones] > 0) ou desce o acorde. Com 0, devolve igual.
  ///
  /// [flats] escolhe a grafia das notas alteradas (`A#` ou `Bb`).
  Chord transpose(int semitones, {required bool flats}) {
    if (semitones % 12 == 0) return this;
    String move(String note) =>
        noteName(pitchOf(note)! + semitones, flats: flats);
    return Chord(
      root: move(root),
      quality: quality,
      bass: bass == null ? null : move(bass!),
    );
  }

  @override
  String toString() => bass == null ? '$root$quality' : '$root$quality/$bass';

  @override
  bool operator ==(Object other) =>
      other is Chord && other.toString() == toString();

  @override
  int get hashCode => toString().hashCode;
}

/// Tom de uma música: nota e modo (maior ou menor).
class MusicalKey {
  const MusicalKey(this.pitch, {this.minor = false});

  /// 0 = Dó … 11 = Si.
  final int pitch;
  final bool minor;

  /// Os 24 tons, na grafia usada no app (C, Db, D, Eb…; Cm, C#m…).
  static final all = [
    for (var p = 0; p < 12; p++) MusicalKey(p),
    for (var p = 0; p < 12; p++) MusicalKey(p, minor: true),
  ];

  /// Lê `G`, `Em`, `Bb`, `F#m`. Outras qualidades não são tom.
  static MusicalKey? tryParse(String? text) {
    if (text == null) return null;
    final chord = Chord.tryParse(text);
    if (chord == null || chord.bass != null) return null;
    if (chord.quality != '' && chord.quality != 'm') return null;
    return MusicalKey(pitchOf(chord.root)!, minor: chord.quality == 'm');
  }

  // Grafia de cada tom: a que tem menos acidentes na armadura
  // (F# em vez de Gb no maior; C#m, G#m no menor).
  static const _majorFlats = {1, 3, 5, 8, 10}; // Db Eb F Ab Bb
  static const _minorFlats = {0, 2, 3, 5, 7, 10}; // Cm Dm Ebm Fm Gm Bbm

  /// O tom usa bemóis na armadura? Decide a grafia dos acordes.
  bool get prefersFlats =>
      minor ? _minorFlats.contains(pitch) : _majorFlats.contains(pitch);

  MusicalKey transpose(int semitones) =>
      MusicalKey((pitch + semitones) % 12, minor: minor);

  /// Semitons de [from] até este tom, entre -5 e +6 (o caminho mais curto).
  int semitonesFrom(MusicalKey from) {
    final diff = (pitch - from.pitch) % 12;
    return diff > 6 ? diff - 12 : diff;
  }

  String get name =>
      '${noteName(pitch, flats: prefersFlats)}${minor ? 'm' : ''}';

  @override
  String toString() => name;

  @override
  bool operator ==(Object other) =>
      other is MusicalKey && other.pitch == pitch && other.minor == minor;

  @override
  int get hashCode => Object.hash(pitch, minor);
}

/// Grafia a usar ao transpor: pelo tom de destino, se conhecido;
/// senão, sustenidos ao subir e bemóis ao descer.
bool flatsFor({MusicalKey? targetKey, required int semitones}) =>
    targetKey?.prefersFlats ?? semitones < 0;
