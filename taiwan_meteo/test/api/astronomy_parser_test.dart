import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/data/parsers/astronomy_parser.dart';

import 'fixture_loader.dart';

void main() {
  group('UT-10 astronomy parser', () {
    test('official snapshot: Chiayi and New Taipei on 2025-01-01', () {
      final records = fixtureRecords('A-B0062-001');
      final chiayi = parseSunTimes(records, county: '嘉義縣', date: '2025-01-01');
      expect(chiayi?.sunrise, '06:41');
      expect(chiayi?.sunset, '17:24');
      final newTaipei = parseSunTimes(
        records,
        county: '新北市',
        date: '2025-01-01',
      );
      expect(newTaipei?.sunrise, '06:39');
      expect(newTaipei?.sunset, '17:16');
    });

    test('a date that is not in the data is empty, not an old-year match', () {
      final records = fixtureRecords('A-B0062-001');
      expect(parseSunTimes(records, county: '嘉義縣', date: '2026-01-01'), isNull);
      expect(parseSunTimes(records, county: '臺北市', date: '2025-01-01'), isNull);
    });
  });
}
