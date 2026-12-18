import 'package:flutter/material.dart';

import '../app/data_state.dart';
import '../app/weather_controller.dart';
import '../domain/dataset_catalog.dart';
import '../domain/models.dart';
import '../shared_widgets/charts.dart';
import '../shared_widgets/dialog_trigger_button.dart';
import '../shared_widgets/layout.dart';
import '../shared_widgets/section_card.dart';
import '../shared_widgets/station_selector.dart';
import '../shared_widgets/theme.dart';
import '../shared_widgets/value_table_dialog.dart';

/// 氣候: C-B0024-001 daily Mean of the selected observation station.
class ClimatePage extends StatelessWidget {
  const ClimatePage({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  final WeatherController controller;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final stationsFailed =
        c.observations.status == LoadStatus.error &&
        c.climate.status == LoadStatus.idle;
    return SectionList(
      children: [
        SectionCard<List<StationObservation>>(
          title: '${c.county} 測站',
          dataset: CwaDatasets.observations,
          state: c.observations,
          origin: c.origin,
          isEmpty: (_) => c.selectedStation == null,
          emptyText: '此縣市無可用測站',
          onRetry: c.refresh,
          onOpenSettings: onOpenSettings,
          builder: (context, _) => StationSelector(controller: c),
        ),
        if (stationsFailed)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(Gap.xl),
              child: Text('無法取得測站清單，因此暫時無法查詢氣候資料。'),
            ),
          )
        else
          SectionCard<ClimateSeries?>(
            key: const ValueKey('climate-section'),
            title: '近期每日平均氣溫',
            dataset: CwaDatasets.climate,
            state: c.climate,
            origin: c.origin,
            isEmpty: (data) => data == null || data.days.isEmpty,
            emptyText: '此測站沒有可用的每日統計資料',
            dataTime: (data) => data == null || data.days.isEmpty
                ? null
                : '${data.days.first.date}～${data.days.last.date}',
            onRetry: c.refresh,
            onOpenSettings: onOpenSettings,
            builder: (context, data) => _ClimateBody(series: data!),
          ),
      ],
    );
  }
}

class _ClimateBody extends StatelessWidget {
  const _ClimateBody({required this.series});

  final ClimateSeries series;

  @override
  Widget build(BuildContext context) {
    final days = series.days;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('測站 ${series.stationName}（${series.stationId}）'),
        Text(
          '期間 ${days.first.date}～${days.last.date}（${days.length} 筆）',
          key: const ValueKey('climate-period'),
        ),
        const SizedBox(height: Gap.s),
        Text(
          '使用氣象署每日統計的平均氣溫（daily.Mean）；有幾筆顯示幾筆，不由逐時資料另行計算。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: Gap.m),
        ValueBarChart(
          data: [
            for (final day in days)
              BarDatum(
                label: day.date,
                value: day.mean.value,
                valueText: '平均 ${day.mean.describe(unit: '°C')}',
              ),
          ],
        ),
        const SizedBox(height: Gap.m),
        Align(
          alignment: Alignment.centerLeft,
          child: DialogTriggerButton(
            key: const ValueKey('climate-table-button'),
            label: '查看數值表',
            icon: Icons.table_chart_outlined,
            onOpen: (context) => showValueTableDialog(
              context,
              title: '${series.stationName} 每日氣溫統計',
              columns: const ['日期', '平均', '最高', '最低'],
              rows: [
                for (final day in days)
                  [
                    day.date,
                    day.mean.describe(unit: '°C'),
                    day.maximum.describe(unit: '°C'),
                    day.minimum.describe(unit: '°C'),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
