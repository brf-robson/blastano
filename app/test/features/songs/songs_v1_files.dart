// Bancos v1 difíceis, com dados inventados, e comparação campo a campo.
import 'dart:io';
import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

/// Texto do sqlite_master de um banco criado pela versão 1 do app.
const v1Schema = [
  'CREATE TABLE "songs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      '"title" TEXT NOT NULL, "artist" TEXT NOT NULL DEFAULT \'\', '
      '"original_key" TEXT NULL, "bpm" INTEGER NULL, "search_key" TEXT NOT NULL, '
      '"sort_key" TEXT NOT NULL, "created_at" INTEGER NOT NULL, '
      '"updated_at" INTEGER NOT NULL);',
  'CREATE TABLE "song_sections" ("song_id" INTEGER NOT NULL REFERENCES songs '
      '(id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "type" TEXT NOT '
      'NULL, "content" TEXT NOT NULL, PRIMARY KEY ("song_id", "position"));',
];

final hard = <String>[
  'Coração São João Àéîõü ÇÑ',
  'Emoji 🎸👨‍👩‍👧‍👦🇧🇷 fim',
  'NFC é ã',
  'NFD e\u0301 a\u0303',
  'NUL\u0000no meio\u0000',
  '\u0000',
  'CRLF\r\nlinha\r\n\r\nLF\nCR\r',
  "aspas ' \" ` ; -- /* */ DROP TABLE songs;",
  r'% _ \ $ {x} ?1 :a @b',
  '\uFEFFBOM \u200B zero \u202E rtl עברית العربية 漢字',
  '   espaços \t ',
  '',
  '123',
  '1e5',
  '0x10',
  '[G]Lança a [D/F#]semente',
];

void createV1(String path, int n, {int seed = 1, int letter = 1200}) {
  final r = Random(seed);
  final db = sqlite3.open(path);
  for (final q in v1Schema) {
    db.execute(q);
  }
  db.execute('PRAGMA user_version = 1');
  db.execute('BEGIN');
  final song = db.prepare('INSERT INTO songs VALUES (?,?,?,?,?,?,?,?,?)');
  final sec = db.prepare('INSERT INTO song_sections VALUES (?,?,?,?)');
  var id = 0;
  for (var i = 0; i < n; i++) {
    id += 1 + r.nextInt(7); // buracos
    if (i == n - 2) id = 9007199254740993; // acima de 2^53
    if (i == n - 1) id = 9223372036854775807; // máximo do SQLite
    final t = hard[i % hard.length];
    song.execute([
      id, '$t #$i', hard[(i * 7) % hard.length],
      [null, 'G', 'F#m', 'Bb', ''][i % 5], [null, 20, 300, 0, -1][i % 5],
      'busca $t $i', '$t$i', //
      1700000000 + i, i % 9 == 0 ? 0 : 1700000500 - i,
    ]);
    // De 0 a 7 blocos; posições com buraco, negativas e fora de ordem.
    final count = i % 8;
    final positions = [for (var p = 0; p < count; p++) p * (i % 3 + 1) - i % 2]
      ..shuffle(r);
    for (final p in positions) {
      final base = '${hard[(i + p).abs() % hard.length]} s$i p$p ';
      sec.execute([
        id,
        p,
        ['verse', 'chorus', 'intro', 'desconhecido', ''][(p % 5).abs()],
        i % 6 == 0 && p == 0
            ? ''
            : base * (1 + r.nextInt(letter ~/ base.length + 1)),
      ]);
    }
  }
  if (n > 20) {
    // Uma letra de 5 MB.
    sec.execute([1 << 40, 0, 'verse', 'x']);
    db.execute(
      "INSERT INTO songs VALUES (${1 << 40}, 'Letra enorme', '', NULL, NULL,"
      "'e','e',1,1)",
    );
    if (letter > 1000) {
      db.execute('UPDATE song_sections SET content=? WHERE song_id=?', [
        'á🎵\r\n' * 500000,
        1 << 40,
      ]);
    }
  }
  db.execute('COMMIT');
  song.close();
  sec.close();
  db.close();
}

/// Conteúdo de um banco v1 ou v2 sem os ids: cada música com todos os campos
/// (tipo e bytes) e seus blocos na ordem, com a posição. Falha se houver
/// bloco sem música.
class Dump {
  Dump(this.version, this.songs, this.ids);
  final int version;
  final List<String> songs;
  final List<Object?> ids;

  static Dump of(String path) {
    final db = sqlite3.open(path);
    try {
      return from(db);
    } finally {
      db.close();
    }
  }

  static Dump from(Database db) {
    if (db.select('PRAGMA integrity_check').single.values.single != 'ok') {
      throw StateError('integrity_check');
    }
    if (db.select('PRAGMA foreign_key_check').isNotEmpty) {
      throw StateError('foreign_key_check');
    }
    String c(String x) => "typeof($x)||':'||hex(CAST($x AS BLOB))";
    final secs = <Object?, List<String>>{};
    for (final row in db.select(
      'SELECT song_id, position, ${c('type')}, ${c('content')} '
      'FROM song_sections ORDER BY song_id, position',
    )) {
      (secs[row.columnAt(0)] ??= []).add(row.values.skip(1).join('|'));
    }
    final out = <String>[];
    final ids = <Object?>[];
    for (final row in db.select(
      'SELECT id, ${['title', 'artist', 'original_key', 'bpm', 'search_key', 'sort_key', 'created_at', 'updated_at'].map((x) => "ifnull(${c(x)},'null')").join(',')} FROM songs',
    )) {
      ids.add(row.columnAt(0));
      out.add(
        '${row.values.skip(1).join('|')}\n${(secs.remove(row.columnAt(0)) ?? []).join('\n')}',
      );
    }
    if (secs.isNotEmpty) throw StateError('blocos órfãos: ${secs.keys}');
    out.sort();
    return Dump(
      db.select('PRAGMA user_version').single.columnAt(0) as int,
      out,
      ids,
    );
  }

  /// null se igual a [o]; senão, a diferença.
  String? diff(Dump o) {
    if (songs.length != o.songs.length) {
      return 'quantidade ${songs.length} x ${o.songs.length}';
    }
    for (var i = 0; i < songs.length; i++) {
      if (songs[i] != o.songs[i]) return 'música $i difere';
    }
    return null;
  }
}

final uuidRe = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

/// Problemas de ids na v2.
String? idProblem(Dump d) {
  if (d.ids.toSet().length != d.ids.length) return 'id repetido';
  if (d.ids.any((i) => i is! String || !uuidRe.hasMatch(i))) return 'id ruim';
  return null;
}

List<String> names(Directory d) => [
  for (final f in d.listSync())
    f.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
]..sort();
