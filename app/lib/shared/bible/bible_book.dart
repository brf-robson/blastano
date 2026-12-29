/// Testamento a que um livro pertence.
enum Testament {
  old(label: 'Antigo Testamento'),
  newTestament(label: 'Novo Testamento');

  const Testament({required this.label});

  final String label;
}

/// Um dos 66 livros do cânone protestante.
///
/// O [id] (1 = Gênesis … 66 = Apocalipse) é a chave usada no banco, igual
/// em todas as traduções.
class BibleBook {
  const BibleBook({
    required this.id,
    required this.name,
    required this.abbreviation,
    required this.chapterCount,
  });

  final int id;
  final String name;

  /// Abreviação usual em português (Gn, Êx, Jo...).
  final String abbreviation;
  final int chapterCount;

  Testament get testament => id <= 39 ? Testament.old : Testament.newTestament;

  @override
  String toString() => name;
}

/// Os 66 livros, em ordem.
abstract final class BibleBooks {
  static const all = [
    BibleBook(id: 1, name: 'Gênesis', abbreviation: 'Gn', chapterCount: 50),
    BibleBook(id: 2, name: 'Êxodo', abbreviation: 'Êx', chapterCount: 40),
    BibleBook(id: 3, name: 'Levítico', abbreviation: 'Lv', chapterCount: 27),
    BibleBook(id: 4, name: 'Números', abbreviation: 'Nm', chapterCount: 36),
    BibleBook(
      id: 5,
      name: 'Deuteronômio',
      abbreviation: 'Dt',
      chapterCount: 34,
    ),
    BibleBook(id: 6, name: 'Josué', abbreviation: 'Js', chapterCount: 24),
    BibleBook(id: 7, name: 'Juízes', abbreviation: 'Jz', chapterCount: 21),
    BibleBook(id: 8, name: 'Rute', abbreviation: 'Rt', chapterCount: 4),
    BibleBook(id: 9, name: '1 Samuel', abbreviation: '1Sm', chapterCount: 31),
    BibleBook(id: 10, name: '2 Samuel', abbreviation: '2Sm', chapterCount: 24),
    BibleBook(id: 11, name: '1 Reis', abbreviation: '1Rs', chapterCount: 22),
    BibleBook(id: 12, name: '2 Reis', abbreviation: '2Rs', chapterCount: 25),
    BibleBook(
      id: 13,
      name: '1 Crônicas',
      abbreviation: '1Cr',
      chapterCount: 29,
    ),
    BibleBook(
      id: 14,
      name: '2 Crônicas',
      abbreviation: '2Cr',
      chapterCount: 36,
    ),
    BibleBook(id: 15, name: 'Esdras', abbreviation: 'Ed', chapterCount: 10),
    BibleBook(id: 16, name: 'Neemias', abbreviation: 'Ne', chapterCount: 13),
    BibleBook(id: 17, name: 'Ester', abbreviation: 'Et', chapterCount: 10),
    BibleBook(id: 18, name: 'Jó', abbreviation: 'Jó', chapterCount: 42),
    BibleBook(id: 19, name: 'Salmos', abbreviation: 'Sl', chapterCount: 150),
    BibleBook(id: 20, name: 'Provérbios', abbreviation: 'Pv', chapterCount: 31),
    BibleBook(
      id: 21,
      name: 'Eclesiastes',
      abbreviation: 'Ec',
      chapterCount: 12,
    ),
    BibleBook(id: 22, name: 'Cânticos', abbreviation: 'Ct', chapterCount: 8),
    BibleBook(id: 23, name: 'Isaías', abbreviation: 'Is', chapterCount: 66),
    BibleBook(id: 24, name: 'Jeremias', abbreviation: 'Jr', chapterCount: 52),
    BibleBook(id: 25, name: 'Lamentações', abbreviation: 'Lm', chapterCount: 5),
    BibleBook(id: 26, name: 'Ezequiel', abbreviation: 'Ez', chapterCount: 48),
    BibleBook(id: 27, name: 'Daniel', abbreviation: 'Dn', chapterCount: 12),
    BibleBook(id: 28, name: 'Oseias', abbreviation: 'Os', chapterCount: 14),
    BibleBook(id: 29, name: 'Joel', abbreviation: 'Jl', chapterCount: 3),
    BibleBook(id: 30, name: 'Amós', abbreviation: 'Am', chapterCount: 9),
    BibleBook(id: 31, name: 'Obadias', abbreviation: 'Ob', chapterCount: 1),
    BibleBook(id: 32, name: 'Jonas', abbreviation: 'Jn', chapterCount: 4),
    BibleBook(id: 33, name: 'Miqueias', abbreviation: 'Mq', chapterCount: 7),
    BibleBook(id: 34, name: 'Naum', abbreviation: 'Na', chapterCount: 3),
    BibleBook(id: 35, name: 'Habacuque', abbreviation: 'Hc', chapterCount: 3),
    BibleBook(id: 36, name: 'Sofonias', abbreviation: 'Sf', chapterCount: 3),
    BibleBook(id: 37, name: 'Ageu', abbreviation: 'Ag', chapterCount: 2),
    BibleBook(id: 38, name: 'Zacarias', abbreviation: 'Zc', chapterCount: 14),
    BibleBook(id: 39, name: 'Malaquias', abbreviation: 'Ml', chapterCount: 4),
    BibleBook(id: 40, name: 'Mateus', abbreviation: 'Mt', chapterCount: 28),
    BibleBook(id: 41, name: 'Marcos', abbreviation: 'Mc', chapterCount: 16),
    BibleBook(id: 42, name: 'Lucas', abbreviation: 'Lc', chapterCount: 24),
    BibleBook(id: 43, name: 'João', abbreviation: 'Jo', chapterCount: 21),
    BibleBook(id: 44, name: 'Atos', abbreviation: 'At', chapterCount: 28),
    BibleBook(id: 45, name: 'Romanos', abbreviation: 'Rm', chapterCount: 16),
    BibleBook(
      id: 46,
      name: '1 Coríntios',
      abbreviation: '1Co',
      chapterCount: 16,
    ),
    BibleBook(
      id: 47,
      name: '2 Coríntios',
      abbreviation: '2Co',
      chapterCount: 13,
    ),
    BibleBook(id: 48, name: 'Gálatas', abbreviation: 'Gl', chapterCount: 6),
    BibleBook(id: 49, name: 'Efésios', abbreviation: 'Ef', chapterCount: 6),
    BibleBook(id: 50, name: 'Filipenses', abbreviation: 'Fp', chapterCount: 4),
    BibleBook(id: 51, name: 'Colossenses', abbreviation: 'Cl', chapterCount: 4),
    BibleBook(
      id: 52,
      name: '1 Tessalonicenses',
      abbreviation: '1Ts',
      chapterCount: 5,
    ),
    BibleBook(
      id: 53,
      name: '2 Tessalonicenses',
      abbreviation: '2Ts',
      chapterCount: 3,
    ),
    BibleBook(id: 54, name: '1 Timóteo', abbreviation: '1Tm', chapterCount: 6),
    BibleBook(id: 55, name: '2 Timóteo', abbreviation: '2Tm', chapterCount: 4),
    BibleBook(id: 56, name: 'Tito', abbreviation: 'Tt', chapterCount: 3),
    BibleBook(id: 57, name: 'Filemom', abbreviation: 'Fm', chapterCount: 1),
    BibleBook(id: 58, name: 'Hebreus', abbreviation: 'Hb', chapterCount: 13),
    BibleBook(id: 59, name: 'Tiago', abbreviation: 'Tg', chapterCount: 5),
    BibleBook(id: 60, name: '1 Pedro', abbreviation: '1Pe', chapterCount: 5),
    BibleBook(id: 61, name: '2 Pedro', abbreviation: '2Pe', chapterCount: 3),
    BibleBook(id: 62, name: '1 João', abbreviation: '1Jo', chapterCount: 5),
    BibleBook(id: 63, name: '2 João', abbreviation: '2Jo', chapterCount: 1),
    BibleBook(id: 64, name: '3 João', abbreviation: '3Jo', chapterCount: 1),
    BibleBook(id: 65, name: 'Judas', abbreviation: 'Jd', chapterCount: 1),
    BibleBook(id: 66, name: 'Apocalipse', abbreviation: 'Ap', chapterCount: 22),
  ];

  static BibleBook byId(int id) => all[id - 1];

  static Iterable<BibleBook> of(Testament testament) =>
      all.where((book) => book.testament == testament);
}
