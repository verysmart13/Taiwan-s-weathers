import 'package:flutter/material.dart';

import 'theme.dart';

/// Viewport breakpoints from UIUX.md.
abstract final class Breakpoints {
  /// At or below: phone layout with bottom navigation.
  static const double mobileMax = 650;

  /// At or above: content may use two columns.
  static const double twoColumnMin = 951;

  /// At or above: 222 px sidebar, otherwise 188 px.
  static const double wideMin = 1151;
}

/// Lays out [children] in two columns on wide viewports, otherwise stacked.
class ResponsiveColumns extends StatelessWidget {
  const ResponsiveColumns({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.twoColumnMin;
    if (!wide || children.length < 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(height: Gap.l),
            child,
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(width: Gap.l),
          Expanded(child: child),
        ],
      ],
    );
  }
}

/// Vertical list of sections with consistent spacing.
class SectionList extends StatelessWidget {
  const SectionList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(height: Gap.l),
          child,
        ],
      ],
    );
  }
}

/// Two-option segmented control with 44 dp targets.
class SegmentTabs extends StatelessWidget {
  const SegmentTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.s,
      children: [
        for (final (index, label) in labels.indexed)
          ChoiceChip(
            key: ValueKey('tab-$label'),
            label: Text(label),
            selected: index == selected,
            onSelected: (_) => onChanged(index),
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
      ],
    );
  }
}

/// A label + value pair used for observation metrics.
class MetricTile extends StatelessWidget {
  const MetricTile({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minWidth: 120),
        padding: const EdgeInsets.all(Gap.m),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: Gap.xs),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFeatures: tabularFigures,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Amber notice text (never color-only: always has words).
class NoticeText extends StatelessWidget {
  const NoticeText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Gap.m),
      decoration: BoxDecoration(
        color: AppColors.amberSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.amberText)),
    );
  }
}
