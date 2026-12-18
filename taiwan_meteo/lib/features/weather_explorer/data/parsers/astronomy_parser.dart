import '../../domain/models.dart';
import 'json_values.dart';

final RegExp _clock = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

/// Parses A-B0062-001 `records` for the exact [county] and [date]
/// (`yyyy-MM-dd`). Returns null when that date is not present; never falls
/// back to another year or county.
SunTimes? parseSunTimes(
  Map<String, dynamic> records, {
  required String county,
  required String date,
}) {
  final locations = requireMap(records['locations']);
  for (final raw in requireList(locations['location'])) {
    final location = optionalMap(raw);
    if (location == null || text(location['CountyName']) != county) continue;
    for (final rawTime in requireList(location['time'] ?? const <Object>[])) {
      final time = optionalMap(rawTime);
      if (time == null || text(time['Date']) != date) continue;
      final sunrise = text(time['SunRiseTime']);
      final sunset = text(time['SunSetTime']);
      if (sunrise == null ||
          sunset == null ||
          !_clock.hasMatch(sunrise) ||
          !_clock.hasMatch(sunset)) {
        return null;
      }
      return SunTimes(
        county: county,
        date: date,
        sunrise: sunrise,
        sunset: sunset,
      );
    }
  }
  return null;
}
