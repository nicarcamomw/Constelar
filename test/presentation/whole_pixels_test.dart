import 'package:constelar/presentation/navigation/page_motion.dart';
import 'package:constelar/presentation/widgets/whole_pixels.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// What slides with words on it only ever moves by whole pixels of the
/// phone: by fractions, the GPU drew all of its letters again.
void main() {
  const word = Key('word');

  double pixelsOff(WidgetTester tester, double rest) {
    final moved =
        (tester.getTopLeft(find.byKey(word)).dx - rest) *
        tester.view.devicePixelRatio;
    return (moved - moved.round()).abs();
  }

  testWidgets('a page of a tab comes in by whole pixels, and lands where it '
      'would', (tester) async {
    tester.view
      ..devicePixelRatio = 2.75
      ..physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);
    final coming = AnimationController(
      vsync: tester,
      duration: TabPageMotion.duration,
    );
    addTearDown(coming.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: TabPageMotion(
          animation: coming,
          secondary: kAlwaysDismissedAnimation,
          child: const Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: EdgeInsets.only(left: 20.3),
              child: SizedBox(key: word, width: 50, height: 20),
            ),
          ),
        ),
      ),
    );
    final from = tester.getTopLeft(find.byKey(word)).dx;
    expect(from, closeTo(20.3 + 1080 / 2.75 * 0.1, 0.5));
    coming.forward();
    await tester.pump();
    var before = from;
    for (var ms = 0; ms < 360; ms += 8) {
      await tester.pump(const Duration(milliseconds: 8));
      expect(pixelsOff(tester, 20.3), lessThan(0.001), reason: 'at $ms ms');
      final now = tester.getTopLeft(find.byKey(word)).dx;
      expect(now, lessThanOrEqualTo(before), reason: 'never back');
      before = now;
    }
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(word)).dx, closeTo(20.3, 0.001));
  });

  testWidgets('moved, it is touched where it is seen', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 100,
            height: 100,
            child: WholePixels(
              fraction: Offset(1.5, 0),
              child: ColoredBox(color: Color(0xFF000000)),
            ),
          ),
        ),
      ),
    );
    final page = tester.renderObject<RenderWholePixels>(
      find.byType(WholePixels),
    );
    final hit = HitTestResult();
    expect(
      page.hitTest(BoxHitTestResult.wrap(hit), position: const Offset(200, 50)),
      isTrue,
    );
    expect(
      page.hitTest(BoxHitTestResult.wrap(hit), position: const Offset(50, 50)),
      isFalse,
    );
  });
}
