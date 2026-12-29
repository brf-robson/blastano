import 'package:drift/drift.dart';

import '../../../shared/bible/passage_ref.dart';
import '../../../shared/music/chord.dart';
import '../domain/service_item.dart';
import 'services_database.dart';

/// Valores da coluna `type`.
abstract final class ServiceItemTypes {
  static const song = 'song';
  static const reading = 'reading';
  static const notice = 'notice';
  static const sermon = 'sermon';
}

/// Colunas de um conteúdo já validado.
///
/// Preenche todas as colunas de conteúdo, para nada sobrar do anterior.
ServiceItemsCompanion encodeContent(ServiceItemContent content) =>
    switch (content) {
      SongContent(:final songId, :final title, :final key) => _columns(
        ServiceItemTypes.song,
        title: title,
        songId: songId,
        songKey: key?.name,
      ),
      ReadingContent(:final passage) => _columns(
        ServiceItemTypes.reading,
        passage: passage,
      ),
      NoticeContent(:final title, :final text) => _columns(
        ServiceItemTypes.notice,
        title: title,
        details: text,
      ),
      SermonContent(:final theme, :final preacher, :final passage) => _columns(
        ServiceItemTypes.sermon,
        title: theme,
        details: preacher,
        passage: passage,
      ),
      InvalidContent() => throw ArgumentError.value(content, 'content'),
    };

ServiceItemsCompanion _columns(
  String type, {
  String title = '',
  String details = '',
  String? songId,
  String? songKey,
  PassageRef? passage,
}) => ServiceItemsCompanion(
  type: Value(type),
  title: Value(title),
  details: Value(details),
  songId: Value(songId),
  songKey: Value(songKey),
  book: Value(passage?.book),
  chapter: Value(passage?.chapter),
  verseStart: Value(passage?.verseStart),
  verseEnd: Value(passage?.verseEnd),
);

/// Lê uma linha. O que não dá para entender vira [InvalidContent], para um
/// item estranho não derrubar o roteiro inteiro.
ServiceItemContent decodeContent(ServiceItemRow row) {
  final invalid = InvalidContent(row.type);
  switch (row.type) {
    case ServiceItemTypes.song:
      final songId = row.songId;
      final key = MusicalKey.tryParse(row.songKey);
      if (songId == null || (row.songKey != null && key == null)) {
        return invalid;
      }
      return SongContent(songId: songId, title: row.title, key: key);
    case ServiceItemTypes.reading:
      final passage = _passage(row);
      return passage == null ? invalid : ReadingContent(passage);
    case ServiceItemTypes.notice:
      return NoticeContent(title: row.title, text: row.details);
    case ServiceItemTypes.sermon:
      final passage = _passage(row);
      final hasColumns = [
        row.book,
        row.chapter,
        row.verseStart,
        row.verseEnd,
      ].any((value) => value != null);
      if (passage == null && hasColumns) return invalid;
      return SermonContent(
        theme: row.title,
        preacher: row.details,
        passage: passage,
      );
    default:
      return invalid;
  }
}

/// A passagem gravada, ou `null` se falta ou não é válida.
PassageRef? _passage(ServiceItemRow row) {
  final book = row.book;
  final chapter = row.chapter;
  if (book == null || chapter == null) return null;
  final passage = PassageRef.raw(book, chapter, row.verseStart, row.verseEnd);
  return passage.isValid ? passage : null;
}
