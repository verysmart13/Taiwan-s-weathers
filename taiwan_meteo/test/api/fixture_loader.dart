import 'dart:convert';
import 'dart:io';

/// Reads an official CWA fixture copied under test/fixtures (see README there).
String fixtureText(String name) =>
    File('test/fixtures/cwa_weather_explorer/$name').readAsStringSync();

/// Decoded full response (success/result/records) of an official fixture.
Map<String, dynamic> fixtureJson(String datasetId) =>
    jsonDecode(fixtureText('$datasetId.json')) as Map<String, dynamic>;

/// The `records` object of an official fixture (a fresh deep copy each call,
/// so tests can apply synthetic mutations safely).
Map<String, dynamic> fixtureRecords(String datasetId) =>
    fixtureJson(datasetId)['records'] as Map<String, dynamic>;
