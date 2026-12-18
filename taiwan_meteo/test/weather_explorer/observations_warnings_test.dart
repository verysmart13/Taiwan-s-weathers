import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import 'test_harness.dart';

void main() {
  group('WT-05 observations', () {
    testWidgets('WT-05 official Keelung snapshot shows units and 5.0 mm', (
      tester,
    ) async {
      await pumpExplorer(tester, repository: fixtureRepository());
      await applyKey(tester);
      await chooseCounty(tester, '基隆市');
      await openCategory(tester, '觀測');
      await tester.pumpAndSettle();

      expect(textIn('metric-temperature', '24.2°C'), findsOneWidget);
      expect(textIn('metric-humidity', '83%'), findsOneWidget);
      expect(textIn('metric-wind', '3.5 m/s'), findsOneWidget);
      expect(textIn('metric-rain', '5.0 mm'), findsOneWidget);
      expect(textIn('metric-pressure', '1013.1 hPa'), findsOneWidget);
      expect(textOf(tester, 'obs-time'), '觀測時間 2026/12/18 15:20');
      expect(find.text('基隆（466940）'), findsWidgets);
    });

    testWidgets('WT-05 synthetic precipitation 0 / T / -98 / X keep their '
        'meaning and never become a negative bar', (tester) async {
      // synthetic: four Keelung stations with special precipitation codes.
      final repository = FakeWeatherRepository();
      repository.onObservations = (_) async => [
        station('900001', '零雨', '基隆市', temperature: 20, humidity: 80),
        station(
          '900002',
          '雨跡',
          '基隆市',
          temperature: 20,
          humidity: 80,
          precipitation: const Reading.trace(),
        ),
        station(
          '900003',
          '久晴',
          '基隆市',
          temperature: 20,
          humidity: 80,
          precipitation: const Reading.noRainSixHours(),
        ),
        station(
          '900004',
          '故障',
          '基隆市',
          temperature: 20,
          humidity: 80,
          precipitation: const Reading.missing(),
        ),
      ];
      await pumpExplorer(tester, repository: repository);
      await applyKey(tester);
      await chooseCounty(tester, '基隆市');
      await openCategory(tester, '觀測');
      expect(textIn('metric-rain', '0.0 mm'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('observation-table-button')));
      await tester.pumpAndSettle();
      expect(textIn('value-table', '0.0 mm'), findsOneWidget);
      expect(textIn('value-table', '雨跡'), findsOneWidget);
      expect(textIn('value-table', '連續6小時無降水'), findsOneWidget);
      expect(textIn('value-table', '缺漏'), findsOneWidget);
      expect(find.textContaining('-98'), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      await chooseStation(tester, '久晴（900003）');
      expect(textIn('metric-rain', '連續6小時無降水'), findsOneWidget);
      await chooseStation(tester, '故障（900004）');
      expect(textIn('metric-rain', '缺漏'), findsOneWidget);
    });
  });

  group('WT-06 warnings', () {
    late DateTime now;
    setUp(() => now = DateTime.utc(2026, 12, 18, 4)); // 12:00 UTC+8

    testWidgets('WT-06 Taoyuan strong wind is active; the lifted heavy rain '
        'stays only in the latest bulletin; expired is not active', (
      tester,
    ) async {
      await pumpExplorer(
        tester,
        repository: fixtureRepository(),
        clock: () => now,
      );
      await applyKey(tester);
      await chooseCounty(tester, '桃園市');
      await openCategory(tester, '天氣警特報');
      await tester.pumpAndSettle();

      expect(textIn('active-warnings', '桃園市　陸上強風特報'), findsOneWidget);
      expect(textContainingIn('active-warnings', '大雨'), findsNothing);
      expect(textIn('latest-bulletins', '大雨特報'), findsOneWidget);
      expect(
        textIn('latest-bulletins', '由於降雨趨於緩和，發生大雨的機率降低，故解除大雨特報。'),
        findsOneWidget,
      );
      expect(textIn('latest-bulletins', '發布 2026/12/18 10:10'), findsOneWidget);

      now = DateTime.utc(2026, 12, 19, 16); // after the 23:00 end
      await tester.tap(find.byKey(const ValueKey('refresh-button')));
      await tester.pumpAndSettle();
      expect(find.text('目前桃園市沒有生效中的警特報'), findsOneWidget);
    });

    testWidgets('WT-06 empty success differs from an HTTP 500 failure', (
      tester,
    ) async {
      var fail = false;
      await pumpExplorer(
        tester,
        clock: () => now,
        repository: fixtureRepository(
          overrides: {
            // synthetic: no hazards at all.
            'W-C0033-001': () => fail
                ? http.Response('server error', 500)
                : jsonResponse(
                    envelope('W-C0033-001', {'location': <Object>[]}),
                  ),
          },
        ),
      );
      await applyKey(tester);
      await chooseCounty(tester, '桃園市');
      await openCategory(tester, '天氣警特報');
      await tester.pumpAndSettle();
      expect(find.text('目前桃園市沒有生效中的警特報'), findsOneWidget);
      expect(find.byKey(const ValueKey('section-error')), findsNothing);

      fail = true;
      await tester.tap(find.byKey(const ValueKey('refresh-button')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('active-warnings')),
          matching: find.byKey(const ValueKey('stale-banner')),
        ),
        findsOneWidget,
        reason: 'same-condition snapshot is marked old, not replaced',
      );

      // A new session without a snapshot shows the error, not "no warnings".
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpExplorer(
        tester,
        clock: () => now,
        repository: fixtureRepository(
          overrides: {'W-C0033-001': () => http.Response('server error', 500)},
        ),
      );
      await applyKey(tester);
      await chooseCounty(tester, '桃園市');
      await openCategory(tester, '天氣警特報');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('active-warnings')),
          matching: find.byKey(const ValueKey('section-error')),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('沒有生效中的警特報'), findsNothing);
    });
  });
}
