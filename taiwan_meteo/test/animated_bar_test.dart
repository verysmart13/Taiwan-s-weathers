import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taiwan_meteo/widgets/animated_bar.dart';
import 'package:taiwan_meteo/widgets/animated_bar_group.dart';

void main() {
  testWidgets('bars animate independently within the available width', (
    tester,
  ) async {
    // MainApp now hosts the weather explorer; the standalone bar group keeps
    // its original behaviour and layout.
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AnimatedBarGroup())),
    );
    final bars = find.byType(AnimatedBar);
    expect(bars, findsNWidgets(4));
    List<double> widths() =>
        List.generate(4, (i) => tester.getSize(bars.at(i)).width);
    expect(widths(), everyElement(0.0));
    for (var i = 0; i < 4; i++) {
      final rect = tester.getRect(bars.at(i));
      expect(rect.top, 234 + i * 36);
      expect(rect.height, 24);
    }
    await tester.pump(const Duration(milliseconds: 250));
    final first = widths();
    expect(first.toSet().length, greaterThan(1));
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      expect(widths()[i], closeTo(first[i] * 0.4, 0.001));
    }
    for (var frame = 0; frame < 20; frame++) {
      final previous = widths();
      await tester.pump(const Duration(milliseconds: 200));
      expect(widths(), everyElement(inInclusiveRange(0, 320)));
      expect(widths(), isNot(equals(previous)));
      for (var i = 0; i < 4; i++) {
        expect(tester.getTopLeft(bars.at(i)).dx, 0);
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.binding.transientCallbackCount, 0);
  });
}
