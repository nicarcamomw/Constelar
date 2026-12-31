import 'package:constelar/presentation/widgets/sky/sky_parallax.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => SkyParallax.scroll.value = 0);

  testWidgets('the sky rises with the scroll, short of its reach, and nothing '
      'is built again', (tester) async {
    var built = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            ParallaxLayer(
              depth: 0.1,
              reach: 28,
              child: Builder(
                builder: (_) {
                  built++;
                  return const SizedBox.expand(key: Key('sky'));
                },
              ),
            ),
          ],
        ),
      ),
    );
    final sky = find.byKey(const Key('sky'));
    expect(tester.getTopLeft(sky).dy, 0);
    expect(tester.getSize(sky).height, 600 + 28);

    double dy() => tester.getTopLeft(sky).dy;

    // Under the finger: there on that very frame, and still once it stops.
    SkyParallax.scroll.value = 100;
    await tester.pump();
    final at = dy();
    expect(at, inExclusiveRange(-10, -7));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect(dy(), at);

    // Less and less: it never stops short, and no gap opens under it.
    SkyParallax.scroll.value = 400;
    await tester.pump();
    final far = dy();
    expect(far, inExclusiveRange(-28, at));
    SkyParallax.scroll.value = 800;
    await tester.pump();
    expect(dy(), inExclusiveRange(-28, far));
    SkyParallax.scroll.value = 100;
    await tester.pump();
    expect(dy(), at);

    // Pulled past the top, it stays.
    SkyParallax.scroll.value = -80;
    await tester.pump();
    expect(dy(), 0);

    // Another tab: it eases to where that one is.
    SkyParallax.goTo(100);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(dy(), inExclusiveRange(at, 0));
    // A finger meanwhile: it goes with it, with no jump.
    final before = dy();
    SkyParallax.scroll.value = 101;
    await tester.pump();
    expect(dy(), closeTo(before, 0.2));
    await tester.pump(const Duration(milliseconds: 200));
    expect(dy(), closeTo(at, 0.2));
    expect(tester.hasRunningAnimations, isFalse);
    expect(built, 1);
  });
}
