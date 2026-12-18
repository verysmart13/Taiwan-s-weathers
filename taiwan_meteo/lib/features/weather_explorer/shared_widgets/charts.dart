import 'package:flutter/material.dart';

import 'theme.dart';

/// Axis bounds (multiples of 5, at least 10 wide) that contain every value,
/// including valid negative and high temperatures.
(double, double) temperatureAxis(Iterable<double> values) {
  if (values.isEmpty) return (10, 30);
  var low = values.first;
  var high = values.first;
  for (final value in values) {
    if (value < low) low = value;
    if (value > high) high = value;
  }
  final min = (low / 5).floorToDouble() * 5;
  var max = (high / 5).ceilToDouble() * 5;
  if (max - min < 10) max = min + 10;
  return (min, max);
}

String formatDegrees(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

class _AxisFooter extends StatelessWidget {
  const _AxisFooter({required this.min, required this.max});

  final double min;
  final double max;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Semantics(
      container: true,
      label: '溫度刻度 ${formatDegrees(min)} 至 ${formatDegrees(max)}°C',
      excludeSemantics: true,
      child: Row(
        children: [
          Flexible(
            child: Text(
              '${formatDegrees(min)}°C',
              key: const ValueKey('axis-min'),
              style: style,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              '${formatDegrees(max)}°C',
              key: const ValueKey('axis-max'),
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

/// One row of [TemperatureRangeChart].
class TemperatureRange {
  const TemperatureRange({required this.label, this.min, this.max});

  final String label;
  final double? min;
  final double? max;

  String get valueText => min == null || max == null
      ? '溫度缺漏'
      : '${formatDegrees(min!)}–${formatDegrees(max!)}°C';
}

/// Min–max bars on a shared axis, laid out with fractions so resizing never
/// keeps stale pixel lengths. Missing values draw no bar.
class TemperatureRangeChart extends StatelessWidget {
  const TemperatureRangeChart({
    super.key,
    required this.ranges,
    this.selectedIndex,
    this.onSelect,
  });

  final List<TemperatureRange> ranges;
  final int? selectedIndex;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final (min, max) = temperatureAxis([
      for (final range in ranges) ...[?range.min, ?range.max],
    ]);
    final span = max - min;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, range) in ranges.indexed)
          _ChartRow(
            key: ValueKey('range-row-$index'),
            selected: index == selectedIndex,
            onTap: onSelect == null ? null : () => onSelect!(index),
            semanticLabel: '${range.label}，${range.valueText}',
            label: range.label,
            valueText: range.valueText,
            start: range.min == null || range.max == null
                ? null
                : (range.min! - min) / span,
            end: range.min == null || range.max == null
                ? null
                : (range.max! - min) / span,
            color: AppColors.orange,
          ),
        const SizedBox(height: Gap.xs),
        _AxisFooter(min: min, max: max),
      ],
    );
  }
}

/// One bar of [ValueBarChart].
class BarDatum {
  const BarDatum({
    required this.label,
    required this.value,
    required this.valueText,
    this.highlighted = false,
  });

  final String label;
  final double? value;
  final String valueText;
  final bool highlighted;
}

/// Horizontal temperature bars on an axis that covers every value.
class ValueBarChart extends StatelessWidget {
  const ValueBarChart({super.key, required this.data});

  final List<BarDatum> data;

  @override
  Widget build(BuildContext context) {
    final (min, max) = temperatureAxis([
      for (final datum in data) ?datum.value,
    ]);
    final span = max - min;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, datum) in data.indexed)
          _ChartRow(
            key: ValueKey('bar-row-$index'),
            selected: datum.highlighted,
            semanticLabel: '${datum.label}，${datum.valueText}',
            label: datum.label,
            valueText: datum.valueText,
            start: datum.value == null ? null : 0,
            end: datum.value == null ? null : (datum.value! - min) / span,
            color: datum.highlighted ? AppColors.teal : AppColors.blue,
          ),
        const SizedBox(height: Gap.xs),
        _AxisFooter(min: min, max: max),
      ],
    );
  }
}

class _ChartRow extends StatelessWidget {
  const _ChartRow({
    super.key,
    required this.label,
    required this.valueText,
    required this.semanticLabel,
    required this.start,
    required this.end,
    required this.color,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final String valueText;
  final String semanticLabel;
  final double? start;
  final double? end;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: minTouchTarget),
      padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppColors.mint : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Gap.s,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              Text(
                valueText,
                style: const TextStyle(fontFeatures: tabularFigures),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 10,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final from = start;
                final to = end;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    if (from != null && to != null)
                      Positioned(
                        left: width * from.clamp(0.0, 1.0),
                        width: (width * (to - from).clamp(0.0, 1.0)).clamp(
                          4.0,
                          width,
                        ),
                        top: 0,
                        bottom: 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: semanticLabel,
      selected: selected,
      button: onTap != null,
      excludeSemantics: true,
      child: onTap == null
          ? row
          : InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: row,
            ),
    );
  }
}
