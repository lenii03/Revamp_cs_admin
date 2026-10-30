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
}
