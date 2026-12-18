import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/data/parsers/climate_parser.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import 'fixture_loader.dart';

void main() {
  group('UT-09 climate parser', () {
    test('official snapshot: 466881 daily Mean 19.1 (not hourly average)', () {
      final series = parseClimate(
        fixtureRecords('C-B0024-001'),
        stationId: '466881',
      );
      expect(series, isNotNull);
      expect(series!.stationName, '新北');
      expect(series.days, hasLength(1));
      final day = series.days.single;
      expect(day.date, '2026-12-17');
      expect(day.mean, const Reading.value(19.1));
      expect(day.maximum, const Reading.value(21.1));
      expect(day.minimum, const Reading.value(18.1));
    });

    test('synthetic: reversed daily, X/0/-2.5, at most seven by date', () {
      final records = fixtureRecords('C-B0024-001');
      final location = (records['location'] as List).first as Map;
      final stats = location['stationObsStatistics'] as Map;
      final means = ['X', '0', '-2.5', '15.0', '16.0', '17.0', '18.0', '19.0'];
      stats['AirTemperature'] = {
        'daily': [
          for (var i = means.length - 1; i >= 0; i--)
            {'Date': '2026-12-${(10 + i).toString()}', 'Mean': means[i]},
        ],
      };
      final days = parseClimate(records, stationId: '466881')!.days;
      expect(days.map((d) => d.date), [
        '2026-12-11',
        '2026-12-12',
        '2026-12-13',
        '2026-12-14',
        '2026-12-15',
        '2026-12-16',
        '2026-12-17',
      ]);
      expect(days.first.mean, const Reading.value(0));
      expect(days[1].mean, const Reading.value(-2.5));

      stats['AirTemperature'] = {
        'daily': [
          {'Date': '2026-12-16', 'Mean': 'X'},
          {'Date': '2026-12-17', 'Mean': ''},
        ],
      };
      expect(
        parseClimate(records, stationId: '466881')!.days.map((d) => d.mean),
        everyElement(const Reading.missing()),
      );
    });

    test('synthetic: another station id is not borrowed', () {
      expect(
        parseClimate(fixtureRecords('C-B0024-001'), stationId: '466920'),
        isNull,
      );
    });
  });
}
