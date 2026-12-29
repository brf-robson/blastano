import 'package:characters/characters.dart';

import '../../../shared/bible/passage_ref.dart';
import '../../../shared/music/chord.dart';
import 'service_exceptions.dart';
import 'service_item.dart';
import 'worship_service.dart';

/// Limites do roteiro.
///
/// Os textos são contados sem os espaços das pontas e por caractere visível,
/// como faz o `maxLength` dos campos: um emoji conta 1.
abstract final class ServiceLimits {
  static const title = 80;
  static const minYear = 2000;
  static const maxYear = 2100;
  static const minutesPerDay = 24 * 60;
  static const items = 100;
  static const noticeTitle = 120;
  static const noticeText = 2000;
  static const sermonTheme = 120;
  static const sermonPreacher = 80;

  /// O título copiado da música é cortado aqui, e não recusado: o cadastro
  /// de músicas não tem limite de título.
  static const songTitle = 200;
}

/// Confere os dados do culto e devolve com o nome aparado.
///
/// Lança [InvalidServiceFieldException] no primeiro campo com problema.
ServiceDetails validateDetails(ServiceDetails details) {
  final date = details.date;
  _check(
    date.exists &&
        date.year >= ServiceLimits.minYear &&
        date.year <= ServiceLimits.maxYear,
    ServiceField.date,
  );
  _check(
    details.startMinutes >= 0 &&
        details.startMinutes < ServiceLimits.minutesPerDay,
    ServiceField.startTime,
  );
  return ServiceDetails(
    title: _text(
      details.title,
      ServiceField.title,
      max: ServiceLimits.title,
      required: true,
    ),
    date: date,
    startMinutes: details.startMinutes,
  );
}

/// Confere o conteúdo de um item e devolve com os textos aparados.
///
/// Lança [InvalidServiceFieldException] no primeiro campo com problema.
ServiceItemContent validateContent(ServiceItemContent content) {
  switch (content) {
    case SongContent(:final songId, :final title, :final key):
      validateSongId(songId);
      _check(key == null || MusicalKey.all.contains(key), ServiceField.songKey);
      return SongContent(songId: songId, title: cutSongTitle(title), key: key);
    case ReadingContent(:final passage):
      _checkPassage(passage);
      return content;
    case NoticeContent(:final title, :final text):
      return NoticeContent(
        title: _text(
          title,
          ServiceField.noticeTitle,
          max: ServiceLimits.noticeTitle,
          required: true,
        ),
        text: _text(
          text,
          ServiceField.noticeText,
          max: ServiceLimits.noticeText,
        ),
      );
    case SermonContent(:final theme, :final preacher, :final passage):
      if (passage != null) _checkPassage(passage);
      return SermonContent(
        theme: _text(
          theme,
          ServiceField.sermonTheme,
          max: ServiceLimits.sermonTheme,
        ),
        preacher: _text(
          preacher,
          ServiceField.sermonPreacher,
          max: ServiceLimits.sermonPreacher,
        ),
        passage: passage,
      );
    case InvalidContent():
      throw const InvalidServiceFieldException(ServiceField.itemType);
  }
}

/// Confere se [songId] é um UUID em minúsculas, como o repertório grava.
void validateSongId(String songId) =>
    _check(_uuidPattern.hasMatch(songId), ServiceField.songId);

/// Título de música pronto para copiar no item.
String cutSongTitle(String title) =>
    title.trim().characters.take(ServiceLimits.songTitle).string.trimRight();

final _uuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

void _checkPassage(PassageRef passage) =>
    _check(passage.isValid, ServiceField.passage);

String _text(
  String value,
  ServiceField field, {
  required int max,
  bool required = false,
}) {
  final text = value.trim();
  _check(text.characters.length <= max, field);
  _check(!required || text.isNotEmpty, field);
  return text;
}

void _check(bool valid, ServiceField field) {
  if (!valid) throw InvalidServiceFieldException(field);
}
