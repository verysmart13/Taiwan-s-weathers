import 'dart:math';

import 'package:flutter/material.dart';

abstract final class BarAnimationConfig {
  static const count = 4;
  static const height = 24.0;
  static const spacing = 12.0;
  static const color = Colors.blue;
  static const curve = Curves.easeInOut;
  static const minDurationMs = 500;
  static const maxDurationMs = 1500;

  // Store widths as fractions so an active animation follows layout changes.
  static const initialFraction = 0.0;
  static double nextFraction(Random random) => random.nextDouble();

  static Duration nextDuration(Random random) => Duration(
    milliseconds:
        minDurationMs + random.nextInt(maxDurationMs - minDurationMs + 1),
  );
}
