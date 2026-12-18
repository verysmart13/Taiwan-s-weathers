import '../../domain/models.dart';
import '../../domain/taiwan_time.dart';
import 'json_values.dart';

/// Parses W-C0033-001 `records` into county hazards. An empty `hazards`
/// array is a successful empty result.
List<WarningHazard> parseWarningHazards(Map<String, dynamic> records) {
  final hazards = <WarningHazard>[];
  for (final raw in requireList(records['location'])) {
    final location = optionalMap(raw);
    if (location == null) continue;
    final county = text(location['locationName']);
    final conditions = optionalMap(location['hazardConditions']);
    if (county == null || conditions == null) continue;
    for (final rawHazard in requireList(
      conditions['hazards'] ?? const <Object>[],
    )) {
      final hazard = optionalMap(rawHazard);
      if (hazard == null) continue;
      final info = optionalMap(hazard['info']) ?? const {};
      final valid = optionalMap(hazard['validTime']) ?? const {};
      final start = parseCwaTime(valid['startTime']);
      final end = parseCwaTime(valid['endTime']);
      final phenomena = text(info['phenomena']);
      if (start == null || end == null || phenomena == null) continue;
      hazards.add(
        WarningHazard(
          county: county,
          phenomena: phenomena,
          significance: text(info['significance']) ?? '',
          start: start,
          end: end,
        ),
      );
    }
  }
  hazards.sort((a, b) => a.start.compareTo(b.start));
  return hazards;
}

/// Parses W-C0033-002 `records` into bulletins ("最新公報"), newest first.
List<WarningBulletin> parseWarningBulletins(Map<String, dynamic> records) {
  final bulletins = <WarningBulletin>[];
  for (final raw in requireList(records['record'])) {
    final record = optionalMap(raw);
    if (record == null) continue;
    final info = optionalMap(record['datasetInfo']) ?? const {};
    final valid = optionalMap(info['validTime']) ?? const {};
    final content = optionalMap(optionalMap(record['contents'])?['content']);
    bulletins.add(
      WarningBulletin(
        title: text(info['datasetDescription']) ?? '天氣特報',
        text: text(content?['contentText']) ?? '',
        issueTime: parseCwaTime(info['issueTime']),
        updateTime: parseCwaTime(info['update']),
        validStart: parseCwaTime(valid['startTime']),
        validEnd: parseCwaTime(valid['endTime']),
      ),
    );
  }
  final epoch = DateTime.utc(1970);
  bulletins.sort(
    (a, b) => (b.issueTime ?? epoch).compareTo(a.issueTime ?? epoch),
  );
  return bulletins;
}
