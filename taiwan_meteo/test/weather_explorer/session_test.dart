import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/api/api.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/data_state.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/weather_controller.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/explorer_category.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import 'test_harness.dart';

ForecastPeriod _period(double max) => ForecastPeriod(
  start: DateTime.utc(2026, 12, 18, 4),
  end: DateTime.utc(2026, 12, 18, 10),
  maxTemperature: max,
  minTemperature: max - 5,
  pop: 10,
);

/// Runs [body] while counting timers created by the code under test.
Future<int> _countTimers(Future<void> Function() body) async {
  var timers = 0;
  await runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      createTimer: (self, parent, zone, duration, callback) {
        timers++;
        return parent.createTimer(zone, duration, callback);
      },
      createPeriodicTimer: (self, parent, zone, duration, callback) {
        timers++;
        return parent.createPeriodicTimer(zone, duration, callback);
      },
    ),
  );
  return timers;
}

void main() {
  group('UT-01 controller session and races', () {
    late FakeWeatherRepository repository;
    late Map<String, Completer<List<ForecastPeriod>>> pending;

    setUp(() {
      repository = FakeWeatherRepository();
      pending = {};
      repository.onForecast = (auth, county) =>
          (pending['$auth|$county'] = Completer()).future;
    });

    WeatherController create() => WeatherController(
      repository: repository,
      clock: () => DateTime.utc(2026, 12, 18, 5),
    )..selectCategory(ExplorerCategory.forecast);

    test('late Taipei response does not overwrite Kaohsiung', () async {
      final timers = await _countTimers(() async {
        final controller = create();
        controller.applyAuthorization('KEY-A');
        controller.selectCounty('高雄市');
        pending['KEY-A|高雄市']!.complete([_period(28)]);
        await flushMicrotasks();
        pending['KEY-A|臺北市']!.complete([_period(19)]);
        await flushMicrotasks();
        expect(controller.county, '高雄市');
        expect(controller.forecast.status, LoadStatus.success);
        expect(controller.forecast.data!.single.maxTemperature, 28);
        controller.dispose();
      });
      expect(timers, 0, reason: 'no polling or background timer');
    });

    test('replacing the key ignores results of the old key', () async {
      final controller = create();
      controller.applyAuthorization('KEY-A');
      controller.applyAuthorization('KEY-B');
      expect(controller.forecast.status, LoadStatus.loading);
      pending['KEY-A|臺北市']!.complete([_period(19)]);
      await flushMicrotasks();
      expect(controller.forecast.status, LoadStatus.loading);
      expect(controller.authStatus, AuthStatus.entered);
      pending['KEY-B|臺北市']!.complete([_period(21)]);
      await flushMicrotasks();
      expect(controller.forecast.data!.single.maxTemperature, 21);
      expect(controller.authStatus, AuthStatus.verified);
      controller.dispose();
    });

    test('clear returns to demo and the old result never lands', () async {
      final controller = create();
      controller.applyAuthorization('KEY-A');
      controller.clearAuthorization();
      expect(controller.forecast.origin, DataOrigin.demo);
      expect(controller.authStatus, AuthStatus.unset);
      pending['KEY-A|臺北市']!.complete([_period(35)]);
      await flushMicrotasks();
      expect(controller.forecast.origin, DataOrigin.demo);
      expect(controller.forecast.data!.first.maxTemperature, isNot(35));
      controller.dispose();
    });

    test('a response after dispose does not notify', () async {
      final controller = create();
      var notifications = 0;
      controller.addListener(() => notifications++);
      controller.applyAuthorization('KEY-A');
      final before = notifications;
      controller.dispose();
      pending['KEY-A|臺北市']!.complete([_period(19)]);
      await flushMicrotasks();
      expect(notifications, before);
    });
  });

  group('UT-01 shared in-flight requests and auth precedence', () {
    test(
      'climate waits for an observation request started by overview',
      () async {
        final repository = FakeWeatherRepository();
        final observations = Completer<List<StationObservation>>();
        repository.onObservations = (_) => observations.future;
        repository.onClimate = (auth, stationId) async => ClimateSeries(
          stationId: stationId,
          stationName: '臺北',
          days: const [
            ClimateDay(date: '2026-12-17', mean: Reading.value(19.1)),
          ],
        );
        final controller = WeatherController(
          repository: repository,
          clock: () => DateTime.utc(2026, 12, 18, 5),
        );
        controller.applyAuthorization('KEY-A');
        expect(repository.count('O|'), 1);
        controller.selectCategory(ExplorerCategory.climate);
        await flushMicrotasks();
        expect(repository.count('O|'), 1, reason: 'in-flight request reused');
        expect(controller.climate.status, LoadStatus.loading);

        observations.complete([
          station('466920', '臺北', '臺北市', temperature: 18),
          station('466881', '新北', '新北市', temperature: 17),
        ]);
        await flushMicrotasks();

        expect(repository.count('C|'), 1);
        expect(
          repository.calls.where((c) => c.startsWith('C|')).single,
          'C|466920|KEY-A',
        );
        expect(controller.climate.status, LoadStatus.success);
        expect(controller.climate.data!.days.single.mean.value, 19.1);
        controller.dispose();
      },
    );

    for (final rejectFirst in [true, false]) {
      test('401 wins over a success of the same key '
          '(${rejectFirst ? 'reject first' : 'success first'})', () async {
        final repository = FakeWeatherRepository();
        final forecast = Completer<List<ForecastPeriod>>();
        final observations = Completer<List<StationObservation>>();
        repository.onForecast = (_, _) => forecast.future;
        repository.onObservations = (_) => observations.future;
        final controller = WeatherController(
          repository: repository,
          clock: () => DateTime.utc(2026, 12, 18, 5),
        );
        controller.applyAuthorization('KEY-A');
        void reject() => forecast.completeError(
          const CwaApiException(CwaErrorKind.authRejected, statusCode: 401),
        );
        void succeed() => observations.complete([
          station('466920', '臺北', '臺北市', temperature: 18),
        ]);
        if (rejectFirst) {
          reject();
          await flushMicrotasks();
          succeed();
        } else {
          succeed();
          await flushMicrotasks();
          expect(controller.authStatus, AuthStatus.verified);
          reject();
        }
        await flushMicrotasks();
        expect(controller.authStatus, AuthStatus.rejected);
        expect(controller.forecast.status, LoadStatus.error);
        expect(controller.forecast.error, CwaErrorKind.authRejected);
        expect(controller.observations.status, LoadStatus.success);

        controller.applyAuthorization('KEY-B');
        expect(controller.authStatus, AuthStatus.entered);
        controller.dispose();
      });
    }
  });
}
