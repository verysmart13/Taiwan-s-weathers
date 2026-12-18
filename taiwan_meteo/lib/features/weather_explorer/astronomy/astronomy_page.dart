import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/weather_controller.dart';
import '../domain/dataset_catalog.dart';
import '../domain/models.dart';
import '../shared_widgets/section_card.dart';
import '../shared_widgets/theme.dart';

/// 天文: A-B0062-001 sunrise/sunset for the county and today's Taiwan date.
class AstronomyPage extends StatelessWidget {
  const AstronomyPage({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  final WeatherController controller;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SectionCard<SunTimes?>(
      title: '${c.county} 日出日沒',
      dataset: CwaDatasets.astronomy,
      state: c.astronomy,
      origin: c.origin,
      isEmpty: (data) => data == null,
      emptyText: '查無${c.county} ${c.taiwanToday} 的日出日沒資料',
      dataTime: (data) => data?.date,
      onRetry: c.refresh,
      onOpenSettings: onOpenSettings,
      builder: (context, data) {
        final sun = data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${sun.county}　${sun.date}（UTC+8）'),
            const SizedBox(height: Gap.m),
            const ExcludeSemantics(
              child: SizedBox(
                height: 110,
                width: double.infinity,
                child: CustomPaint(painter: _SunArcPainter()),
              ),
            ),
            const SizedBox(height: Gap.m),
            Wrap(
              spacing: Gap.xxxl,
              runSpacing: Gap.m,
              children: [
                _SunTime(
                  key: const ValueKey('sunrise'),
                  label: '日出',
                  time: sun.sunrise,
                ),
                _SunTime(
                  key: const ValueKey('sunset'),
                  label: '日沒',
                  time: sun.sunset,
                ),
              ],
            ),
            const SizedBox(height: Gap.s),
            Text(
              '弧線僅為示意，不代表太陽實際位置。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

class _SunTime extends StatelessWidget {
  const _SunTime({super.key, required this.label, required this.time});

  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label $time',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(
            time,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w600,
              fontFeatures: tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _SunArcPainter extends CustomPainter {
  const _SunArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final baseline = size.height - 8;
    final radius = math.min(size.width / 2 - 16, baseline - 8);
    if (radius <= 0) return;
    final center = Offset(size.width / 2, baseline);
    canvas.drawLine(
      Offset(center.dx - radius - 12, baseline),
      Offset(center.dx + radius + 12, baseline),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 2,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = AppColors.orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_SunArcPainter oldDelegate) => false;
}
