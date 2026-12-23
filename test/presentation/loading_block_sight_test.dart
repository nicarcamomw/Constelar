import 'package:constelar/presentation/widgets/loading_block.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(WidgetTester tester, {required bool inSight}) =>
      tester.pumpWidget(
        TickerMode(
          enabled: inSight,
          child: const Center(child: LoadingBlock(width: 80, height: 120)),
        ),
      );

  testWidgets('a loading block out of sight (a tab behind) asks for no '
      'frames: the screen in front isn\'t drawn again for it', (tester) async {
    await show(tester, inSight: false);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('in sight, its light sweeps', (tester) async {
    await show(tester, inSight: true);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isTrue);
    // Gone out of sight, it stops.
    await show(tester, inSight: false);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}
