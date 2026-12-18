import '../../domain/models.dart';
import '../../domain/taiwan_time.dart';
import 'json_values.dart';

/// Parses E-A0015-001 `records` into reports sorted by OriginTime, newest
/// first. Magnitude and intensity stay separate measures; intensity keeps
/// the 弱/強 distinction.
List<EarthquakeReport> parseEarthquakes(Map<String, dynamic> records) {
  final reports = <EarthquakeReport>[];
  for (final raw in requireList(records['Earthquake'])) {
    final event = optionalMap(raw);
    if (event == null) continue;
    final info = optionalMap(event['EarthquakeInfo']);
    if (info == null) continue;
    final origin = parseCwaTime(info['OriginTime']);
    if (origin == null) continue;
    final magnitude = optionalMap(info['EarthquakeMagnitude']) ?? const {};
    final areas = <ShakingArea>[];
    final intensity = optionalMap(event['Intensity']);
    for (final rawArea in requireList(
      intensity?['ShakingArea'] ?? const <Object>[],
    )) {
      final area = optionalMap(rawArea);
      if (area == null) continue;
      final label = text(area['AreaIntensity']) ?? '';
      areas.add(
        ShakingArea(
          description: text(area['AreaDesc']) ?? '',
          county: text(area['CountyName']) ?? '',
          intensityText: label,
          intensity: SeismicIntensity.fromLabel(label),
        ),
      );
    }
    SeismicIntensity? maxIntensity;
    for (final area in areas) {
      final level = area.intensity;
      if (level != null &&
          (maxIntensity == null || level.index > maxIntensity.index)) {
        maxIntensity = level;
      }
    }
    final rawNumber = event['EarthquakeNo'];
    reports.add(
      EarthquakeReport(
        number: rawNumber is int ? rawNumber : number(rawNumber)?.round(),
        originTime: origin,
        location: text(optionalMap(info['Epicenter'])?['Location']) ?? '',
        reportContent: text(event['ReportContent']) ?? '',
        magnitude: number(magnitude['MagnitudeValue']),
        magnitudeType: text(magnitude['MagnitudeType']) ?? '',
        depthKm: number(info['FocalDepth']),
        areas: areas,
        maxIntensity: maxIntensity,
      ),
    );
  }
  reports.sort((a, b) => b.originTime.compareTo(a.originTime));
  return reports;
}
