import '../../domain/models.dart';
import '../../domain/taiwan_time.dart';
import 'json_values.dart';

/// Parses O-A0003-001 `records` into stations sorted by `StationId`.
///
/// Uses `StationId` (not StationID). `-99`/X are missing; precipitation keeps
/// T (trace) and -98 (no rain for six hours) as flags; humidity must be
/// 0–100; valid negative temperatures are kept.
List<StationObservation> parseObservations(Map<String, dynamic> records) {
  final stations = <StationObservation>[];
  for (final raw in requireList(records['Station'])) {
    final station = optionalMap(raw);
    if (station == null) continue;
    final id = text(station['StationId']);
    if (id == null) continue;
    final geo = optionalMap(station['GeoInfo']) ?? const {};
    final elements = optionalMap(station['WeatherElement']) ?? const {};
    final weather = text(elements['Weather']);
    stations.add(
      StationObservation(
        stationId: id,
        stationName: text(station['StationName']) ?? id,
        county: text(geo['CountyName']) ?? '',
        town: text(geo['TownName']) ?? '',
        obsTime: parseCwaTime(optionalMap(station['ObsTime'])?['DateTime']),
        weather: weather == null || weather == 'X' || weather == '-99'
            ? null
            : weather,
        temperature: _temperature(elements['AirTemperature']),
        humidity: _percent(elements['RelativeHumidity']),
        windSpeed: _nonNegative(elements['WindSpeed']),
        pressure: _positive(elements['AirPressure']),
        precipitation: _precipitation(
          optionalMap(elements['Now'])?['Precipitation'],
        ),
      ),
    );
  }
  stations.sort((a, b) => a.stationId.compareTo(b.stationId));
  return stations;
}

Reading _temperature(Object? raw) {
  final value = number(raw);
  if (value == null || value == -99) return const Reading.missing();
  return Reading.value(value);
}

Reading _percent(Object? raw) {
  final value = number(raw);
  if (value == null || value < 0 || value > 100) return const Reading.missing();
  return Reading.value(value);
}

Reading _nonNegative(Object? raw) {
  final value = number(raw);
  if (value == null || value < 0) return const Reading.missing();
  return Reading.value(value);
}

Reading _positive(Object? raw) {
  final value = number(raw);
  if (value == null || value <= 0) return const Reading.missing();
  return Reading.value(value);
}

Reading _precipitation(Object? raw) {
  if (raw is String && raw.trim().toUpperCase() == 'T') {
    return const Reading.trace();
  }
  final value = number(raw);
  if (value == -98) return const Reading.noRainSixHours();
  if (value == null || value < 0) return const Reading.missing();
  return Reading.value(value);
}
