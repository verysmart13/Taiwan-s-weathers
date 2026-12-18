import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:taiwan_meteo/api/api.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/weather_controller.dart';
import 'package:taiwan_meteo/features/weather_explorer/app/weather_explorer_app.dart';
import 'package:taiwan_meteo/features/weather_explorer/data/weather_repository.dart';
import 'package:taiwan_meteo/features/weather_explorer/domain/models.dart';

import '../api/fixture_loader.dart';

/// A fictional value used only in tests; never a real key.
const String fakeKey = 'TEST-ONLY-FAKE-KEY';

/// Repository whose responses are configured per test; records every call.
class FakeWeatherRepository implements WeatherRepository {
  final List<String> calls = [];

  Future<List<ForecastPeriod>> Function(String auth, String county)? onForecast;
  Future<List<StationObservation>> Function(String auth)? onObservations;
  Future<List<WarningHazard>> Function(String auth)? onWarnings;
  Future<List<WarningBulletin>> Function(String auth)? onBulletins;
  Future<List<EarthquakeReport>> Function(String auth)? onEarthquakes;
  Future<ClimateSeries?> Function(String auth, String stationId)? onClimate;
  Future<SunTimes?> Function(String auth, String county, String date)?
  onAstronomy;

  @override
  Future<List<ForecastPeriod>> forecast(String auth, String county) {
    calls.add('F|$county|$auth');
    return onForecast?.call(auth, county) ?? Future.value(const []);
  }

  @override
  Future<List<StationObservation>> observations(String auth) {
    calls.add('O|$auth');
    return onObservations?.call(auth) ?? Future.value(const []);
  }

  @override
  Future<List<WarningHazard>> warnings(String auth) {
    calls.add('W1|$auth');
    return onWarnings?.call(auth) ?? Future.value(const []);
  }

  @override
  Future<List<WarningBulletin>> bulletins(String auth) {
    calls.add('W2|$auth');
    return onBulletins?.call(auth) ?? Future.value(const []);
  }

  @override
  Future<List<EarthquakeReport>> earthquakes(String auth) {
    calls.add('E|$auth');
    return onEarthquakes?.call(auth) ?? Future.value(const []);
  }

  @override
  Future<ClimateSeries?> climate(String auth, String stationId) {
    calls.add('C|$stationId|$auth');
    return onClimate?.call(auth, stationId) ?? Future.value(null);
  }

  @override
  Future<SunTimes?> astronomy(String auth, String county, String date) {
    calls.add('A|$county|$date|$auth');
    return onAstronomy?.call(auth, county, date) ?? Future.value(null);
  }

  int count(String prefix) => calls.where((c) => c.startsWith(prefix)).length;
}

/// MockClient that serves the official fixtures by dataset id. [overrides]
/// can replace a dataset response (synthetic variants are marked in tests).
MockClient fixtureClient({
  Map<String, http.Response Function()> overrides = const {},
  List<Uri>? log,
}) {
  return MockClient((request) async {
    log?.add(request.url);
    final id = request.url.pathSegments.last;
    final override = overrides[id];
    if (override != null) return override();
    return jsonResponse(fixtureJson(id));
  });
}

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// A full CWA envelope for synthetic records.
Map<String, Object?> envelope(String datasetId, Map<String, Object?> records) =>
    {
      'success': 'true',
      'result': {'resource_id': datasetId},
      'records': records,
    };

WeatherRepository fixtureRepository({
  Map<String, http.Response Function()> overrides = const {},
  List<Uri>? log,
}) => CwaWeatherRepository(
  CwaApiClient(
    httpClient: fixtureClient(overrides: overrides, log: log),
  ),
);

StationObservation station(
  String id,
  String name,
  String county, {
  double? temperature,
  double? humidity,
  DateTime? obsTime,
  Reading precipitation = const Reading.value(0),
}) => StationObservation(
  stationId: id,
  stationName: name,
  county: county,
  obsTime: obsTime ?? DateTime.utc(2026, 12, 18, 4),
  temperature: temperature == null
      ? const Reading.missing()
      : Reading.value(temperature),
  humidity: humidity == null
      ? const Reading.missing()
      : Reading.value(humidity),
  windSpeed: const Reading.value(2.0),
  pressure: const Reading.value(1012.0),
  precipitation: precipitation,
);

/// Default test clock: 2026-12-18 13:00 in Taiwan (05:00 UTC).
DateTime defaultNow() => DateTime.utc(2026, 12, 18, 5);

/// Pumps the explorer app with an injected controller at [size].
///
/// The viewport, text scale and the injected controller are restored or
/// disposed after the test (the tree is unmounted first).
Future<WeatherController> pumpExplorer(
  WidgetTester tester, {
  WeatherRepository? repository,
  DateTime Function()? clock,
  Size size = const Size(1440, 1000),
  double textScale = 1.0,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final controller = WeatherController(
    repository: repository ?? FakeWeatherRepository(),
    clock: clock ?? defaultNow,
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
  await tester.pumpWidget(WeatherExplorerApp(controller: controller));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await pumpBriefly(tester);
  }
  return controller;
}

/// Bounded pumps for screens that may show an endless progress indicator.
Future<void> pumpBriefly(WidgetTester tester, [int frames = 5]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Opens the API settings dialog.
Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('api-settings-button')));
  await pumpBriefly(tester);
}

/// Opens the API settings dialog and applies [key]. Uses bounded pumps so
/// pending (Completer) requests are allowed to stay in loading.
Future<void> applyKey(WidgetTester tester, [String key = fakeKey]) async {
  await openSettings(tester);
  await tester.enterText(
    find.byKey(const ValueKey('authorization-field')),
    key,
  );
  await tester.tap(find.byKey(const ValueKey('authorization-apply')));
  await pumpBriefly(tester);
}

/// Navigates to [label] using the sidebar or the mobile "全部分類" sheet.
Future<void> openCategory(WidgetTester tester, String label) async {
  final nav = find.byKey(ValueKey('nav-$label'));
  if (nav.evaluate().isNotEmpty) {
    await tester.ensureVisible(nav.first);
    await tester.tap(nav.first);
  } else {
    await tester.tap(find.byKey(const ValueKey('nav-全部分類')));
    await pumpBriefly(tester);
    final item = find.byKey(ValueKey('all-$label'));
    await tester.ensureVisible(item);
    await pumpBriefly(tester);
    await tester.tap(item);
  }
  await pumpBriefly(tester);
}

/// Picks [county] from the top-bar county dropdown.
Future<void> chooseCounty(WidgetTester tester, String county) async {
  await tester.ensureVisible(find.byKey(const ValueKey('county-select')));
  await tester.tap(find.byKey(const ValueKey('county-select')));
  await pumpBriefly(tester);
  final item = find.text(county);
  if (item.evaluate().isNotEmpty) {
    await tester.ensureVisible(item.last);
    await pumpBriefly(tester);
    await tester.tap(item.last);
  } else {
    // The menu builds items lazily; far entries are chosen through the
    // dropdown's own callback after dismissing the menu.
    await tester.tapAt(const Offset(1, 1));
    await pumpBriefly(tester);
    tester
        .widget<DropdownButton<String>>(
          find.byKey(const ValueKey('county-select')),
        )
        .onChanged!(county);
  }
  await pumpBriefly(tester);
}

/// Picks the station whose menu text starts with [stationName].
Future<void> chooseStation(WidgetTester tester, String menuText) async {
  await tester.ensureVisible(find.byKey(const ValueKey('station-select')));
  await tester.tap(find.byKey(const ValueKey('station-select')));
  await pumpBriefly(tester);
  await tester.tap(find.text(menuText).last);
  await pumpBriefly(tester);
}

/// The text of the [Text] widget with [key].
String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

/// Finds [text] inside the widget with [key].
Finder textIn(String key, String text) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(text));

/// Finds a text containing [part] inside the widget with [key].
Finder textContainingIn(String key, String part) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.textContaining(part),
);

/// Lets fake futures resolve without timers.
Future<void> flushMicrotasks() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.microtask(() {});
  }
}

void debugPrintCalls(FakeWeatherRepository repository) =>
    debugPrint(repository.calls.join('\n'));
