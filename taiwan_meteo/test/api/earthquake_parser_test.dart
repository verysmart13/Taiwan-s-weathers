import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/data/parsers/earthquake_parser.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import 'fixture_loader.dart';

Map<String, dynamic> _syntheticEvent({
  required int number,
  required String origin,
  required List<String> intensities,
}) {
  final event =
      (fixtureRecords('E-A0015-001')['Earthquake'] as List).first
          as Map<String, dynamic>;
  event['EarthquakeNo'] = number;
  (event['EarthquakeInfo'] as Map)['OriginTime'] = origin;
  (event['Intensity'] as Map)['ShakingArea'] = [
    for (final level in intensities)
      {'AreaDesc': '合成地區', 'CountyName': '花蓮縣', 'AreaIntensity': level},
  ];
  return event;
}

void main() {
  group('UT-08 earthquake parser', () {
    test('official snapshot: 115082 values', () {
      final reports = parseEarthquakes(fixtureRecords('E-A0015-001'));
      expect(reports, hasLength(1));
      final quake = reports.single;
      expect(quake.number, 115082);
      expect(quake.originTime, DateTime.utc(2026, 12, 2, 4, 32, 19));
      expect(quake.magnitude, 4.5);
      expect(quake.magnitudeType, '芮氏規模');
      expect(quake.depthKm, 15.9);
      expect(quake.location, '宜蘭縣政府南南東方  38.8  公里 (位於臺灣東部海域)');
      expect(quake.maxIntensity, SeismicIntensity.level4);
      expect(quake.maxIntensity!.label, '4級');
      expect(quake.reportContent, contains('最大震度宜蘭縣南澳4級'));
    });

    test('synthetic: reversed events sorted by OriginTime desc; 6弱 > 5強', () {
      final records = {
        'Earthquake': [
          _syntheticEvent(
            number: 1,
            origin: '2026-12-01T08:00:00+08:00',
            intensities: ['5強', '3級'],
          ),
          _syntheticEvent(
            number: 2,
            origin: '2026-12-03T08:00:00+08:00',
            intensities: ['5強', '6弱', '5弱'],
          ),
        ],
      };
      final reports = parseEarthquakes(records);
      expect(reports.map((r) => r.number), [2, 1]);
      expect(reports.first.maxIntensity, SeismicIntensity.level6Lower);
      expect(reports.last.maxIntensity, SeismicIntensity.level5Upper);
      expect(
        SeismicIntensity.level6Lower.index,
        greaterThan(SeismicIntensity.level5Upper.index),
      );
      expect(
        SeismicIntensity.level5Upper.index,
        greaterThan(SeismicIntensity.level5Lower.index),
      );
    });
  });
}
