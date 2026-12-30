import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/presentation/widgets/glow_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The bar's light reaches [width].
PaintPattern _lit(double width) => paints
  ..rrect(color: const Color(0x1AE4ECFF))
  ..rrect(
    rrect: RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, 4),
      const Radius.circular(AppRadius.pill),
    ),
  );

const _bar = GlowProgress(value: 0.5, height: 4, color: Colors.amber);

void main() {
  RenderObject bar(WidgetTester tester) => tester.renderObject(
    find.descendant(
      of: find.byType(GlowProgress),
      matching: find.byWidgetPredicate((w) => w is LeafRenderObjectWidget),
    ),
  );

  testWidgets('it grows on a layer of its own, and once there it is part of '
      'its card again', (tester) async {
    Widget at(double value) => MaterialApp(
      home: Center(
        child: SizedBox(
          width: 200,
          child: GlowProgress(value: value, height: 4, color: Colors.amber),
        ),
      ),
    );
    await tester.pumpWidget(at(0.5));
    await tester.pump(const Duration(milliseconds: 100));
    expect(bar(tester).isRepaintBoundary, isTrue);
    expect(bar(tester), isNot(_lit(100)));
    await tester.pump(AppMotion.slow * 1.2);
    await tester.pump();
    expect(bar(tester).isRepaintBoundary, isFalse);
    expect(tester.hasRunningAnimations, isFalse);
    expect(bar(tester), _lit(100));

    // Changed: from where it was.
    await tester.pumpWidget(at(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(bar(tester).isRepaintBoundary, isTrue);
    await tester.pump(AppMotion.slow * 1.2);
    await tester.pump();
    expect(bar(tester), _lit(200));
  });

  testWidgets('it waits for its page to be in', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 600),
            pageBuilder: (_, _, _) =>
                const Center(child: SizedBox(width: 200, child: _bar)),
          ),
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550));
    expect(bar(tester).isRepaintBoundary, isFalse);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 50));
    expect(bar(tester).isRepaintBoundary, isTrue);
    await tester.pump(AppMotion.slow * 1.2);
    await tester.pump();
    expect(bar(tester), _lit(100));
  });

  testWidgets('scrolled to, it is there already', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 200,
            child: ListView(
              children: const [
                SizedBox(height: 3000),
                Align(child: _bar),
                SizedBox(height: 3000),
              ],
            ),
          ),
        ),
      ),
    );
    final finger = await tester.startGesture(const Offset(400, 500));
    for (var i = 0; i < 28; i++) {
      await finger.moveBy(const Offset(0, -100));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(bar(tester).isRepaintBoundary, isFalse);
    expect(bar(tester), _lit(100));
    await finger.up();
    await tester.pumpAndSettle();
  });
}
