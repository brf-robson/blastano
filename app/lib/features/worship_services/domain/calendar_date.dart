/// Um dia do calendário, sem hora nem fuso.
///
/// A data do culto é a do local onde ele acontece: guardada como instante,
/// mudaria de dia com o fuso do aparelho.
class CalendarDate implements Comparable<CalendarDate> {
  const CalendarDate(this.year, this.month, this.day);

  /// O dia de [dateTime] no fuso em que ele está.
  CalendarDate.of(DateTime dateTime)
    : this(dateTime.year, dateTime.month, dateTime.day);

  /// Lê `AAAA-MM-DD`; `null` se o texto não for uma data que existe.
  static CalendarDate? tryParse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) return null;
    final date = CalendarDate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
    return date.exists ? date : null;
  }

  static final _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  /// Falso para dias como 30 de fevereiro.
  bool get exists {
    final date = DateTime.utc(year, month, day);
    return date.year == year && date.month == month && date.day == day;
  }

  /// `AAAA-MM-DD`: a ordem do texto é a ordem das datas.
  String get iso =>
      '${'$year'.padLeft(4, '0')}-${'$month'.padLeft(2, '0')}-'
      '${'$day'.padLeft(2, '0')}';

  @override
  int compareTo(CalendarDate other) => iso.compareTo(other.iso);

  @override
  bool operator ==(Object other) =>
      other is CalendarDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => iso;
}
