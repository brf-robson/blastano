import 'bible_book.dart';
import 'verse.dart';

/// Entende referências digitadas do jeito que as pessoas falam:
/// "Jo 3:16", "joão 3 16", "1 Co 13", "1ª coríntios 13.4", "sl 23".
///
/// Devolve `null` quando o texto não parece uma referência (aí a tela
/// faz uma busca por palavras).
VerseRef? parseReference(String input) {
  final match = _pattern.firstMatch(input.trim().toLowerCase());
  if (match == null) return null;

  final prefix = match.group(1) ?? '';
  final name = match.group(2)!.replaceAll(RegExp(r'\s+'), ' ').trim();
  final book = _findBook(prefix, name);
  if (book == null) return null;

  final chapter = int.tryParse(match.group(3) ?? '') ?? 1;
  if (chapter < 1 || chapter > book.chapterCount) return null;
  final verse = int.tryParse(match.group(4) ?? '');
  if (verse != null && verse < 1) return null;
  return VerseRef(book.id, chapter, verse);
}

// [1-3][ª º]? nome-do-livro capítulo[: . espaço versículo]
final _pattern = RegExp(
  r'^([1-3])?\s*[ªºo°]?\s*([a-zà-ÿ][a-zà-ÿ ]*?)\.?\s*(?:(\d{1,3})(?:\s*[:.,\s]\s*(\d{1,3}))?)?$',
);

BibleBook? _findBook(String prefix, String name) {
  String key(String value) => '$prefix$value';
  final typed = key(name.replaceAll(' ', ''));
  final plain = removeAccents(typed);

  // 1º: abreviação exata, com acento ("jó" é Jó; "jo" é João).
  for (final book in BibleBooks.all) {
    if (_compact(book.abbreviation) == typed) return book;
  }
  // 2º: nome completo, com ou sem acento.
  for (final book in BibleBooks.all) {
    final full = _compact(book.name);
    if (full == typed || removeAccents(full) == plain) return book;
  }
  // 3º: abreviação sem acento ("ex" é Êxodo).
  for (final book in BibleBooks.all) {
    if (removeAccents(_compact(book.abbreviation)) == plain) return book;
  }
  // 4º: começo do nome, se só um livro combinar ("gen", "apoc").
  final candidates = [
    for (final book in BibleBooks.all)
      if (plain.length >= 2 &&
          removeAccents(_compact(book.name)).startsWith(plain))
        book,
  ];
  return candidates.length == 1 ? candidates.single : null;
}

String _compact(String value) => value.toLowerCase().replaceAll(' ', '');

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ç': 'c', 'ñ': 'n',
};

/// Tira os acentos de um texto em minúsculas.
String removeAccents(String value) {
  final buffer = StringBuffer();
  for (final char in value.split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}
