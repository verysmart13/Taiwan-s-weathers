/// Time helpers for CWA data.
///
/// CWA timestamps without an offset are Taiwan local time (UTC+8). Values with
/// an offset are converted to a UTC instant. Display always uses UTC+8 and
/// never the device's local zone.
library;

const Duration taiwanOffset = Duration(hours: 8);

final RegExp _cwaTimePattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})(?::(\d{2}))?'
  r'(Z|[+-]\d{2}:?\d{2})?$',
);

/// Parses a CWA timestamp into a UTC instant, or returns `null` when invalid.
DateTime? parseCwaTime(Object? raw) {
  if (raw is! String) return null;
  final match = _cwaTimePattern.firstMatch(raw.trim());
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = int.parse(match.group(6) ?? '0');
  if (month < 1 || month > 12 || hour > 23 || minute > 59 || second > 59) {
    return null;
  }
  final wall = DateTime.utc(year, month, day, hour, minute, second);
  if (wall.day != day || wall.month != month) return null;
  final zone = match.group(7);
  final Duration offset;
  if (zone == null) {
    offset = taiwanOffset;
  } else if (zone == 'Z') {
    offset = Duration.zero;
  } else {
    final digits = zone.substring(1).replaceAll(':', '');
    final hours = int.parse(digits.substring(0, 2));
    final minutes = int.parse(digits.substring(2, 4));
    if (hours > 14 || minutes > 59) return null;
    final magnitude = Duration(hours: hours, minutes: minutes);
    offset = zone.startsWith('-') ? -magnitude : magnitude;
  }
  return wall.subtract(offset);
}

/// Parses a `yyyy-MM-dd` date string; returns `null` when invalid.
DateTime? parseCwaDate(Object? raw) {
  if (raw is! String) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw.trim());
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime.utc(year, month, day);
  if (date.month != month || date.day != day) return null;
  return date;
}

/// Wall-clock fields of [instant] in Taiwan (returned as a UTC DateTime whose
/// fields equal the Taiwan wall clock).
DateTime taiwanWallClock(DateTime instant) => instant.toUtc().add(taiwanOffset);

String _two(int value) => value.toString().padLeft(2, '0');

/// `HH:mm` in UTC+8.
String formatTaiwanTime(DateTime instant) {
  final wall = taiwanWallClock(instant);
  return '${_two(wall.hour)}:${_two(wall.minute)}';
}

/// `MM/dd HH:mm` in UTC+8.
String formatTaiwanDateTime(DateTime instant) {
  final wall = taiwanWallClock(instant);
  return '${_two(wall.month)}/${_two(wall.day)} ${formatTaiwanTime(instant)}';
}

/// `MM/dd HH:mm–MM/dd HH:mm` in UTC+8; dates are never omitted.
String formatTaiwanRange(DateTime start, DateTime end) =>
    '${formatTaiwanDateTime(start)}–${formatTaiwanDateTime(end)}';

/// `yyyy/MM/dd HH:mm` in UTC+8.
String formatTaiwanFullDateTime(DateTime instant) {
  final wall = taiwanWallClock(instant);
  return '${wall.year}/${formatTaiwanDateTime(instant)}';
}

/// `yyyy-MM-dd` of [instant] in UTC+8.
String taiwanDateString(DateTime instant) {
  final wall = taiwanWallClock(instant);
  return '${wall.year}-${_two(wall.month)}-${_two(wall.day)}';
}

/// `yyyy 年 M 月 d 日` of [instant] in UTC+8.
String formatTaiwanLongDate(DateTime instant) {
  final wall = taiwanWallClock(instant);
  return '${wall.year} 年 ${wall.month} 月 ${wall.day} 日';
}

/// `M/d` for a `yyyy-MM-dd` date string, or the raw text if it is invalid.
String formatShortDate(String date) {
  final parsed = parseCwaDate(date);
  if (parsed == null) return date;
  return '${parsed.month}/${parsed.day}';
}
