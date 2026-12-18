import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// 0–100 % ring with number, time and a semantic label. A missing value
/// shows "缺漏" and draws no arc (never pretends to be 0 %).
class PercentageGauge extends StatelessWidget {
  const PercentageGauge({
    super.key,
    required this.title,
    required this.value,
    required this.color,
    required this.caption,
    this.descriptor,
  });

  final String title;

  /// 0–100, or null when missing.
  final double? value;
  final Color color;

  /// Time text, e.g. the observation time or valid period.
  final String caption;

  /// Meaning label such as 降雨機會高; not conveyed by color alone.
  final String? descriptor;

  @override
  Widget build(BuildContext context) {
    final percent = value;
    final number = percent?.round();
    final label = number == null
        ? '$title 資料缺漏，$caption'
        : '$title $number%${descriptor == null ? '' : '，$descriptor'}，$caption';
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.m),
          Center(
            child: SizedBox.square(
              dimension: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RingPainter(
                        fraction: percent == null ? null : percent / 100,
                        color: color,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        number == null ? '缺漏' : '$number%',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Gap.m),
          if (descriptor != null && number != null)
            Text(
              descriptor!,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          Text(caption, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction, required this.color});

  final double? fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final track = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, track);
    final value = fraction;
    if (value == null || value <= 0) return;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * value.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.fraction != fraction || oldDelegate.color != color;
}

String popDescriptor(int pop) => pop >= 70
    ? '降雨機會高'
    : pop >= 30
    ? '可能降雨'
    : '降雨機會低';

String humidityDescriptor(double humidity) => humidity >= 70
    ? '偏濕'
    : humidity >= 40
    ? '適中'
    : '偏乾';
