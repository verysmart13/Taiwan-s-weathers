import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/data/parsers/forecast_parser.dart';

import 'fixture_loader.dart';

List<String> _summary(Iterable periods) => [
  for (final p in periods)
    '${p.minTemperature?.round()}-${p.maxTemperature?.round()}/${p.pop}',
];

void main() {
  group('UT-05 forecast parser', () {
    test('official snapshot joins Wx/PoP/MinT/MaxT by start/end', () {
      final periods = parseForecast(
        fixtureRecords('F-C0032-001'),
        county: '嘉義縣',
      );
      expect(_summary(periods), ['23-28/0', '20-23/20', '20-27/30']);
      expect(periods.first.start, DateTime.utc(2026, 12, 18, 4));
      expect(periods.first.end, DateTime.utc(2026, 12, 18, 10));
      expect(
        periods.first.end.difference(periods.first.start),
        const Duration(hours: 6),
      );
      expect(periods.first.weather, '晴時多雲');
      expect(periods.last.weather, '多雲短暫陣雨');
      expect(periods.first.comfort, '舒適');
    });

    test('synthetic: element and time order reversed does not change join', () {
      final records = fixtureRecords('F-C0032-001');
      final location = (records['location'] as List).first as Map;
      final elements = (location['weatherElement'] as List).reversed.toList();
      for (final element in elements) {
        (element as Map)['time'] = (element['time'] as List).reversed.toList();
      }
      location['weatherElement'] = elements;
      expect(_summary(parseForecast(records, county: '嘉義縣')), [
        '23-28/0',
        '20-23/20',
        '20-27/30',
      ]);
    });

    test('synthetic: a missing PoP period stays null, not borrowed', () {
      final records = fixtureRecords('F-C0032-001');
      final location = (records['location'] as List).first as Map;
      final pop = (location['weatherElement'] as List).firstWhere(
        (e) => (e as Map)['elementName'] == 'PoP',
      ) as Map;
      (pop['time'] as List).removeAt(1);
      expect(_summary(parseForecast(records, county: '嘉義縣')), [
        '23-28/0',
        '20-23/null',
        '20-27/30',
      ]);
    });

    test('synthetic: other county listed first; absent county is empty', () {
      final records = fixtureRecords('F-C0032-001');
      final chiayi = (records['location'] as List).first as Map;
      final other = fixtureRecords('F-C0032-001');
      final taipei = (other['location'] as List).first as Map
        ..['locationName'] = '臺北市';
      final maxT = (taipei['weatherElement'] as List).firstWhere(
        (e) => (e as Map)['elementName'] == 'MaxT',
      ) as Map;
      ((maxT['time'] as List).first as Map)['parameter'] = {
        'parameterName': '99',
      };
      records['location'] = [taipei, chiayi];
      expect(_summary(parseForecast(records, county: '嘉義縣')), [
        '23-28/0',
        '20-23/20',
        '20-27/30',
      ]);
      expect(parseForecast(records, county: '花蓮縣'), isEmpty);
    });

    test('synthetic: PoP outside 0-100 is missing, not clamped', () {
      final records = fixtureRecords('F-C0032-001');
      final location = (records['location'] as List).first as Map;
      final pop = (location['weatherElement'] as List).firstWhere(
        (e) => (e as Map)['elementName'] == 'PoP',
      ) as Map;
      ((pop['time'] as List).first as Map)['parameter'] = {
        'parameterName': '130',
      };
      expect(parseForecast(records, county: '嘉義縣').first.pop, isNull);
    });
  });
}
