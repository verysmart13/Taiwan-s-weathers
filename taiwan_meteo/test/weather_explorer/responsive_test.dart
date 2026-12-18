import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/explorer_category.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import 'test_harness.dart';

/// synthetic: valid extreme temperatures that must stay inside the axis.
FakeWeatherRepository extremeRepository() {
  final repository = FakeWeatherRepository();
  repository.onObservations = (_) async => [
    station('466920', '臺北', '臺北市', temperature: -2.5, humidity: 90),
    station('466921', '臺北高溫站名稱很長的測站', '臺北市', temperature: 40, humidity: 30),
  ];
  repository.onForecast = (_, _) async => [
    ForecastPeriod(
      start: DateTime.utc(2026, 12, 18, 4),
      end: DateTime.utc(2026, 12, 18, 10),
      weather: '晴時多雲偶陣雨或雷雨',
      minTemperature: -2.5,
      maxTemperature: 40,
      pop: 30,
    ),
  ];
  return repository;
}

void main() {
  const sizes = [
    Size(320, 740),
    Size(390, 844),
    Size(768, 1024),
    Size(1440, 1000),
  ];
  for (final size in sizes) {
    for (final scale in [1.0, 2.0]) {
      final label = '${size.width.toInt()}×${size.height.toInt()} @${scale}x';
      testWidgets('WT-13 $label: every category renders without overflow '
          'and the axis covers -2.5 and 40 °C', (tester) async {
        await pumpExplorer(
          tester,
          repository: extremeRepository(),
          size: size,
          textScale: scale,
        );
        await applyKey(tester);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final scaler = MediaQuery.textScalerOf(
          tester.element(find.byKey(const ValueKey('page-title'))),
        );
        expect(scaler.scale(10), 10 * scale, reason: 'text scale applied');

        final mobile = size.width <= 650;
        expect(
          find.byKey(const ValueKey('nav-全部分類')),
          mobile ? findsOneWidget : findsNothing,
        );
        final settings = tester.getSize(
          find.byKey(const ValueKey('api-settings-button')),
        );
        expect(settings.height, greaterThanOrEqualTo(44));

        for (final category in ExplorerCategory.values) {
          await openCategory(tester, category.label);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: category.label);
          if (category == ExplorerCategory.observation ||
              category == ExplorerCategory.forecast) {
            expect(textOf(tester, 'axis-min'), '-5°C');
            expect(textOf(tester, 'axis-max'), '40°C');
          }
        }
      });
    }
  }

  testWidgets('WT-13 viewport and text scale are restored after a test', (
    tester,
  ) async {
    expect(tester.platformDispatcher.textScaleFactor, 1.0);
    expect(tester.view.physicalSize, const Size(2400, 1800));
  });
}
