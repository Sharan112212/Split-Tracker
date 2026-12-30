/// Date formatting helpers using local calendar dates (no timezone drift).
abstract final class DateFormatters {
  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// Normalizes a [DateTime] to midnight local date.
  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Stable sortable calendar key: `YYYY-MM-DD`.
  static String dayKey(DateTime dt) {
    final d = dateOnly(dt);
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  /// Parses a `YYYY-MM-DD` key back to a local midnight [DateTime].
  static DateTime parseDayKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// e.g. `12 Dec 2026`.
  static String shortDateWithYear(DateTime dt) =>
      '${dt.day} ${_months[dt.month - 1]} ${dt.year}';

  /// e.g. `Sat, 13 Dec`.
  static String dayHeader(DateTime dt) =>
      '${_weekdays[dt.weekday - 1]}, ${dt.day} ${_months[dt.month - 1]}';

  /// e.g. `Sat, 13 Dec 2026`.
  static String fullDayDate(DateTime dt) =>
      '${_weekdays[dt.weekday - 1]}, ${dt.day} ${_months[dt.month - 1]} ${dt.year}';

  /// e.g. `12 – 16 Dec 2026` or `28 Dec 2026 – 2 Jan 2027`.
  static String tripRange(DateTime start, DateTime end, {bool showYear = true}) {
    final s = dateOnly(start);
    final e = dateOnly(end);
    if (s == e) {
      return showYear
          ? shortDateWithYear(s)
          : '${s.day} ${_months[s.month - 1]}';
    }
    if (s.year == e.year && s.month == e.month) {
      final suffix = showYear ? ' ${e.year}' : '';
      return '${s.day} – ${e.day} ${_months[e.month - 1]}$suffix';
    }
    if (s.year == e.year) {
      final suffix = showYear ? ' ${e.year}' : '';
      return '${s.day} ${_months[s.month - 1]} – ${e.day} ${_months[e.month - 1]}$suffix';
    }
    return '${shortDateWithYear(s)} – ${shortDateWithYear(e)}';
  }
}
