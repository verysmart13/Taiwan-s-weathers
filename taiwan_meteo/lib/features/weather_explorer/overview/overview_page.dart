import 'package:flutter/material.dart';

import '../app/weather_controller.dart';
import '../domain/dataset_catalog.dart';
import '../domain/models.dart';
import '../domain/taiwan_time.dart';
import '../shared_widgets/layout.dart';
import '../shared_widgets/percentage_gauge.dart';
import '../shared_widgets/section_card.dart';
import '../shared_widgets/theme.dart';

/// "天氣總覽": an app aggregate of observation, forecast, warnings and sun.
class OverviewPage extends StatelessWidget {
  const OverviewPage({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  final WeatherController controller;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final observation = SectionCard<List<StationObservation>>(
      key: const ValueKey('overview-observation'),
      title: '目前觀測',
      dataset: CwaDatasets.observations,
      state: c.observations,
      origin: c.origin,
      dark: true,
      isEmpty: (_) => c.selectedStation == null,
      emptyText: '此縣市無可用測站',
      dataTime: (_) => _obsTimeText(c.selectedStation),
      onRetry: c.refresh,
      onOpenSettings: onOpenSettings,
      builder: (context, _) => _CurrentObservation(controller: c),
    );
    final humidity = SectionCard<List<StationObservation>>(
      key: const ValueKey('overview-humidity'),
      title: '相對濕度',
      dataset: CwaDatasets.observations,
      state: c.observations,
      origin: c.origin,
      isEmpty: (_) => c.selectedStation == null,
      emptyText: '此縣市無可用測站',
      dataTime: (_) => _obsTimeText(c.selectedStation),
      onRetry: c.refresh,
      onOpenSettings: onOpenSettings,
      builder: (context, _) {
        final station = c.selectedStation!;
        final value = station.humidity.value;
        return PercentageGauge(
          title: '濕度',
          value: value,
          color: AppColors.teal,
          descriptor: value == null ? null : humidityDescriptor(value),
          caption:
              '${station.stationName}測站，觀測 ${_obsTimeText(station) ?? '時間缺漏'}',
        );
      },
    );
    final forecast = SectionCard<List<ForecastPeriod>>(
      key: const ValueKey('overview-forecast'),
      title: '縣市預報',
      dataset: CwaDatasets.forecast,
      state: c.forecast,
      origin: c.origin,
      isEmpty: (_) => c.upcomingForecast.isEmpty,
      emptyText: '這個範圍沒有預報資料',
      dataTime: (_) {
        final first = c.upcomingForecast.firstOrNull;
        return first == null ? null : formatTaiwanRange(first.start, first.end);
      },
      onRetry: c.refresh,
      onOpenSettings: onOpenSettings,
      builder: (context, _) {
        final period = c.upcomingForecast.first;
        final range = formatTaiwanRange(period.start, period.end);
        final pop = period.pop;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('有效期間 $range'),
            const SizedBox(height: Gap.s),
            Text(
              period.weather ?? '天氣描述缺漏',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              period.minTemperature == null || period.maxTemperature == null
                  ? '溫度缺漏'
                  : '${period.minTemperature!.round()}–'
                        '${period.maxTemperature!.round()}°C',
            ),
            const SizedBox(height: Gap.l),
            PercentageGauge(
              title: '降雨機率',
              value: pop?.toDouble(),
              color: AppColors.blue,
              descriptor: pop == null ? null : popDescriptor(pop),
              caption: '有效 $range',
            ),
          ],
        );
      },
    );
    final warnings = SectionCard<List<WarningHazard>>(
      key: const ValueKey('overview-warnings'),
      title: '${c.county}警特報',
      dataset: CwaDatasets.warnings,
      state: c.warnings,
      origin: c.origin,
      isEmpty: (_) => c.activeWarningsFor(c.county).isEmpty,
      emptyText: '目前${c.county}沒有生效中的警特報',
      onRetry: c.refresh,
      onOpenSettings: onOpenSettings,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final hazard in c.activeWarningsFor(c.county))
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.s),
              child: NoticeText(
                '${hazard.title}　有效 ${formatTaiwanRange(hazard.start, hazard.end)}'
                '${c.isLive ? '' : '（示範・非真實警特報）'}',
              ),
            ),
        ],
      ),
    );
    final sun = SectionCard<SunTimes?>(
      key: const ValueKey('overview-sun'),
      title: '日出日沒',
      dataset: CwaDatasets.astronomy,
      state: c.astronomy,
      origin: c.origin,
      isEmpty: (data) => data == null,
      emptyText: '查無${c.county} ${c.taiwanToday} 的日出日沒資料',
      dataTime: (data) => data?.date,
      onRetry: c.refresh,
      onOpenSettings: onOpenSettings,
      builder: (context, data) => Text(
        '${data!.date}　日出 ${data.sunrise}・日沒 ${data.sunset}',
        style: const TextStyle(fontFeatures: tabularFigures),
      ),
    );
    return SectionList(
      children: [
        ResponsiveColumns(children: [observation, warnings]),
        ResponsiveColumns(children: [forecast, humidity]),
        sun,
      ],
    );
  }
}

String? _obsTimeText(StationObservation? station) {
  final time = station?.obsTime;
  return time == null ? null : formatTaiwanFullDateTime(time);
}

class _CurrentObservation extends StatelessWidget {
  const _CurrentObservation({required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    final station = controller.selectedStation!;
    final temperature = station.temperature;
    final old = controller.isObservationOld(station);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          label: '目前氣溫 ${temperature.describe(unit: '°C')}',
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              temperature.describe(unit: '°C'),
              key: const ValueKey('hero-temperature'),
              style: const TextStyle(
                fontSize: 70,
                fontWeight: FontWeight.w300,
                color: Colors.white,
                fontFeatures: tabularFigures,
              ),
            ),
          ),
        ),
        if (station.weather != null)
          Text(station.weather!, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: Gap.s),
        Text(
          '${station.stationName}測站（${station.stationId}）',
          key: const ValueKey('hero-station'),
        ),
        Text(
          '觀測時間 ${_obsTimeText(station) ?? '缺漏'}',
          key: const ValueKey('hero-obs-time'),
        ),
        if (old) ...[
          const SizedBox(height: Gap.s),
          const NoticeText('觀測資料較舊（超過 30 分鐘）'),
        ],
      ],
    );
  }
}
