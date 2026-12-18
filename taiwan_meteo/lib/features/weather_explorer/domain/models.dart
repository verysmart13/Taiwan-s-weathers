/// Business models for the weather explorer. They never hold credentials.
library;

/// How an observed value should be read.
enum ReadingFlag {
  /// A valid numeric value.
  value,

  /// Missing or instrument failure (X, -99, out-of-range).
  missing,

  /// Precipitation trace (T) – not a number.
  trace,

  /// Precipitation -98: no precipitation for six consecutive hours.
  noRainSixHours,
}

/// An observed or statistical value that keeps CWA special codes intact.
class Reading {
  const Reading.value(double this.value) : flag = ReadingFlag.value;
  const Reading.missing() : value = null, flag = ReadingFlag.missing;
  const Reading.trace() : value = null, flag = ReadingFlag.trace;
  const Reading.noRainSixHours()
    : value = null,
      flag = ReadingFlag.noRainSixHours;

  final double? value;
  final ReadingFlag flag;

  bool get hasValue => flag == ReadingFlag.value;

  /// Text for display; [digits] fraction digits; [unit] appended to values.
  String describe({int digits = 1, String unit = ''}) => switch (flag) {
    ReadingFlag.value => '${value!.toStringAsFixed(digits)}$unit',
    ReadingFlag.missing => '缺漏',
    ReadingFlag.trace => '雨跡',
    ReadingFlag.noRainSixHours => '連續6小時無降水',
  };

  @override
  bool operator ==(Object other) =>
      other is Reading && other.flag == flag && other.value == value;

  @override
  int get hashCode => Object.hash(flag, value);

  @override
  String toString() => 'Reading(${describe()})';
}

/// One F-C0032-001 period, joined by its (start, end) range.
class ForecastPeriod {
  const ForecastPeriod({
    required this.start,
    required this.end,
    this.weather,
    this.pop,
    this.minTemperature,
    this.maxTemperature,
    this.comfort,
  });

  final DateTime start;
  final DateTime end;
  final String? weather;

  /// Probability of precipitation 0–100, or null when missing.
  final int? pop;
  final double? minTemperature;
  final double? maxTemperature;
  final String? comfort;
}

/// One O-A0003-001 station observation.
class StationObservation {
  const StationObservation({
    required this.stationId,
    required this.stationName,
    required this.county,
    this.town = '',
    this.obsTime,
    this.weather,
    this.temperature = const Reading.missing(),
    this.humidity = const Reading.missing(),
    this.windSpeed = const Reading.missing(),
    this.pressure = const Reading.missing(),
    this.precipitation = const Reading.missing(),
  });

  final String stationId;
  final String stationName;
  final String county;
  final String town;
  final DateTime? obsTime;
  final String? weather;

  /// °C.
  final Reading temperature;

  /// Percent 0–100.
  final Reading humidity;

  /// m/s.
  final Reading windSpeed;

  /// hPa.
  final Reading pressure;

  /// mm accumulated today (`Now.Precipitation`).
  final Reading precipitation;
}

/// One W-C0033-001 county hazard with its valid time.
class WarningHazard {
  const WarningHazard({
    required this.county,
    required this.phenomena,
    required this.significance,
    required this.start,
    required this.end,
  });

  final String county;
  final String phenomena;
  final String significance;
  final DateTime start;
  final DateTime end;

  String get title => '$phenomena$significance';

  /// Start inclusive, end exclusive.
  bool isActiveAt(DateTime now) => !now.isBefore(start) && now.isBefore(end);
}

/// One W-C0033-002 bulletin ("最新公報"); not a county-active warning.
class WarningBulletin {
  const WarningBulletin({
    required this.title,
    required this.text,
    this.issueTime,
    this.updateTime,
    this.validStart,
    this.validEnd,
  });

  final String title;
  final String text;
  final DateTime? issueTime;
  final DateTime? updateTime;
  final DateTime? validStart;
  final DateTime? validEnd;
}

/// CWA seismic intensity scale, in increasing order.
enum SeismicIntensity {
  level0('0級'),
  level1('1級'),
  level2('2級'),
  level3('3級'),
  level4('4級'),
  level5Lower('5弱'),
  level5Upper('5強'),
  level6Lower('6弱'),
  level6Upper('6強'),
  level7('7級');

  const SeismicIntensity(this.label);

  final String label;

  static SeismicIntensity? fromLabel(Object? raw) {
    if (raw is! String) return null;
    final text = raw.trim();
    for (final level in values) {
      if (level.label == text) return level;
    }
    return null;
  }
}

/// One shaking area of an earthquake report.
class ShakingArea {
  const ShakingArea({
    required this.description,
    required this.county,
    required this.intensityText,
    this.intensity,
  });

  final String description;
  final String county;
  final String intensityText;
  final SeismicIntensity? intensity;
}

/// One E-A0015-001 earthquake report.
class EarthquakeReport {
  const EarthquakeReport({
    required this.originTime,
    required this.location,
    required this.reportContent,
    this.number,
    this.magnitude,
    this.magnitudeType = '',
    this.depthKm,
    this.areas = const [],
    this.maxIntensity,
  });

  final int? number;
  final DateTime originTime;
  final String location;
  final String reportContent;
  final double? magnitude;
  final String magnitudeType;
  final double? depthKm;
  final List<ShakingArea> areas;
  final SeismicIntensity? maxIntensity;
}

/// One C-B0024-001 daily air temperature statistic.
class ClimateDay {
  const ClimateDay({
    required this.date,
    this.mean = const Reading.missing(),
    this.maximum = const Reading.missing(),
    this.minimum = const Reading.missing(),
  });

  /// `yyyy-MM-dd` as provided by CWA.
  final String date;
  final Reading mean;
  final Reading maximum;
  final Reading minimum;
}

/// Daily statistics of one station.
class ClimateSeries {
  const ClimateSeries({
    required this.stationId,
    required this.stationName,
    required this.days,
  });

  final String stationId;
  final String stationName;
  final List<ClimateDay> days;
}

/// A-B0062-001 sunrise/sunset of one county on one date.
class SunTimes {
  const SunTimes({
    required this.county,
    required this.date,
    required this.sunrise,
    required this.sunset,
  });

  final String county;

  /// `yyyy-MM-dd`.
  final String date;

  /// `HH:mm` in UTC+8.
  final String sunrise;
  final String sunset;
}
