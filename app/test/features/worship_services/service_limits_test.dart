import 'package:blastano/features/worship_services/domain/calendar_date.dart';
import 'package:blastano/features/worship_services/domain/service_exceptions.dart';
import 'package:blastano/features/worship_services/domain/service_item.dart';
import 'package:blastano/features/worship_services/domain/service_limits.dart';
import 'package:blastano/features/worship_services/domain/worship_service.dart';
import 'package:blastano/shared/bible/passage_ref.dart';
import 'package:blastano/shared/music/chord.dart';
import 'package:flutter_test/flutter_test.dart';

import 'service_test_data.dart';

void main() {
  ServiceDetails details({
    String title = 'Culto',
    CalendarDate date = const CalendarDate(2027, 3, 7),
    int startMinutes = 540,
  }) => ServiceDetails(title: title, date: date, startMinutes: startMinutes);

  group('culto', () {
    test('nome de 1 a 80 caracteres, sem os espaços das pontas', () {
      expect(validateDetails(details(title: '  Culto ')).title, 'Culto');
      expect(validateDetails(details(title: ' ${'a' * 80} ')).title, 'a' * 80);
      expect(
        () => validateDetails(details(title: 'a' * 81)),
        refuses(ServiceField.title),
      );
      expect(
        () => validateDetails(details(title: '   ')),
        refuses(ServiceField.title),
      );
    });

    test('conta caracteres visíveis, como o campo de texto', () {
      expect(
        validateDetails(details(title: '👨‍👩‍👧' * 80)).title,
        '👨‍👩‍👧' * 80,
      );
      expect(
        () => validateDetails(details(title: '👨‍👩‍👧' * 81)),
        refuses(ServiceField.title),
      );
    });

    test('data real, de 2000 a 2100', () {
      for (final date in const [
        CalendarDate(2000, 1, 1),
        CalendarDate(2028, 2, 29),
        CalendarDate(2100, 12, 31),
      ]) {
        expect(validateDetails(details(date: date)).date, date);
      }
      for (final date in const [
        CalendarDate(1999, 12, 31),
        CalendarDate(2101, 1, 1),
        CalendarDate(2027, 2, 29),
      ]) {
        expect(
          () => validateDetails(details(date: date)),
          refuses(ServiceField.date),
          reason: '$date',
        );
      }
    });

    test('hora de 0 a 1439 minutos', () {
      expect(validateDetails(details(startMinutes: 0)).startMinutes, 0);
      expect(validateDetails(details(startMinutes: 1439)).startMinutes, 1439);
      for (final minutes in [-1, 1440]) {
        expect(
          () => validateDetails(details(startMinutes: minutes)),
          refuses(ServiceField.startTime),
        );
      }
    });
  });

  group('aviso', () {
    test('título de 1 a 120 e texto até 2.000', () {
      final notice = validateContent(
        NoticeContent(title: ' ${'a' * 120} ', text: ' ${'b' * 2000} '),
      ) as NoticeContent;
      expect(notice.title, 'a' * 120);
      expect(notice.text, 'b' * 2000);

      for (final title in ['', '  ', 'a' * 121]) {
        expect(
          () => validateContent(NoticeContent(title: title)),
          refuses(ServiceField.noticeTitle),
        );
      }
      expect(
        () => validateContent(NoticeContent(title: 'a', text: 'b' * 2001)),
        refuses(ServiceField.noticeText),
      );
    });
  });

  group('pregação', () {
    test('tudo é opcional', () {
      final sermon = validateContent(const SermonContent()) as SermonContent;
      expect(sermon.theme, isEmpty);
      expect(sermon.preacher, isEmpty);
      expect(sermon.passage, isNull);
    });

    test('tema até 120, pregador até 80 e texto-base válido', () {
      final sermon = validateContent(
        SermonContent(theme: ' ${'a' * 120}', preacher: '${'b' * 80} '),
      ) as SermonContent;
      expect(sermon.theme, 'a' * 120);
      expect(sermon.preacher, 'b' * 80);

      expect(
        () => validateContent(SermonContent(theme: 'a' * 121)),
        refuses(ServiceField.sermonTheme),
      );
      expect(
        () => validateContent(SermonContent(preacher: 'b' * 81)),
        refuses(ServiceField.sermonPreacher),
      );
      expect(
        () => validateContent(
          const SermonContent(passage: PassageRef.chapter(43, 22)),
        ),
        refuses(ServiceField.passage),
      );
    });
  });

  test('leitura só com referência válida', () {
    expect(
      () => validateContent(
        const ReadingContent(PassageRef.verses(43, 3, 18, 16)),
      ),
      refuses(ServiceField.passage),
    );
  });

  group('música', () {
    SongContent song({
      String songId = songA,
      String title = 'Semente',
      MusicalKey? key,
    }) => SongContent(songId: songId, title: title, key: key);

    test('o id é um UUID', () {
      for (final id in ['', '7', songA.toUpperCase(), '$songA ']) {
        expect(
          () => validateContent(song(songId: id)),
          refuses(ServiceField.songId),
          reason: id,
        );
      }
    });

    test('aceita os 24 tons, e só eles', () {
      expect(MusicalKey.all, hasLength(24));
      for (final key in MusicalKey.all) {
        expect((validateContent(song(key: key)) as SongContent).key, key);
      }
      expect(
        () => validateContent(song(key: const MusicalKey(12))),
        refuses(ServiceField.songKey),
      );
    });

    test('título longo é cortado em 200, sem partir um caractere', () {
      String cut(String title) =>
          (validateContent(song(title: title)) as SongContent).title;
      expect(cut(' Semente '), 'Semente');
      expect(cut('a' * 201), 'a' * 200);
      expect(cut('👨‍👩‍👧' * 201), '👨‍👩‍👧' * 200);
    });
  });

  test('tipo desconhecido não é gravado', () {
    expect(
      () => validateContent(const InvalidContent('outro')),
      refuses(ServiceField.itemType),
    );
  });
}
