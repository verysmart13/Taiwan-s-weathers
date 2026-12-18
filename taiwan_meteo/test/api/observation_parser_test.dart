import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/data/parsers/observation_parser.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import 'fixture_loader.dart';

Map<String, dynamic> _syntheticRecords(Map<String, Object?> elements) {
  final records = fixtureRecords('O-A0003-001');
  final station = (records['Station'] as List).first as Map;
  final weather = station['WeatherElement'] as Map;
  elements.forEach((key, value) {
    if (key == 'Precipitation') {
      weather['Now'] = {'Precipitation': value};
    } else {
      weather[key] = value;
    }
  });
  return records;
}

void main() {
  group('UT-06 observation parser', () {
    test('official snapshot: Keelung 466940 values and units', () {
      final stations = parseObservations(fixtureRecords('O-A0003-001'));
      expect(stations, hasLength(1));
      final keelung = stations.single;
      expect(keelung.stationId, '466940');
      expect(keelung.stationName, '基隆');
      expect(keelung.county, '基隆市');
      expect(keelung.obsTime, DateTime.utc(2026, 12, 18, 7, 20));
      expect(keelung.temperature, const Reading.value(24.2));
      expect(keelung.humidity, const Reading.value(83));
      expect(keelung.windSpeed, const Reading.value(3.5));
      expect(keelung.pressure, const Reading.value(1013.1));
      expect(keelung.precipitation, const Reading.value(5.0));
    });

    test('synthetic: JSON numbers, negative temperature, zero rain', () {
      final station = parseObservations(
        _syntheticRecords({
          'AirTemperature': -2.5,
          'RelativeHumidity': 83,
          'Precipitation': 0,
        }),
      ).single;
      expect(station.temperature, const Reading.value(-2.5));
      expect(station.humidity.value, 83, reason: 'no ×100 conversion');
      expect(station.precipitation, const Reading.value(0));
    });

    test('synthetic: RH -99 and 101 are missing; T and -98 are flags', () {
      for (final rh in ['-99', '101']) {
        expect(
          parseObservations(_syntheticRecords({'RelativeHumidity': rh}))
              .single
              .humidity,
          const Reading.missing(),
        );
      }
      expect(
        parseObservations(_syntheticRecords({'Precipitation': 'T'}))
            .single
            .precipitation,
        const Reading.trace(),
      );
      expect(
        parseObservations(_syntheticRecords({'Precipitation': '-98'}))
            .single
            .precipitation,
        const Reading.noRainSixHours(),
      );
      for (final rain in ['X', '-99', '-5', 'NaN']) {
        expect(
          parseObservations(_syntheticRecords({'Precipitation': rain}))
              .single
              .precipitation,
          const Reading.missing(),
          reason: rain,
        );
      }
      expect(
        parseObservations(_syntheticRecords({'AirTemperature': '-99'}))
            .single
            .temperature,
        const Reading.missing(),
      );
      expect(
        parseObservations(_syntheticRecords({'AirTemperature': 'X'}))
            .single
            .temperature,
        const Reading.missing(),
      );
    });

    test('synthetic: stations sorted by StationId; no id is skipped', () {
      final records = fixtureRecords('O-A0003-001');
      final base = (records['Station'] as List).first as Map<String, dynamic>;
      final second = fixtureRecords('O-A0003-001');
      final other = (second['Station'] as List).first as Map<String, dynamic>
        ..['StationId'] = 'C0A520';
      final third = fixtureRecords('O-A0003-001');
      final noId = (third['Station'] as List).first as Map<String, dynamic>
        ..remove('StationId');
      records['Station'] = [other, base, noId];
      expect(parseObservations(records).map((s) => s.stationId), [
        '466940',
        'C0A520',
      ]);
    });
  });
}
