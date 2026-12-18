import 'package:flutter/material.dart';

import '../app/weather_controller.dart';
import '../catalog/product_entry_card.dart';
import '../domain/dataset_catalog.dart';
import '../domain/models.dart';
import '../domain/taiwan_time.dart';
import '../shared_widgets/layout.dart';
import '../shared_widgets/section_card.dart';
import '../shared_widgets/theme.dart';

/// 地震海嘯: nationwide E-A0015-001 list and the tsunami official entry.
class EarthquakePage extends StatefulWidget {
  const EarthquakePage({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  final WeatherController controller;
  final VoidCallback onOpenSettings;

  @override
  State<EarthquakePage> createState() => _EarthquakePageState();
}

class _EarthquakePageState extends State<EarthquakePage> {
  int _tab = 0;
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return SectionList(
      children: [
        SegmentTabs(
          labels: const ['地震報告', '海嘯'],
          selected: _tab,
          onChanged: (tab) => setState(() => _tab = tab),
        ),
        if (_tab == 1)
          const ProductEntryCard(entry: CwaProductEntries.tsunami)
        else
          SectionCard<List<EarthquakeReport>>(
            title: '顯著有感地震報告（全臺）',
            dataset: CwaDatasets.earthquakes,
            state: c.earthquakes,
            origin: c.origin,
            isEmpty: (data) => data.isEmpty,
            emptyText: '目前沒有地震報告',
            dataTime: (data) {
              final first = data.firstOrNull;
              return first == null
                  ? null
                  : '最新發震 ${formatTaiwanFullDateTime(first.originTime)}';
            },
            onRetry: c.refresh,
            onOpenSettings: widget.onOpenSettings,
            builder: (context, reports) {
              final index = _selected.clamp(0, reports.length - 1);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, report) in reports.indexed)
                    _QuakeTile(
                      key: ValueKey('quake-$i'),
                      report: report,
                      selected: i == index,
                      onTap: () => setState(() => _selected = i),
                    ),
                  const SizedBox(height: Gap.m),
                  _QuakeDetail(report: reports[index]),
                ],
              );
            },
          ),
      ],
    );
  }
}

String _magnitude(EarthquakeReport r) =>
    r.magnitude == null ? '規模缺漏' : '規模 ${r.magnitude!.toStringAsFixed(1)}';

String _depth(EarthquakeReport r) =>
    r.depthKm == null ? '深度缺漏' : '深度 ${r.depthKm!.toStringAsFixed(1)} 公里';

String _maxIntensity(EarthquakeReport r) =>
    '最大震度 ${r.maxIntensity?.label ?? '缺漏'}';

class _QuakeTile extends StatelessWidget {
  const _QuakeTile({
    super.key,
    required this.report,
    required this.selected,
    required this.onTap,
  });

  final EarthquakeReport report;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: minTouchTarget),
          margin: const EdgeInsets.only(bottom: Gap.s),
          padding: const EdgeInsets.all(Gap.m),
          decoration: BoxDecoration(
            color: selected ? AppColors.mint : null,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Wrap(
            spacing: Gap.m,
            runSpacing: Gap.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.s,
                  vertical: Gap.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.hero,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _magnitude(report),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(formatTaiwanFullDateTime(report.originTime)),
              Text(report.location),
              Text(_depth(report)),
              Text(_maxIntensity(report)),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuakeDetail extends StatelessWidget {
  const _QuakeDetail({required this.report});

  final EarthquakeReport report;

  @override
  Widget build(BuildContext context) {
    final wall = taiwanWallClock(report.originTime);
    final seconds = wall.second.toString().padLeft(2, '0');
    return Container(
      key: const ValueKey('quake-detail'),
      padding: const EdgeInsets.all(Gap.l),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            report.number == null ? '地震報告' : '編號 ${report.number}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            '發震時間 ${formatTaiwanFullDateTime(report.originTime)}:$seconds（UTC+8）',
          ),
          Text('震央 ${report.location}'),
          Text(
            '${report.magnitudeType.isEmpty ? '' : '${report.magnitudeType}・'}'
            '${_magnitude(report)}・${_depth(report)}・${_maxIntensity(report)}',
          ),
          const SizedBox(height: Gap.s),
          Text(report.reportContent),
          if (report.areas.isNotEmpty) ...[
            const SizedBox(height: Gap.s),
            const Text('各地震度', style: TextStyle(fontWeight: FontWeight.w700)),
            for (final area in report.areas)
              Text('${area.description}：${area.intensityText}'),
          ],
        ],
      ),
    );
  }
}
