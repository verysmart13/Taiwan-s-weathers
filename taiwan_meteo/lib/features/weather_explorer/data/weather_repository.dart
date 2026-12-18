import '../../../api/api.dart';
import '../domain/dataset_catalog.dart';
import '../domain/models.dart';
import 'parsers/astronomy_parser.dart';
import 'parsers/climate_parser.dart';
import 'parsers/earthquake_parser.dart';
import 'parsers/forecast_parser.dart';
import 'parsers/observation_parser.dart';
import 'parsers/warnings_parser.dart';

/// Live data access. [authorization] is passed per call and never stored.
abstract interface class WeatherRepository {
  Future<List<ForecastPeriod>> forecast(String authorization, String county);
  Future<List<StationObservation>> observations(String authorization);
  Future<List<WarningHazard>> warnings(String authorization);
  Future<List<WarningBulletin>> bulletins(String authorization);
  Future<List<EarthquakeReport>> earthquakes(String authorization);
  Future<ClimateSeries?> climate(String authorization, String stationId);
  Future<SunTimes?> astronomy(String authorization, String county, String date);
}

/// [WeatherRepository] backed by the official CWA datastore API.
class CwaWeatherRepository implements WeatherRepository {
  CwaWeatherRepository(this._api);

  final CwaApiClient _api;

  Future<Map<String, dynamic>> _records(
    CwaDatasetInfo dataset,
    String authorization, [
    Map<String, String> query = const {},
  ]) =>
      _api.fetchRecords(dataset.id, authorization: authorization, query: query);

  @override
  Future<List<ForecastPeriod>> forecast(
    String authorization,
    String county,
  ) async => parseForecast(
    await _records(CwaDatasets.forecast, authorization, {
      'locationName': county,
    }),
    county: county,
  );

  @override
  Future<List<StationObservation>> observations(String authorization) async =>
      parseObservations(
        await _records(CwaDatasets.observations, authorization),
      );

  @override
  Future<List<WarningHazard>> warnings(String authorization) async =>
      parseWarningHazards(await _records(CwaDatasets.warnings, authorization));

  @override
  Future<List<WarningBulletin>> bulletins(String authorization) async =>
      parseWarningBulletins(
        await _records(CwaDatasets.bulletins, authorization),
      );

  @override
  Future<List<EarthquakeReport>> earthquakes(String authorization) async =>
      parseEarthquakes(
        await _records(CwaDatasets.earthquakes, authorization, {'limit': '15'}),
      );

  @override
  Future<ClimateSeries?> climate(
    String authorization,
    String stationId,
  ) async => parseClimate(
    await _records(CwaDatasets.climate, authorization, {
      'StationID': stationId,
      'DataType': 'stationObsStatistics',
      'WeatherElement': 'AirTemperature',
    }),
    stationId: stationId,
  );

  @override
  Future<SunTimes?> astronomy(
    String authorization,
    String county,
    String date,
  ) async => parseSunTimes(
    await _records(CwaDatasets.astronomy, authorization, {
      'CountyName': county,
      'Date': date,
    }),
    county: county,
    date: date,
  );
}
