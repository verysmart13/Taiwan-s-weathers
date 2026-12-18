import '../../domain/models.dart';
import '../../domain/taiwan_time.dart';
import 'json_values.dart';

/// Parses F-C0032-001 `records` for [county].
///
/// Elements are joined by their (startTime, endTime) range, never by array
/// position. A period missing an element keeps that field null. When the
/// county is absent the result is empty (another county is never borrowed).
List<ForecastPeriod> parseForecast(
  Map<String, dynamic> records, {
  required String county,
}) {
  final locations = requireList(records['location']);
  Map<String, dynamic>? location;
  for (final entry in locations) {
    final map = optionalMap(entry);
    if (map != null && text(map['locationName']) == county) {
      location = map;
      break;
    }
  }
  if (location == null) return const [];

  final builders = <(DateTime, DateTime), _PeriodBuilder>{};
  for (final rawElement in requireList(location['weatherElement'])) {
    final element = optionalMap(rawElement);
    if (element == null) continue;
    final name = text(element['elementName']);
    for (final rawTime in requireList(element['time'] ?? const <Object>[])) {
      final time = optionalMap(rawTime);
      if (time == null) continue;
      final start = parseCwaTime(time['startTime']);
      final end = parseCwaTime(time['endTime']);
      if (start == null || end == null || !start.isBefore(end)) continue;
      final value = optionalMap(time['parameter'])?['parameterName'];
      final builder = builders.putIfAbsent((
        start,
        end,
      ), () => _PeriodBuilder(start, end));
      switch (name) {
        case 'Wx':
          builder.weather = text(value);
        case 'CI':
          builder.comfort = text(value);
        case 'MinT':
          builder.minTemperature = number(value);
        case 'MaxT':
          builder.maxTemperature = number(value);
        case 'PoP':
          final pop = number(value);
          builder.pop = pop != null && pop >= 0 && pop <= 100
              ? pop.round()
              : null;
      }
    }
  }
  final periods = [for (final builder in builders.values) builder.build()]
    ..sort((a, b) {
      final byStart = a.start.compareTo(b.start);
      return byStart != 0 ? byStart : a.end.compareTo(b.end);
    });
  return periods;
}

/// Current and future periods (end after [now]).
List<ForecastPeriod> upcomingPeriods(
  List<ForecastPeriod> periods,
  DateTime now,
) => [
  for (final period in periods)
    if (period.end.isAfter(now)) period,
];

class _PeriodBuilder {
  _PeriodBuilder(this.start, this.end);

  final DateTime start;
  final DateTime end;
  String? weather;
  String? comfort;
  int? pop;
  double? minTemperature;
  double? maxTemperature;

  ForecastPeriod build() => ForecastPeriod(
    start: start,
    end: end,
    weather: weather,
    pop: pop,
    minTemperature: minTemperature,
    maxTemperature: maxTemperature,
    comfort: comfort,
  );
}
