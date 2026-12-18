import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:taiwan_meteo/api/api.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/weather_controller.dart';
import 'package:taiwan_meteo/features/weather_explorer/data/weather_repository.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/explorer_category.dart';

import 'fixture_loader.dart';

const _key = 'DEMO+TOKEN/=';

void main() {
  group('UT-03 official request contract', () {
    late List<Uri> requests;
    late CwaWeatherRepository repository;

    setUp(() {
      requests = [];
      final client = MockClient((request) async {
        requests.add(request.url);
        final id = request.url.pathSegments.last;
        return http.Response.bytes(utf8.encode(fixtureText('$id.json')), 200);
      });
      repository = CwaWeatherRepository(CwaApiClient(httpClient: client));
    });

    void expectCommon(Uri uri, String datasetId) {
      expect(uri.scheme, 'https');
      expect(uri.host, 'opendata.cwa.gov.tw');
      expect(uri.path, '/api/v1/rest/datastore/$datasetId');
      expect(uri.queryParameters['Authorization'], _key);
      expect(uri.queryParameters['format'], 'JSON');
      expect(uri.toString(), isNot(contains('Bearer')));
    }

    test('F queries locationName with the exact key', () async {
      final periods = await repository.forecast(_key, '嘉義縣');
      expect(periods, hasLength(3));
      final uri = requests.single;
      expectCommon(uri, 'F-C0032-001');
      expect(uri.queryParameters['locationName'], '嘉義縣');
    });

    test('C queries StationID (not StationId)', () async {
      final series = await repository.climate(_key, '466881');
      expect(series?.days.single.date, '2026-12-17');
      final uri = requests.single;
      expectCommon(uri, 'C-B0024-001');
      expect(uri.queryParameters['StationID'], '466881');
      expect(uri.queryParameters.containsKey('StationId'), isFalse);
      expect(uri.queryParameters['DataType'], 'stationObsStatistics');
    });

    test('A queries CountyName and Date', () async {
      final sun = await repository.astronomy(_key, '嘉義縣', '2025-01-01');
      expect(sun?.sunrise, '06:41');
      final uri = requests.single;
      expectCommon(uri, 'A-B0062-001');
      expect(uri.queryParameters['CountyName'], '嘉義縣');
      expect(uri.queryParameters['Date'], '2025-01-01');
    });

    test(
      'O, W001, W002 fetch all; E is the nationwide list (limit 15)',
      () async {
        await repository.observations(_key);
        await repository.warnings(_key);
        await repository.bulletins(_key);
        await repository.earthquakes(_key);
        expect(requests.map((u) => u.pathSegments.last), [
          'O-A0003-001',
          'W-C0033-001',
          'W-C0033-002',
          'E-A0015-001',
        ]);
        for (final uri in requests.take(3)) {
          expect(uri.queryParameters.keys.toSet(), {'Authorization', 'format'});
        }
        expect(requests.last.queryParameters['limit'], '15');
        expect(requests.last.queryParameters.containsKey('AreaName'), isFalse);
      },
    );

    test('without a key the app sends zero requests', () async {
      var count = 0;
      final controller = WeatherController(
        repository: CwaWeatherRepository(
          CwaApiClient(
            httpClient: MockClient((_) async {
              count++;
              return http.Response('{}', 200);
            }),
          ),
        ),
        clock: () => DateTime.utc(2026, 12, 18, 5),
      );
      for (final category in ExplorerCategory.values) {
        controller.selectCategory(category);
        await controller.refresh();
      }
      controller.selectCounty('高雄市');
      await Future<void>.delayed(Duration.zero);
      expect(count, 0);
      controller.dispose();
    });
  });
}
