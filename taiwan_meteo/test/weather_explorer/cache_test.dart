import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/data_state.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/weather_controller.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/explorer_category.dart';

import 'test_harness.dart';

void main() {
  test('UT-12 five-minute cache, manual refresh bypass, new key', () async {
    final t0 = DateTime.utc(2026, 12, 18, 5);
    var now = t0;
    final repository = FakeWeatherRepository();
    final controller = WeatherController(
      repository: repository,
      clock: () => now,
    )..selectCategory(ExplorerCategory.earthquake);

    Future<void> revisit() async {
      controller.selectCategory(ExplorerCategory.numerical);
      controller.selectCategory(ExplorerCategory.earthquake);
      await flushMicrotasks();
    }

    controller.applyAuthorization('KEY-A');
    await flushMicrotasks();
    expect(repository.count('E|KEY-A'), 1);
    expect(controller.earthquakes.fetchedAt, t0);

    now = t0.add(const Duration(minutes: 4));
    await revisit();
    expect(repository.count('E|'), 1, reason: 'reused within 5 minutes');
    expect(controller.earthquakes.status, LoadStatus.success);
    expect(controller.earthquakes.fetchedAt, t0);

    now = t0.add(const Duration(minutes: 6));
    await revisit();
    expect(repository.count('E|'), 2, reason: 'expired after 5 minutes');
    expect(controller.earthquakes.fetchedAt, now);

    await controller.refresh();
    expect(repository.count('E|'), 3, reason: 'manual refresh bypasses');

    controller.applyAuthorization('KEY-B');
    expect(controller.earthquakes.status, LoadStatus.loading);
    await flushMicrotasks();
    expect(repository.count('E|KEY-B'), 1, reason: 'new key never reuses');
    controller.dispose();
  });
}
