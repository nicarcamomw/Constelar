import 'package:constelar/presentation/widgets/sky/sky_parallax.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => SkyParallax.scroll.value = 0);

  testWidgets('the sky rises after the scroll, up to its reach, and nothing '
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

    SkyParallax.scroll.value = 100;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getTopLeft(sky).dy, inExclusiveRange(-10, 0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(sky).dy, closeTo(-10, 0.01));

    // No gap opens under it, and there it rests.
    SkyParallax.scroll.value = 5000;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(sky).dy, closeTo(-28, 0.01));
    SkyParallax.scroll.value = 6000;
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(built, 1);
  });
}
