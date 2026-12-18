import 'dart:math';

import 'package:flutter/material.dart';

import '../config/bar_animation_config.dart';
import 'animated_bar.dart';

class AnimatedBarGroup extends StatefulWidget {
  const AnimatedBarGroup({super.key});

  @override
  State<AnimatedBarGroup> createState() => _AnimatedBarGroupState();
}

class _AnimatedBarGroupState extends State<AnimatedBarGroup> {
  final _random = Random();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: BarAnimationConfig.spacing,
        children: List.generate(
          BarAnimationConfig.count,
          (_) => AnimatedBar(maxWidth: constraints.maxWidth, random: _random),
        ),
      ),
    );
  }
}
