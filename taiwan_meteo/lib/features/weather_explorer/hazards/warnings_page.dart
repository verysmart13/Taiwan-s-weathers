import 'package:flutter/material.dart';

import '../app/weather_controller.dart';
import '../domain/dataset_catalog.dart';
import '../domain/models.dart';
import '../domain/taiwan_time.dart';
import '../shared_widgets/layout.dart';
import '../shared_widgets/section_card.dart';
import '../shared_widgets/theme.dart';

/// 天氣警特報: active W-C0033-001 hazards and the separate W-C0033-002
/// "最新公報" (which may be a lifting notice and is never merged).
class WarningsPage extends StatelessWidget {
  const WarningsPage({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  final WeatherController controller;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scope = c.warningsNationwide ? '全臺' : c.county;
    return SectionList(
      children: [
        SegmentTabs(
          labels: const ['本縣市', '全臺'],
          selected: c.warningsNationwide ? 1 : 0,
          onChanged: (index) => c.setWarningsNationwide(index == 1),
        ),
        SectionCard<List<WarningHazard>>(
          key: const ValueKey('active-warnings'),
          title: '$scope生效中的警特報',
          dataset: CwaDatasets.warnings,
          state: c.warnings,
          origin: c.origin,
          isEmpty: (_) => c.activeWarnings.isEmpty,
          emptyText: '目前$scope沒有生效中的警特報',
          onRetry: c.refresh,
          onOpenSettings: onOpenSettings,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final hazard in c.activeWarnings)
                _HazardTile(hazard: hazard, demo: !c.isLive),
            ],
          ),
        ),
        SectionCard<List<WarningBulletin>>(
          key: const ValueKey('latest-bulletins'),
          title: '最新公報',
          dataset: CwaDatasets.bulletins,
          state: c.bulletins,
          origin: c.origin,
          isEmpty: (data) => data.isEmpty,
          emptyText: '目前沒有公報資料',
          dataTime: (data) {
            final issue = data.firstOrNull?.issueTime;
            return issue == null
                ? null
                : '發布 ${formatTaiwanFullDateTime(issue)}';
          },
          onRetry: c.refresh,
          onOpenSettings: onOpenSettings,
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '公報依官方原文呈現，可能包含解除訊息；它不是本縣市生效中警報的判定依據。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Gap.m),
              for (final bulletin in data) _BulletinTile(bulletin: bulletin),
            ],
          ),
        ),
      ],
    );
  }
}

class _HazardTile extends StatelessWidget {
  const _HazardTile({required this.hazard, required this.demo});

  final WarningHazard hazard;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Gap.s),
      padding: const EdgeInsets.all(Gap.m),
      decoration: BoxDecoration(
        color: AppColors.amberSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${hazard.county}　${hazard.title}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.amberText,
            ),
          ),
          Text('有效時間 ${formatTaiwanRange(hazard.start, hazard.end)}'),
          if (demo)
            const Text(
              '示範・非真實警特報',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}

class _BulletinTile extends StatelessWidget {
  const _BulletinTile({required this.bulletin});

  final WarningBulletin bulletin;

  @override
  Widget build(BuildContext context) {
    final issue = bulletin.issueTime;
    final update = bulletin.updateTime;
    return Container(
      margin: const EdgeInsets.only(bottom: Gap.s),
      padding: const EdgeInsets.all(Gap.m),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bulletin.title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (issue != null) Text('發布 ${formatTaiwanFullDateTime(issue)}'),
          if (update != null) Text('更新 ${formatTaiwanFullDateTime(update)}'),
          const SizedBox(height: Gap.s),
          Text(bulletin.text.isEmpty ? '公報內文缺漏' : bulletin.text),
        ],
      ),
    );
  }
}
