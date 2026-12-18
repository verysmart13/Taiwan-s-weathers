import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/api/api.dart';

import 'test_harness.dart';

void main() {
  testWidgets('WT-03 demo labels switch to live; a failed section keeps '
      'the successful observation', (tester) async {
    final handle = tester.ensureSemantics();
    final repository = FakeWeatherRepository();
    repository.onObservations = (_) async => [
      station(
        '466920',
        '臺北',
        '臺北市',
        temperature: 24.2,
        humidity: 83,
        obsTime: DateTime.utc(2026, 12, 18, 4, 50),
      ),
    ];
    repository.onForecast = (_, _) async =>
        throw const CwaApiException(CwaErrorKind.server, statusCode: 500);
    await pumpExplorer(tester, repository: repository);

    expect(textOf(tester, 'hero-temperature'), '18.4°C');
    expect(find.bySemanticsLabel(RegExp(r'^濕度 78%')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^降雨機率 70%')), findsOneWidget);
    expect(textIn('page-origin', '示範資料'), findsOneWidget);
    expect(repository.calls, isEmpty, reason: 'no key, no request');

    await applyKey(tester);

    expect(textIn('page-origin', '氣象署API資料'), findsOneWidget);
    expect(textOf(tester, 'hero-temperature'), '24.2°C');
    expect(textOf(tester, 'hero-obs-time'), '觀測時間 2026/12/18 12:50');
    expect(find.bySemanticsLabel(RegExp(r'^濕度 83%')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('overview-forecast')),
        matching: find.byKey(const ValueKey('section-error')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('overview-observation')),
        matching: find.byKey(const ValueKey('section-error')),
      ),
      findsNothing,
    );
    expect(find.textContaining('18.4'), findsNothing, reason: 'no demo fill');
    handle.dispose();
  });

  testWidgets('WT-04 Chiayi official forecast: first short period, second '
      'period across midnight, detail and table agree', (tester) async {
    final handle = tester.ensureSemantics();
    final controller = await pumpExplorer(
      tester,
      repository: fixtureRepository(),
    );
    await applyKey(tester);
    await chooseCounty(tester, '嘉義縣');
    await openCategory(tester, '預報');
    await tester.pumpAndSettle();
    expect(controller.upcomingForecast, hasLength(3));

    expect(
      find.bySemanticsLabel('12/18 12:00–12/18 18:00，23–28°C'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('12/18 18:00–12/19 06:00，20–23°C'),
      findsOneWidget,
    );
    expect(textOf(tester, 'detail-temperature'), '溫度 23–28°C');
    expect(find.bySemanticsLabel(RegExp(r'^降雨機率 0%')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('range-row-1')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'detail-range'), '選取時段 12/18 18:00–12/19 06:00');
    expect(textOf(tester, 'detail-temperature'), '溫度 20–23°C');
    expect(find.bySemanticsLabel(RegExp(r'^降雨機率 20%')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('forecast-table-button')));
    await tester.pumpAndSettle();
    expect(textIn('value-table', '12/18 12:00–12/18 18:00'), findsOneWidget);
    expect(textIn('value-table', '12/18 18:00–12/19 06:00'), findsOneWidget);
    expect(textIn('value-table', '23–28°C'), findsOneWidget);
    expect(textIn('value-table', '20–23°C'), findsOneWidget);
    expect(textIn('value-table', '0%'), findsOneWidget);
    expect(textIn('value-table', '20%'), findsOneWidget);
    handle.dispose();
  });
}
