import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../api/api.dart';
import '../data/demo_weather_data.dart';
import '../data/parsers/forecast_parser.dart';
import '../data/weather_repository.dart';
import '../domain/counties.dart';
import '../domain/explorer_category.dart';
import '../domain/models.dart';
import '../domain/taiwan_time.dart';
import 'authorization_session.dart';
import 'data_state.dart';

/// Authorization lifecycle shown in the top bar.
enum AuthStatus {
  /// No key: demo mode.
  unset,

  /// Key applied, no API response yet.
  entered,

  /// At least one successful API response with the current key.
  verified,

  /// The current key got HTTP 401/403.
  rejected,
}

/// Owns selection, the in-memory Authorization, request generations and
/// every dataset section state.
///
/// No polling: data loads lazily for the visible page, successful live
/// results are reused for five minutes, and manual refresh bypasses that
/// cache. Applying, replacing or clearing the key invalidates every cached
/// result and in-flight request. Nothing is notified after [dispose].
class WeatherController extends ChangeNotifier {
  WeatherController({
    WeatherRepository? repository,
    http.Client? httpClient,
    DateTime Function()? clock,
    this.demo = const DemoWeatherData(),
  }) : _ownedApi = repository == null
           ? CwaApiClient(httpClient: httpClient)
           : null,
       _clock = clock ?? DateTime.now {
    _repository = repository ?? CwaWeatherRepository(_ownedApi!);
    _loadVisible();
  }

  static const Duration cacheTtl = Duration(minutes: 5);

  /// Observations older than this get a "較舊" hint.
  static const Duration staleObservationAge = Duration(minutes: 30);

  late final WeatherRepository _repository;
  final CwaApiClient? _ownedApi;
  final DateTime Function() _clock;

  /// Labelled sample data shown while no Authorization is applied.
  final DemoWeatherData demo;
  final AuthorizationSession _auth = AuthorizationSession();

  bool _disposed = false;
  int _authGeneration = 0;
  AuthStatus _authStatus = AuthStatus.unset;
  final Map<String, _CacheEntry> _cache = {};
  Map<String, Future<Object?>> _inflight = {};

  String _county = defaultCounty;
  String? _selectedStationId;
  ExplorerCategory _category = ExplorerCategory.overview;
  int _forecastIndex = 0;
  bool _warningsNationwide = false;

  final _Slot<List<ForecastPeriod>> _forecast = _Slot();
  final _Slot<List<StationObservation>> _observations = _Slot();
  final _Slot<List<WarningHazard>> _warnings = _Slot();
  final _Slot<List<WarningBulletin>> _bulletins = _Slot();
  final _Slot<List<EarthquakeReport>> _earthquakes = _Slot();
  final _Slot<ClimateSeries?> _climate = _Slot();
  final _Slot<SunTimes?> _astronomy = _Slot();

  // ---- Public state -------------------------------------------------------

  DateTime now() => _clock();

  String get county => _county;
  ExplorerCategory get category => _category;
  int get forecastIndex => _forecastIndex;
  bool get warningsNationwide => _warningsNationwide;

  bool get isLive => _auth.hasValue;
  AuthStatus get authStatus => _authStatus;
  DataOrigin get origin => isLive ? DataOrigin.live : DataOrigin.demo;

  DataState<List<ForecastPeriod>> get forecast => _forecast.state;
  DataState<List<StationObservation>> get observations => _observations.state;
  DataState<List<WarningHazard>> get warnings => _warnings.state;
  DataState<List<WarningBulletin>> get bulletins => _bulletins.state;
  DataState<List<EarthquakeReport>> get earthquakes => _earthquakes.state;
  DataState<ClimateSeries?> get climate => _climate.state;
  DataState<SunTimes?> get astronomy => _astronomy.state;

  /// Taiwan date used for the astronomy query.
  String get taiwanToday => taiwanDateString(_clock());

  /// Current and future forecast periods (end after now).
  List<ForecastPeriod> get upcomingForecast =>
      upcomingPeriods(forecast.data ?? const [], _clock());

  ForecastPeriod? get selectedForecastPeriod {
    final periods = upcomingForecast;
    if (periods.isEmpty) return null;
    return periods[_forecastIndex.clamp(0, periods.length - 1)];
  }

  /// Stations of the selected county ordered by StationId.
  List<StationObservation> get countyStations => [
    for (final station in observations.data ?? const <StationObservation>[])
      if (station.county == _county) station,
  ];

  /// The chosen station, defaulting to the first StationId in the county.
  StationObservation? get selectedStation {
    final stations = countyStations;
    if (stations.isEmpty) return null;
    for (final station in stations) {
      if (station.stationId == _selectedStationId) return station;
    }
    return stations.first;
  }

  /// Stations of the county observed at the same time as the selected one.
  List<StationObservation> get comparableStations {
    final selected = selectedStation;
    if (selected == null) return const [];
    return [
      for (final station in countyStations)
        if (station.obsTime == selected.obsTime && station.temperature.hasValue)
          station,
    ];
  }

  bool isObservationOld(StationObservation station) {
    final time = station.obsTime;
    if (time == null) return false;
    return _clock().difference(time) > staleObservationAge;
  }

  /// Hazards active now, for the county or nationwide per the toggle.
  List<WarningHazard> get activeWarnings =>
      activeWarningsFor(_warningsNationwide ? null : _county);

  /// Hazards active now (start inclusive, end exclusive) for [county], or
  /// nationwide when [county] is null.
  List<WarningHazard> activeWarningsFor(String? county) {
    final now = _clock();
    return [
      for (final hazard in warnings.data ?? const <WarningHazard>[])
        if (hazard.isActiveAt(now) &&
            (county == null || hazard.county == county))
          hazard,
    ];
  }

  /// True while any section needed by the current page is loading.
  bool get isRefreshing => _visibleSlots().any((slot) => slot.state.isLoading);

  // ---- Actions -------------------------------------------------------------

  void selectCategory(ExplorerCategory category) {
    _category = category;
    _notify();
    _loadVisible();
  }

  void selectCounty(String county) {
    if (county == _county) return;
    _county = county;
    _selectedStationId = null;
    _forecastIndex = 0;
    _notify();
    _loadVisible();
  }

  void selectStation(String stationId) {
    if (stationId == _selectedStationId) return;
    _selectedStationId = stationId;
    _notify();
    if (_needsClimate) _loadClimate(force: false);
  }

  void selectForecastPeriod(int index) {
    _forecastIndex = index;
    _notify();
  }

  void setWarningsNationwide(bool nationwide) {
    _warningsNationwide = nationwide;
    _notify();
  }

  /// Manual refresh of the visible page; bypasses the cache and never
  /// starts a second request for a section that is already loading.
  Future<void> refresh() => _loadVisible(force: true);

  /// Applies the dialog input. Only `applied` changes the session.
  AuthorizationInputResult applyAuthorization(String input) {
    final result = _auth.submit(input);
    if (result == AuthorizationInputResult.applied) _resetForNewKey();
    return result;
  }

  void clearAuthorization() {
    if (!_auth.hasValue) return;
    _auth.clear();
    _resetForNewKey();
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.clear();
    _cache.clear();
    _inflight = {};
    _ownedApi?.close();
    super.dispose();
  }

  @override
  String toString() =>
      'WeatherController(county: $_county, auth: ${_authStatus.name})';

  // ---- Loading -------------------------------------------------------------

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _resetForNewKey() {
    _authGeneration++;
    _cache.clear();
    _inflight = {};
    for (final slot in _allSlots) {
      slot.reset();
    }
    _authStatus = _auth.hasValue ? AuthStatus.entered : AuthStatus.unset;
    _notify();
    _loadVisible();
  }

  List<_Slot<Object?>> get _allSlots => [
    _forecast,
    _observations,
    _warnings,
    _bulletins,
    _earthquakes,
    _climate,
    _astronomy,
  ];

  bool get _needsClimate => _category == ExplorerCategory.climate;

  List<_Slot<Object?>> _visibleSlots() => switch (_category) {
    ExplorerCategory.overview => [
      _forecast,
      _observations,
      _warnings,
      _astronomy,
    ],
    ExplorerCategory.forecast => [_forecast],
    ExplorerCategory.observation => [_observations],
    ExplorerCategory.earthquake => [_earthquakes],
    ExplorerCategory.climate => [_observations, _climate],
    ExplorerCategory.warning => [_warnings, _bulletins],
    ExplorerCategory.numerical => const [],
    ExplorerCategory.astronomy => [_astronomy],
  };

  Future<void> _loadVisible({bool force = false}) async {
    if (_disposed) return;
    final visible = _visibleSlots();
    final now = _clock();
    final county = _county;
    final tasks = <Future<void>>[];
    if (visible.contains(_forecast)) {
      tasks.add(
        _load(
          _forecast,
          'F|$county',
          force: force,
          demo: () => demo.forecast(county, now),
          live: (auth) => _repository.forecast(auth, county),
        ),
      );
    }
    if (visible.contains(_warnings)) {
      tasks.add(
        _load(
          _warnings,
          'W1',
          force: force,
          demo: () => demo.warnings(now),
          live: _repository.warnings,
        ),
      );
    }
    if (visible.contains(_bulletins)) {
      tasks.add(
        _load(
          _bulletins,
          'W2',
          force: force,
          demo: () => demo.bulletins(now),
          live: _repository.bulletins,
        ),
      );
    }
    if (visible.contains(_earthquakes)) {
      tasks.add(
        _load(
          _earthquakes,
          'E',
          force: force,
          demo: () => demo.earthquakes(now),
          live: _repository.earthquakes,
        ),
      );
    }
    if (visible.contains(_astronomy)) {
      final date = taiwanDateString(now);
      tasks.add(
        _load(
          _astronomy,
          'A|$county|$date',
          force: force,
          demo: () => demo.astronomy(county, date),
          live: (auth) => _repository.astronomy(auth, county, date),
        ),
      );
    }
    if (visible.contains(_observations)) {
      final observationsLoad = _load(
        _observations,
        'O',
        force: force,
        demo: () => demo.observations(now),
        live: _repository.observations,
      );
      if (visible.contains(_climate) && _observations.state.isLoading) {
        // The station list is still pending: show climate as loading until
        // the shared observation request really completes.
        _climate
          ..key = null
          ..state = DataState.loading(origin: origin);
        _notify();
      }
      tasks.add(
        visible.contains(_climate)
            ? observationsLoad.then((_) => _loadClimate(force: force))
            : observationsLoad,
      );
    }
    await Future.wait(tasks);
  }

  Future<void> _loadClimate({required bool force}) async {
    if (_disposed || !_needsClimate) return;
    if (!_observations.state.hasResult) {
      // Waits for the station list; the page shows the observation state.
      _climate
        ..key = null
        ..state = _observations.state.isLoading
            ? DataState.loading(origin: origin)
            : const DataState.idle();
      _notify();
      return;
    }
    final stationId = selectedStation?.stationId;
    if (stationId == null) {
      _climate
        ..key = 'C|none|$_county'
        ..state = DataState.success(null, origin: origin);
      _notify();
      return;
    }
    final now = _clock();
    await _load(
      _climate,
      'C|$stationId',
      force: force,
      demo: () => demo.climate(stationId, now),
      live: (auth) => _repository.climate(auth, stationId),
    );
  }

  Future<void> _load<T>(
    _Slot<T> slot,
    String key, {
    required bool force,
    required T Function() demo,
    required Future<T> Function(String auth) live,
  }) async {
    if (_disposed) return;
    final auth = _auth.value;
    if (auth == null) {
      slot
        ..key = key
        ..state = DataState.success(demo(), origin: DataOrigin.demo);
      _notify();
      return;
    }

    final cached = _cache[key];
    if (!force &&
        cached != null &&
        _clock().difference(cached.fetchedAt) < cacheTtl) {
      slot
        ..key = key
        ..state = DataState.success(
          cached.data as T,
          fetchedAt: cached.fetchedAt,
        );
      _notify();
      return;
    }

    // An identical in-flight request is shared (no re-entry), but callers
    // still wait for its real completion so dependants such as the climate
    // section run after the observations arrive.
    var future = _inflight[key];
    if (!(future != null && slot.key == key && slot.state.isLoading)) {
      slot
        ..key = key
        ..state = const DataState.loading();
      _notify();
    }

    final generation = _authGeneration;
    if (future == null) {
      final inflight = _inflight;
      final started = live(auth);
      future = started;
      inflight[key] = started;
      started.then<void>((_) {}, onError: (_) {}).whenComplete(() {
        if (identical(inflight[key], started)) inflight.remove(key);
      });
    }

    try {
      final data = await future as T;
      if (_disposed || generation != _authGeneration) return;
      final fetchedAt = _clock();
      _cache[key] = _CacheEntry(data, fetchedAt);
      // A 401/403 of this key wins; only a new or cleared key resets it.
      if (_authStatus != AuthStatus.rejected) {
        _authStatus = AuthStatus.verified;
      }
      if (slot.key == key) {
        slot.state = DataState.success(data, fetchedAt: fetchedAt);
      }
      _notify();
    } catch (error) {
      if (_disposed || generation != _authGeneration) return;
      final kind = error is CwaApiException
          ? error.kind
          : CwaErrorKind.invalidData;
      if (kind == CwaErrorKind.authRejected) {
        _authStatus = AuthStatus.rejected;
      }
      if (slot.key == key) {
        final snapshot = _cache[key];
        slot.state = kind != CwaErrorKind.authRejected && snapshot != null
            ? DataState.stale(
                snapshot.data as T,
                error: kind,
                fetchedAt: snapshot.fetchedAt,
              )
            : DataState.error(kind);
      }
      _notify();
    }
  }
}

class _Slot<T> {
  String? key;
  DataState<T> state = DataState<T>.idle();

  void reset() {
    key = null;
    state = DataState<T>.idle();
  }
}

class _CacheEntry {
  const _CacheEntry(this.data, this.fetchedAt);

  final Object? data;
  final DateTime fetchedAt;
}
