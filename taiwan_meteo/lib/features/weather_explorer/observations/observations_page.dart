import 'package:flutter/material.dart';

import '../app/weather_controller.dart';
import '../domain/dataset_catalog.dart';
import '../domain/models.dart';
import '../domain/taiwan_time.dart';
import '../shared_widgets/charts.dart';
import '../shared_widgets/dialog_trigger_button.dart';
import '../shared_widgets/layout.dart';
import '../shared_widgets/section_card.dart';
import '../shared_widgets/station_selector.dart';
import '../shared_widgets/theme.dart';
import '../shared_widgets/value_table_dialog.dart';

/// 觀測: O-A0003-001 station values and a same-time comparison.
class ObservationsPage extends StatelessWidget {
  const ObservationsPage({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  final WeatherController controller;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SectionCard<List<StationObservation>>(
      title: '${c.county} 測站觀測',
      dataset: CwaDatasets.observations,
      state: c.observations,
      origin: c.origin,
      isEmpty: (_) => c.selectedStation == null,
      emptyText: '此縣市無可用測站',
      dataTime: (_) {
        final time = c.selectedStation?.obsTime;
        return time == null ? null : '觀測 ${formatTaiwanFullDateTime(time)}';
      },
      onRetry: c.refresh,
      onOpenSettings: onOpenSettings,
      builder: (context, _) => _ObservationBody(controller: c),
    );
  }
}

class _ObservationBody extends StatelessWidget {
  const _ObservationBody({required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    final station = controller.selectedStation!;
    final comparable = controller.comparableStations;
    final time = station.obsTime;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StationSelector(controller: controller),
        const SizedBox(height: Gap.m),
        Text(
          '觀測時間 ${time == null ? '缺漏' : formatTaiwanFullDateTime(time)}',
          key: const ValueKey('obs-time'),
        ),
        if (controller.isObservationOld(station)) ...[
          const SizedBox(height: Gap.s),
          const NoticeText('觀測資料較舊（超過 30 分鐘）'),
        ],
        const SizedBox(height: Gap.m),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            MetricTile(
              key: const ValueKey('metric-temperature'),
              label: '氣溫',
              value: station.temperature.describe(unit: '°C'),
            ),
            MetricTile(
              key: const ValueKey('metric-humidity'),
              label: '相對濕度',
              value: station.humidity.describe(digits: 0, unit: '%'),
            ),
            MetricTile(
              key: const ValueKey('metric-wind'),
              label: '風速',
              value: station.windSpeed.describe(unit: ' m/s'),
            ),
            MetricTile(
              key: const ValueKey('metric-rain'),
              label: '今日累積雨量',
              value: station.precipitation.describe(unit: ' mm'),
            ),
            MetricTile(
              key: const ValueKey('metric-pressure'),
              label: '氣壓',
              value: station.pressure.describe(unit: ' hPa'),
            ),
          ],
        ),
        const SizedBox(height: Gap.xl),
        Text('同時刻測站氣溫比較', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Gap.s),
        if (comparable.length <= 1)
          const Padding(
            padding: EdgeInsets.only(bottom: Gap.s),
            child: Text('沒有其他與目前測站同一觀測時刻且有有效氣溫的測站，僅列出目前測站。'),
          ),
        ValueBarChart(
          data: [
            for (final s in comparable.isEmpty ? [station] : comparable)
              BarDatum(
                label: s.stationName,
                value: s.temperature.value,
                valueText: s.temperature.describe(unit: '°C'),
                highlighted: s.stationId == station.stationId,
              ),
          ],
        ),
        const SizedBox(height: Gap.m),
        Align(
          alignment: Alignment.centerLeft,
          child: DialogTriggerButton(
            key: const ValueKey('observation-table-button'),
            label: '查看數值表',
            icon: Icons.table_chart_outlined,
            onOpen: (context) => showValueTableDialog(
              context,
              title: '${controller.county} 測站數值表（UTC+8）',
              columns: const ['測站', '觀測時間', '氣溫', '相對濕度', '風速', '累積雨量', '氣壓'],
              rows: [
                for (final s in controller.countyStations)
                  [
                    '${s.stationName}（${s.stationId}）',
                    s.obsTime == null ? '缺漏' : formatTaiwanDateTime(s.obsTime!),
                    s.temperature.describe(unit: '°C'),
                    s.humidity.describe(digits: 0, unit: '%'),
                    s.windSpeed.describe(unit: ' m/s'),
                    s.precipitation.describe(unit: ' mm'),
                    s.pressure.describe(unit: ' hPa'),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
