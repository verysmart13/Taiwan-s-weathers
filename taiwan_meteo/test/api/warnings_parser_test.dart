import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/data/parsers/warnings_parser.dart';

import 'fixture_loader.dart';

void main() {
  group('UT-07 warnings parsers', () {
    test(
      'W-C0033-001: Taoyuan strong wind, start inclusive, end exclusive',
      () {
        final hazards = parseWarningHazards(fixtureRecords('W-C0033-001'));
        expect(hazards, hasLength(1));
        final wind = hazards.single;
        expect(wind.county, '桃園市');
        expect(wind.title, '陸上強風特報');
        final start = DateTime.utc(2026, 12, 18, 2, 31);
        final end = DateTime.utc(2026, 12, 19, 15);
        expect(wind.start, start);
        expect(wind.end, end);
        expect(wind.isActiveAt(start), isTrue);
        expect(
          wind.isActiveAt(start.subtract(const Duration(seconds: 1))),
          isFalse,
        );
        expect(wind.isActiveAt(end), isFalse);
        expect(
          wind.isActiveAt(end.subtract(const Duration(seconds: 1))),
          isTrue,
        );
      },
    );

    test(
      'W-C0033-002: lifted heavy-rain bulletin keeps its dates and text',
      () {
        final bulletins = parseWarningBulletins(fixtureRecords('W-C0033-002'));
        expect(bulletins, hasLength(1));
        final rain = bulletins.single;
        expect(rain.title, '大雨特報');
        expect(rain.text, '由於降雨趨於緩和，發生大雨的機率降低，故解除大雨特報。');
        expect(rain.issueTime, DateTime.utc(2026, 12, 18, 2, 10));
        expect(rain.updateTime, DateTime.utc(2026, 12, 18, 2, 34, 18));
        expect(rain.validStart, DateTime.utc(2026, 12, 18, 2, 14));
      },
    );

    test('bulletin does not override the 001 Taoyuan wind hazard', () {
      final hazards = parseWarningHazards(fixtureRecords('W-C0033-001'));
      parseWarningBulletins(fixtureRecords('W-C0033-002'));
      expect(hazards.map((h) => h.title), ['陸上強風特報']);
    });

    test('synthetic: empty hazards is an empty success, not an error', () {
      final records = fixtureRecords('W-C0033-001');
      final location = (records['location'] as List).first as Map;
      (location['hazardConditions'] as Map)['hazards'] = <Object>[];
      expect(parseWarningHazards(records), isEmpty);
      expect(parseWarningHazards({'location': <Object>[]}), isEmpty);
    });
  });
}
