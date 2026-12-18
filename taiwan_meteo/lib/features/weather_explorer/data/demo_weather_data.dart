import '../domain/models.dart';
import '../domain/taiwan_time.dart';

/// Clearly-labelled demo content shown while no Authorization is applied.
///
/// Covers the four original preview cities. Values are illustrative and are
/// never mixed into live API results.
class DemoWeatherData {
  const DemoWeatherData();

  static const List<String> counties = ['臺北市', '臺中市', '高雄市', '花蓮縣'];

  static const Map<String, List<(String, String, double, double)>> _stations = {
    // county: (StationId, name, °C, RH%)
    '臺北市': [
      ('466920', '臺北', 18.4, 78),
      ('C0A9C0', '天母', 17.6, 82),
      ('C0AC70', '信義', 18.9, 75),
    ],
    '臺中市': [('467490', '臺中', 21.6, 68), ('C0F9A0', '大坑', 20.4, 72)],
    '高雄市': [('467441', '高雄', 25.3, 72), ('C0V250', '鳳山', 25.8, 70)],
    '花蓮縣': [('466990', '花蓮', 20.2, 80), ('C0T960', '鳳林', 19.6, 84)],
  };

  static const Map<String, List<(String, int, int, int)>> _forecast = {
    // county: (Wx, MinT, MaxT, PoP)
    '臺北市': [('短暫陣雨', 15, 19, 70), ('陰短暫雨', 14, 17, 60), ('多雲時陰', 15, 20, 40)],
    '臺中市': [('多雲', 17, 24, 10), ('晴時多雲', 15, 19, 0), ('晴時多雲', 16, 25, 10)],
    '高雄市': [('晴時多雲', 21, 28, 0), ('多雲', 19, 23, 10), ('晴時多雲', 20, 28, 0)],
    '花蓮縣': [('多雲短暫雨', 18, 22, 40), ('陰短暫雨', 17, 20, 50), ('多雲', 18, 23, 30)],
  };

  static const Map<String, (String, String)> _sun = {
    '臺北市': ('06:33', '17:08'),
    '臺中市': ('06:36', '17:16'),
    '高雄市': ('06:35', '17:22'),
    '花蓮縣': ('06:28', '17:09'),
  };

  DateTime _taiwanMidnight(DateTime now) {
    final wall = taiwanWallClock(now);
    return DateTime.utc(wall.year, wall.month, wall.day).subtract(taiwanOffset);
  }

  /// Three 12-hour demo periods starting with the one that contains [now].
  List<ForecastPeriod> forecast(String county, DateTime now) {
    final values = _forecast[county];
    if (values == null) return const [];
    final midnight = _taiwanMidnight(now);
    var start = midnight.subtract(const Duration(hours: 6));
    while (!start.add(const Duration(hours: 12)).isAfter(now)) {
      start = start.add(const Duration(hours: 12));
    }
    return [
      for (var i = 0; i < values.length; i++)
        ForecastPeriod(
          start: start.add(Duration(hours: 12 * i)),
          end: start.add(Duration(hours: 12 * (i + 1))),
          weather: values[i].$1,
          minTemperature: values[i].$2.toDouble(),
          maxTemperature: values[i].$3.toDouble(),
          pop: values[i].$4,
        ),
    ];
  }

  List<StationObservation> observations(DateTime now) {
    final utc = now.toUtc();
    final obsTime = DateTime.utc(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute - utc.minute % 10,
    );
    return [
      for (final entry in _stations.entries)
        for (final (index, station) in entry.value.indexed)
          StationObservation(
            stationId: station.$1,
            stationName: station.$2,
            county: entry.key,
            obsTime: obsTime,
            weather: index == 0 ? '多雲' : null,
            temperature: Reading.value(station.$3),
            humidity: Reading.value(station.$4),
            windSpeed: Reading.value(2.4 + index),
            pressure: Reading.value(1016.2 - index),
            precipitation: index == 1
                ? const Reading.trace()
                : const Reading.value(0),
          ),
    ]..sort((a, b) => a.stationId.compareTo(b.stationId));
  }

  DateTime _hour(DateTime now) {
    final utc = now.toUtc();
    return DateTime.utc(utc.year, utc.month, utc.day, utc.hour);
  }

  List<WarningHazard> warnings(DateTime now) {
    final hour = _hour(now);
    return [
      WarningHazard(
        county: '臺北市',
        phenomena: '大雨',
        significance: '特報',
        start: hour.subtract(const Duration(hours: 2)),
        end: hour.add(const Duration(hours: 10)),
      ),
    ];
  }

  List<WarningBulletin> bulletins(DateTime now) {
    final hour = _hour(now);
    return [
      WarningBulletin(
        title: '大雨特報（示範）',
        text: '示範公報：東北季風影響，北部地區有局部大雨發生的機率。此為示範文字，非真實警特報。',
        issueTime: hour.subtract(const Duration(hours: 2)),
        updateTime: hour.subtract(const Duration(hours: 2)),
        validStart: hour.subtract(const Duration(hours: 2)),
        validEnd: hour.add(const Duration(hours: 10)),
      ),
    ];
  }

  List<EarthquakeReport> earthquakes(DateTime now) {
    final midnight = _taiwanMidnight(now);
    return [
      EarthquakeReport(
        originTime: midnight.subtract(const Duration(hours: 14, minutes: 18)),
        location: '花蓮縣政府東方 25.0 公里（示範）',
        reportContent: '示範地震報告：花蓮縣近海發生規模4.1有感地震，最大震度花蓮縣3級。此為示範資料。',
        magnitude: 4.1,
        magnitudeType: '芮氏規模',
        depthKm: 18.2,
        maxIntensity: SeismicIntensity.level3,
        areas: const [
          ShakingArea(
            description: '花蓮縣地區',
            county: '花蓮縣',
            intensityText: '3級',
            intensity: SeismicIntensity.level3,
          ),
          ShakingArea(
            description: '宜蘭縣地區',
            county: '宜蘭縣',
            intensityText: '2級',
            intensity: SeismicIntensity.level2,
          ),
        ],
      ),
      EarthquakeReport(
        originTime: midnight.subtract(const Duration(days: 3, hours: 5)),
        location: '臺東縣政府北方 40.2 公里（示範）',
        reportContent: '示範地震報告：臺東縣發生規模3.6有感地震，最大震度臺東縣2級。此為示範資料。',
        magnitude: 3.6,
        magnitudeType: '芮氏規模',
        depthKm: 9.8,
        maxIntensity: SeismicIntensity.level2,
        areas: const [
          ShakingArea(
            description: '臺東縣地區',
            county: '臺東縣',
            intensityText: '2級',
            intensity: SeismicIntensity.level2,
          ),
        ],
      ),
    ];
  }

  ClimateSeries? climate(String stationId, DateTime now) {
    for (final entry in _stations.entries) {
      for (final station in entry.value) {
        if (station.$1 != stationId) continue;
        final midnight = _taiwanMidnight(now);
        final offsets = [-1.2, -0.4, 0.3, 1.1, 0.6, -0.8, 0.2];
        return ClimateSeries(
          stationId: stationId,
          stationName: station.$2,
          days: [
            for (var i = 0; i < offsets.length; i++)
              ClimateDay(
                date: taiwanDateString(
                  midnight.subtract(Duration(days: offsets.length - i)),
                ),
                mean: Reading.value(station.$3 - 1 + offsets[i]),
              ),
          ],
        );
      }
    }
    return null;
  }

  SunTimes? astronomy(String county, String date) {
    final sun = _sun[county];
    if (sun == null) return null;
    return SunTimes(
      county: county,
      date: date,
      sunrise: sun.$1,
      sunset: sun.$2,
    );
  }
}
