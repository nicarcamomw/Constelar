import 'package:constelar/presentation/widgets/edge_fade.dart';
import 'package:constelar/presentation/widgets/glow_decoration.dart';
import 'package:constelar/presentation/widgets/loading_block.dart';
import 'package:constelar/presentation/widgets/sky/celestial.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the app costs while nothing happens: a page at rest asks for no
/// frame of its own, and what's drawn once isn't drawn again.
void main() {
  Widget page(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('loading blocks in a tab built ahead, out of sight, ask for '
      'no frames; in sight they do', (tester) async {
    Widget tab({required bool seen}) => page(
      Offstage(
        offstage: !seen,
        child: TickerMode(
          enabled: seen,
          child: const LoadingBlock(width: 200, height: 40),
        ),
      ),
    );
    await tester.pumpWidget(tab(seen: false));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoadingBlock, skipOffstage: false), findsWidgets);
    expect(
      SchedulerBinding.instance.transientCallbackCount,
      0,
      reason: 'a hidden sweep of light would redraw the whole screen, always',
    );

    await tester.pumpWidget(tab(seen: true));
    await tester.pump(const Duration(milliseconds: 500));
    // On the sky's beat: its next frame, a moment after this one.
    tester.binding.delayed(const Duration(milliseconds: 40));
    expect(SchedulerBinding.instance.transientCallbackCount, greaterThan(0));

    await tester.pumpWidget(tab(seen: false));
    await tester.pump(const Duration(milliseconds: 500));
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
  });

  testWidgets('a baked glow draws in every shape, as a decoration does', (
    tester,
  ) async {
    const shadow = [BoxShadow(color: Color(0x80FF0000), blurRadius: 12)];
    await tester.pumpWidget(
      page(
        Column(
          children: [
            for (final d in [
              const GlowDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF00FF00),
                boxShadow: shadow,
              ),
              GlowDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: shadow,
              ),
              const GlowDecoration(
                borderRadius: BorderRadius.only(topLeft: Radius.circular(8)),
                boxShadow: shadow,
              ),
              GlowDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x80FF0000),
                    blurRadius: 12,
                    blurStyle: BlurStyle.outer,
                  ),
                ],
              ),
            ])
              AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                width: 60,
                height: 40,
                decoration: d,
              ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the covers under the edge of a row are masked', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      page(
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 12,
            padding: const EdgeInsets.symmetric(horizontal: 32),
            itemBuilder: (_, i) => EdgeFade(
              start: 0.07,
              end: 0.9,
              child: Container(width: 80, color: Colors.primaries[i]),
            ),
          ),
        ),
      ),
    );
    int masks() => tester.layers.whereType<ShaderMaskLayer>().length;
    expect(masks(), 1, reason: 'the one cut short at the right');
    await tester.drag(find.byType(ListView), const Offset(-160, 0));
    await tester.pumpAndSettle();
    expect(masks(), 2, reason: 'one at each side, those between bare');
    expect(tester.takeException(), isNull);
  });

  testWidgets("a Sunny out of sight lets go of its frames' memory", (
    tester,
  ) async {
    final loop = SolarLoop.of(SunnyLook.plasma);
    await tester.runAsync(loop.prime);
    expect(loop.held, greaterThanOrEqualTo(2));
    // Just seen: nothing goes.
    loop.at(0);
    final held = loop.held;
    SolarLoop.restUnseen();
    expect(loop.held, held);
  });
}
