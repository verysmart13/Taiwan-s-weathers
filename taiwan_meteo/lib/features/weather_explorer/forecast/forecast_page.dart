import 'package:flutter/material.dart';

import '../app/weather_controller.dart';
import '../catalog/product_entry_card.dart';
import '../domain/dataset_catalog.dart';
import '../domain/models.dart';
import '../domain/taiwan_time.dart';
import '../shared_widgets/charts.dart';
import '../shared_widgets/dialog_trigger_button.dart';
import '../shared_widgets/layout.dart';
import '../shared_widgets/percentage_gauge.dart';
import '../shared_widgets/section_card.dart';
import '../shared_widgets/theme.dart';
import '../shared_widgets/value_table_dialog.dart';

/// 預報: F-C0032-001 periods plus the marine/tide official entry.
class ForecastPage extends StatefulWidget {
  const ForecastPage({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  final WeatherController controller;
  final VoidCallback onOpenSettings;

  @override
  State<ForecastPage> createState() => _ForecastPageState();
}

class _ForecastPageState extends State<ForecastPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return SectionList(
      children: [
        SegmentTabs(
          labels: const ['36小時預報', '海面／潮汐'],
          selected: _tab,
          onChanged: (tab) => setState(() => _tab = tab),
        ),
        if (_tab == 1)
          const ProductEntryCard(entry: CwaProductEntries.marine)
        else
          SectionCard<List<ForecastPeriod>>(
            title: '${c.county} 今明36小時預報',
            dataset: CwaDatasets.forecast,
            state: c.forecast,
            origin: c.origin,
            isEmpty: (_) => c.upcomingForecast.isEmpty,
            emptyText: '這個範圍沒有預報資料',
            dataTime: (_) {
              final periods = c.upcomingForecast;
              if (periods.isEmpty) return null;
              return '有效 ${formatTaiwanRange(periods.first.start, periods.last.end)}';
            },
            onRetry: c.refresh,
            onOpenSettings: widget.onOpenSettings,
            builder: (context, _) => _ForecastBody(controller: c),
          ),
      ],
    );
  }
}

String _rangeText(ForecastPeriod p) =>
    p.minTemperature == null || p.maxTemperature == null
    ? '溫度缺漏'
    : '${formatDegrees(p.minTemperature!)}–${formatDegrees(p.maxTemperature!)}°C';

class _ForecastBody extends StatelessWidget {
  const _ForecastBody({required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    final periods = controller.upcomingForecast;
    final selected = controller.selectedForecastPeriod!;
    final selectedIndex = periods.indexOf(selected);
    final range = formatTaiwanRange(selected.start, selected.end);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '點選時段查看詳情；時段依氣象署提供的起訖時間，不一定為 12 小時。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: Gap.m),
        TemperatureRangeChart(
          ranges: [
            for (final p in periods)
              TemperatureRange(
                label: formatTaiwanRange(p.start, p.end),
                min: p.minTemperature,
                max: p.maxTemperature,
              ),
          ],
          selectedIndex: selectedIndex,
          onSelect: controller.selectForecastPeriod,
        ),
        const SizedBox(height: Gap.m),
        Align(
          alignment: Alignment.centerLeft,
          child: DialogTriggerButton(
            key: const ValueKey('forecast-table-button'),
            label: '查看數值表',
            icon: Icons.table_chart_outlined,
            onOpen: (context) => showValueTableDialog(
              context,
              title: '${controller.county} 預報數值表（UTC+8）',
              columns: const ['時段', '天氣', '溫度', '降雨機率'],
              rows: [
                for (final p in periods)
                  [
                    formatTaiwanRange(p.start, p.end),
                    p.weather ?? '缺漏',
                    _rangeText(p),
                    p.pop == null ? '缺漏' : '${p.pop}%',
                  ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Gap.l),
        Container(
          key: const ValueKey('forecast-detail'),
          padding: const EdgeInsets.all(Gap.l),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ResponsiveColumns(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('選取時段 $range', key: const ValueKey('detail-range')),
                  const SizedBox(height: Gap.s),
                  Text(
                    selected.weather ?? '天氣描述缺漏',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '溫度 ${_rangeText(selected)}',
                    key: const ValueKey('detail-temperature'),
                  ),
                  if (selected.comfort != null) Text('舒適度 ${selected.comfort}'),
                ],
              ),
              PercentageGauge(
                key: const ValueKey('detail-pop'),
                title: '降雨機率',
                value: selected.pop?.toDouble(),
                color: AppColors.blue,
                descriptor: selected.pop == null
                    ? null
                    : popDescriptor(selected.pop!),
                caption: '有效 $range',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
