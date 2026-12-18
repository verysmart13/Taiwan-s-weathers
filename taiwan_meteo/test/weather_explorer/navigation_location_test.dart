import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/counties.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/explorer_category.dart';

import 'test_harness.dart';

void main() {
  group('WT-01 navigation', () {
    testWidgets('WT-01 phone "全部分類" reaches all seven topics', (tester) async {
      final controller = await pumpExplorer(tester, size: const Size(390, 844));
      expect(find.byKey(const ValueKey('nav-全部分類')), findsOneWidget);
      expect(find.text('主要導覽'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('nav-全部分類')));
      await pumpBriefly(tester);
      for (final topic in ExplorerCategory.officialTopics) {
        expect(find.byKey(ValueKey('all-${topic.label}')), findsOneWidget);
      }
      expect(ExplorerCategory.officialTopics, hasLength(7));
      Navigator.of(tester.element(find.text('全部分類').last)).pop();
      await pumpBriefly(tester);

      for (final topic in ExplorerCategory.officialTopics) {
        await openCategory(tester, topic.label);
        expect(controller.category, topic);
        expect(textOf(tester, 'page-title'), topic.label);
      }
    });

    testWidgets('WT-01 desktop sidebar reaches all seven topics and overview', (
      tester,
    ) async {
      final controller = await pumpExplorer(tester);
      expect(find.byKey(const ValueKey('nav-全部分類')), findsNothing);
      for (final category in ExplorerCategory.values) {
        await tester.tap(find.byKey(ValueKey('nav-${category.label}')));
        await pumpBriefly(tester);
        expect(controller.category, category);
      }
      expect(textOf(tester, 'page-title'), '天文');
    });
  });

  group('WT-02 county and station', () {
    testWidgets('WT-02 the county menu offers the 22 official counties', (
      tester,
    ) async {
      await pumpExplorer(tester);
      final dropdown = tester.widget<DropdownButton<String>>(
        find.byKey(const ValueKey('county-select')),
      );
      expect(dropdown.items!.map((item) => item.value), taiwanCounties);
      expect(taiwanCounties, hasLength(22));
    });

    testWidgets('WT-02 synthetic stations: second Kaohsiung station, then a '
        'county without stations shows empty without Taipei values', (
      tester,
    ) async {
      // synthetic: two counties, three stations.
      final repository = FakeWeatherRepository()
        ..onObservations = (_) async => [
          station('466920', '臺北', '臺北市', temperature: 17.7, humidity: 71),
          station('467440', '高雄', '高雄市', temperature: 26.1, humidity: 65),
          station('467441', '高雄二站', '高雄市', temperature: 25.3, humidity: 60),
        ];
      final controller = await pumpExplorer(tester, repository: repository);
      await applyKey(tester);
      await openCategory(tester, '觀測');
      expect(textIn('metric-temperature', '17.7°C'), findsOneWidget);

      await chooseCounty(tester, '高雄市');
      expect(controller.county, '高雄市');
      expect(textIn('metric-temperature', '26.1°C'), findsOneWidget);

      await chooseStation(tester, '高雄二站（467441）');
      expect(controller.selectedStation!.stationId, '467441');
      expect(textIn('metric-temperature', '25.3°C'), findsOneWidget);
      expect(textIn('metric-humidity', '60%'), findsOneWidget);
      expect(find.text('17.7°C'), findsNothing);

      await chooseCounty(tester, '花蓮縣');
      expect(find.text('此縣市無可用測站'), findsOneWidget);
      expect(find.byKey(const ValueKey('metric-temperature')), findsNothing);
      expect(find.textContaining('17.7'), findsNothing);
      expect(find.textContaining('25.3'), findsNothing);
    });
  });
}
