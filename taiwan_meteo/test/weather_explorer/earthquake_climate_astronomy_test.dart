import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import 'test_harness.dart';

void main() {
  group('WT-07 earthquakes', () {
    testWidgets('WT-07 official report: 4.5, 15.9 km, intensity 4', (
      tester,
    ) async {
      await pumpExplorer(tester, repository: fixtureRepository());
      await applyKey(tester);
      await openCategory(tester, '地震海嘯');
      await tester.pumpAndSettle();
      expect(find.text('規模 4.5'), findsOneWidget);
      expect(find.text('深度 15.9 公里'), findsOneWidget);
      expect(find.text('最大震度 4級'), findsOneWidget);
      expect(textContainingIn('quake-detail', '編號 115082'), findsOneWidget);
      expect(
        textContainingIn('quake-detail', '發震時間 2026/12/02 12:32:19'),
        findsOneWidget,
      );
      expect(textContainingIn('quake-detail', '最大震度宜蘭縣南澳4級'), findsOneWidget);
    });

    testWidgets('WT-07 synthetic 5弱/5強 keep their labels and the list stays '
        'nationwide after switching county', (tester) async {
      // synthetic: two shaking areas with 5弱 and 5強.
      final repository = FakeWeatherRepository();
      repository.onEarthquakes = (_) async => [
        EarthquakeReport(
          number: 2,
          originTime: DateTime.utc(2026, 12, 10, 1),
          location: '花蓮縣近海',
          reportContent: '合成地震報告',
          magnitude: 6.1,
          depthKm: 20,
          maxIntensity: SeismicIntensity.level5Upper,
          areas: const [
            ShakingArea(
              description: '花蓮縣地區',
              county: '花蓮縣',
              intensityText: '5強',
              intensity: SeismicIntensity.level5Upper,
            ),
            ShakingArea(
              description: '宜蘭縣地區',
              county: '宜蘭縣',
              intensityText: '5弱',
              intensity: SeismicIntensity.level5Lower,
            ),
          ],
        ),
      ];
      await pumpExplorer(tester, repository: repository);
      await applyKey(tester);
      await openCategory(tester, '地震海嘯');
      expect(find.text('最大震度 5強'), findsOneWidget);
      expect(textIn('quake-detail', '花蓮縣地區：5強'), findsOneWidget);
      expect(textIn('quake-detail', '宜蘭縣地區：5弱'), findsOneWidget);

      await chooseCounty(tester, '臺南市');
      expect(find.text('最大震度 5強'), findsOneWidget);
      expect(find.text('花蓮縣近海'), findsOneWidget);
    });
  });

  group('WT-08 climate', () {
    FakeWeatherRepository climateRepository() {
      final official = fixtureRepository();
      return FakeWeatherRepository()
        ..onClimate = official.climate
        ..onObservations = (_) async => [
          station('466881', '新北', '新北市', temperature: 18),
          station('466920', '臺北', '臺北市', temperature: 18),
        ];
    }

    testWidgets('WT-08 official 466881 daily Mean draws one 19.1 °C bar', (
      tester,
    ) async {
      final repository = climateRepository();
      await pumpExplorer(tester, repository: repository);
      await applyKey(tester);
      await chooseCounty(tester, '新北市');
      await openCategory(tester, '氣候');
      await tester.pumpAndSettle();

      expect(repository.calls.where((c) => c.startsWith('C|')), [
        'C|466881|$fakeKey',
      ]);
      expect(textOf(tester, 'climate-period'), '期間 2026-12-17～2026-12-17（1 筆）');
      expect(find.byKey(const ValueKey('bar-row-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('bar-row-1')), findsNothing);
      expect(find.text('平均 19.1°C'), findsOneWidget);
    });

    testWidgets('WT-08 a station without statistics, and a county without '
        'stations, are empty', (tester) async {
      await pumpExplorer(tester, repository: climateRepository());
      await applyKey(tester);
      await openCategory(tester, '氣候');
      await tester.pumpAndSettle();
      expect(find.text('此測站沒有可用的每日統計資料'), findsOneWidget);
      expect(find.textContaining('19.1'), findsNothing);

      await chooseCounty(tester, '臺東縣');
      await tester.pumpAndSettle();
      expect(find.text('此縣市無可用測站'), findsOneWidget);
      expect(find.text('此測站沒有可用的每日統計資料'), findsOneWidget);
    });

    testWidgets('WT-08 regression: climate loads after an overview '
        'observation request that was still pending', (tester) async {
      final repository = climateRepository();
      final observations = Completer<List<StationObservation>>();
      repository.onObservations = (_) => observations.future;
      await pumpExplorer(tester, repository: repository);
      await chooseCounty(tester, '新北市');
      await applyKey(tester);
      await openCategory(tester, '氣候');
      expect(repository.count('O|'), 1);
      expect(textContainingIn('climate-section', '正在讀取氣象資料'), findsOneWidget);

      observations.complete([station('466881', '新北', '新北市', temperature: 18)]);
      await tester.pumpAndSettle();
      expect(repository.count('C|466881'), 1);
      expect(find.text('平均 19.1°C'), findsOneWidget);
      expect(find.textContaining('正在讀取氣象資料'), findsNothing);
    });
  });

  group('WT-09 astronomy', () {
    testWidgets('WT-09 official 2025-01-01 Chiayi and New Taipei; another '
        'year is empty', (tester) async {
      final handle = tester.ensureSemantics();
      var now = DateTime.utc(2025, 1, 1, 2); // 10:00 UTC+8
      await pumpExplorer(
        tester,
        repository: fixtureRepository(),
        clock: () => now,
      );
      await applyKey(tester);
      await chooseCounty(tester, '嘉義縣');
      await openCategory(tester, '天文');
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('日出 06:41'), findsOneWidget);
      expect(find.bySemanticsLabel('日沒 17:24'), findsOneWidget);

      await chooseCounty(tester, '新北市');
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('日出 06:39'), findsOneWidget);
      expect(find.bySemanticsLabel('日沒 17:16'), findsOneWidget);

      now = DateTime.utc(2026, 1, 1, 2);
      await chooseCounty(tester, '嘉義縣');
      await tester.pumpAndSettle();
      expect(find.text('查無嘉義縣 2026-01-01 的日出日沒資料'), findsOneWidget);
      expect(find.byKey(const ValueKey('sunrise')), findsNothing);
      handle.dispose();
    });
  });
}
