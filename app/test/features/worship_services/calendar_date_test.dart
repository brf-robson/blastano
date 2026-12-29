import 'package:blastano/features/worship_services/domain/calendar_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lê e escreve AAAA-MM-DD', () {
    expect(CalendarDate.tryParse('2027-03-07'), const CalendarDate(2027, 3, 7));
    expect(const CalendarDate(2027, 3, 7).iso, '2027-03-07');
  });

  test('recusa texto que não é data e dia que não existe', () {
    for (final text in ['', '2027-3-7', '07/03/2027', '2027-03-07T10:00']) {
      expect(CalendarDate.tryParse(text), isNull, reason: text);
    }
    expect(CalendarDate.tryParse('2027-02-29'), isNull);
    expect(CalendarDate.tryParse('2027-13-01'), isNull);
    expect(CalendarDate.tryParse('2028-02-29'), isNotNull);
  });

  test('usa o dia local do instante, sem converter o fuso', () {
    expect(
      CalendarDate.of(DateTime(2027, 3, 7, 23, 59)),
      const CalendarDate(2027, 3, 7),
    );
    expect(
      CalendarDate.of(DateTime.utc(2027, 3, 7)),
      const CalendarDate(2027, 3, 7),
    );
  });

  test('ordena por data', () {
    final dates = [
      const CalendarDate(2027, 10, 1),
      const CalendarDate(2027, 9, 30),
      const CalendarDate(2026, 12, 31),
    ]..sort();
    expect(dates.map((d) => d.iso), ['2026-12-31', '2027-09-30', '2027-10-01']);
  });
}
