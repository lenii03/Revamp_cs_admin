class AppDateFormatter {
  AppDateFormatter._();

  /// `dd-MM-yyyy HH:mm:ss` in local time, like the old CS Admin log table.
  static String toDayMonthYearTime(String raw) {
    final value = raw.trim();
    if (value.isEmpty || value == '-') return '-';
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;

    final local = parsed.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(local.day)}-${two(local.month)}-${local.year} '
        '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }

  /// `dd-MM-yyyy` in local time, like the old online user table.
  static String toDayMonthYear(String raw) {
    final value = raw.trim();
    if (value.isEmpty || value == '-') return '-';
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;

    final local = parsed.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(local.day)}-${two(local.month)}-${local.year}';
  }

  /// `dd-MM-yy HH:mm` in local time, like the old linked account tables.
  static String toDayMonthShortYearMinute(String raw) {
    final local = tryParseLocal(raw);
    if (local == null) return raw.trim().isEmpty ? '-' : raw.trim();
    final year = _two(local.year % 100);
    return '${_two(local.day)}-${_two(local.month)}-$year '
        '${_two(local.hour)}:${_two(local.minute)}';
  }

  /// `dd-MM-yyyy` in local time, or `N/A` for 0, like the old email queue.
  static String millisToDayMonthYear(int millis) {
    if (millis == 0) return 'N/A';
    final date = DateTime.fromMillisecondsSinceEpoch(millis);
    return '${_two(date.day)}-${_two(date.month)}-${date.year}';
  }

  /// Parses an API date to local time; null when empty or invalid.
  static DateTime? tryParseLocal(String raw) {
    final value = raw.trim();
    if (value.isEmpty || value == '-') return null;
    return DateTime.tryParse(value)?.toLocal();
  }

  static String _two(int number) => number.toString().padLeft(2, '0');

  /// `dd/MM/yyyy`, the old date picker display format.
  static String toPickerText(DateTime date) =>
      '${_two(date.day)}/${_two(date.month)}/${date.year}';

  /// `yyyy-MM-dd`, the old BirthDate payload format.
  static String toApiDate(DateTime date) =>
      '${date.year}-${_two(date.month)}-${_two(date.day)}';

  /// `yyyy-MM-dd HH:mm:ss`, the old AccountExpired payload format.
  static String toApiDateTime(DateTime date) =>
      '${toApiDate(date)} '
      '${_two(date.hour)}:${_two(date.minute)}:${_two(date.second)}';
}
