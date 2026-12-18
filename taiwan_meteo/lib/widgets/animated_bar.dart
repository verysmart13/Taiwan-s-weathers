import 'dart:math';

import 'package:flutter/material.dart';

import '../config/bar_animation_config.dart';

class AnimatedBar extends StatefulWidget {
  const AnimatedBar({super.key, required this.maxWidth, required this.random});

  final double maxWidth;
  final Random random;

  @override
  State<AnimatedBar> createState() => _AnimatedBarState();
}

class _AnimatedBarState extends State<AnimatedBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: BarAnimationConfig.initialFraction,
    );
    _animateNext();
  }

  void _animateNext() {
    _controller
        .animateTo(
          BarAnimationConfig.nextFraction(widget.random),
          duration: BarAnimationConfig.nextDuration(widget.random),
          curve: BarAnimationConfig.curve,
        )
        .then<void>((_) => _animateNext());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Container(
        width: widget.maxWidth * _controller.value,
        height: BarAnimationConfig.height,
        color: BarAnimationConfig.color,
      ),
    );
  }
}
