import '../../domain/models.dart';
import '../../domain/taiwan_time.dart';
import 'json_values.dart';

/// Maximum number of daily values shown.
const int climateDayLimit = 7;

/// Parses C-B0024-001 `records` for the exact [stationId] (`StationID`).
///
/// Uses the official `daily` Mean/Maximum/Minimum (hourly values are never
/// averaged). Returns the most recent seven valid dates in ascending order,
/// or null when that station is absent.
ClimateSeries? parseClimate(
  Map<String, dynamic> records, {
  required String stationId,
}) {
  for (final raw in requireList(records['location'])) {
    final location = optionalMap(raw);
    final station = optionalMap(location?['station']);
    if (location == null || station == null) continue;
    if (text(station['StationID']) != stationId) continue;

    final statistics = optionalMap(location['stationObsStatistics']);
    final temperature = optionalMap(statistics?['AirTemperature']);
    final days = <ClimateDay>[];
    for (final rawDay in requireList(
      temperature?['daily'] ?? const <Object>[],
    )) {
      final day = optionalMap(rawDay);
      final date = text(day?['Date']);
      if (day == null || date == null || parseCwaDate(date) == null) continue;
      days.add(
        ClimateDay(
          date: date,
          mean: _reading(day['Mean']),
          maximum: _reading(day['Maximum']),
          minimum: _reading(day['Minimum']),
        ),
      );
    }
    days.sort((a, b) => a.date.compareTo(b.date));
    return ClimateSeries(
      stationId: stationId,
      stationName: text(station['StationName']) ?? stationId,
      days: days.length > climateDayLimit
          ? days.sublist(days.length - climateDayLimit)
          : days,
    );
  }
  return null;
}

Reading _reading(Object? raw) {
  final value = number(raw);
  if (value == null || value == -99) return const Reading.missing();
  return Reading.value(value);
}
