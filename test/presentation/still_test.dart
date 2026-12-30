import 'package:constelar/presentation/navigation/hands_off.dart';
import 'package:constelar/presentation/widgets/still.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> wait(WidgetTester tester, Duration d) async {
    final end = d.inMilliseconds;
    for (var t = 0; t < end; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  RenderStill still(WidgetTester tester) =>
      tester.renderObject<RenderStill>(find.byType(Still));

  testWidgets('a still card is held as a picture once it has stayed still', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Still(
            child: SizedBox(width: 200, height: 80, child: Text('Hollow')),
          ),
        ),
      ),
    );
    expect(still(tester).holding, isFalse);
    await wait(tester, RenderStill.quiet * 3);
    expect(still(tester).holding, isTrue);
  });

  testWidgets('ready since before it was seen, its picture waits for the '
      'slide or the wave that shows it to be over', (tester) async {
    final shown = ValueNotifier(true);
    final mover = Object();
    addTearDown(() => BigMoves.end(mover));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: ValueListenableBuilder(
            valueListenable: shown,
            builder: (_, v, child) => Offstage(offstage: !v, child: child),
            child: const Still(
              child: SizedBox(width: 200, height: 80, child: Text('Hollow')),
            ),
          ),
        ),
      ),
    );
    RenderStill card() => tester.renderObject<RenderStill>(
      find.byType(Still, skipOffstage: false),
    );
    // Drawn once, then out of sight: ready, with no picture yet.
    shown.value = false;
    await wait(tester, RenderStill.quiet * 3);
    expect(card().holding, isFalse);

    BigMoves.start(mover);
    shown.value = true;
    await wait(tester, RenderStill.quiet * 2);
    expect(card().holding, isFalse, reason: 'not while it comes in');
    BigMoves.end(mover);
    await wait(tester, RenderStill.quiet * 3);
    expect(card().holding, isTrue);
  });

  testWidgets('a change inside draws it live again, then held anew', (
    tester,
  ) async {
    final text = ValueNotifier('Hollow');
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Still(
            child: SizedBox(
              width: 200,
              height: 80,
              child: ValueListenableBuilder(
                valueListenable: text,
                builder: (_, v, _) => Text(v),
              ),
            ),
          ),
        ),
      ),
    );
    await wait(tester, RenderStill.quiet * 3);
    expect(still(tester).holding, isTrue);
    text.value = 'Knight';
    await tester.pump();
    expect(still(tester).holding, isFalse);
    expect(find.text('Knight'), findsOneWidget);
    await wait(tester, RenderStill.quiet * 3);
    expect(still(tester).holding, isTrue);
  });

  testWidgets('what paints by itself inside stays live, the rest is held', (
    tester,
  ) async {
    final ticks = ValueNotifier(0);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Still(
            child: SizedBox(
              width: 200,
              height: 80,
              child: Row(
                children: [
                  const Text('Lit · '),
                  SizedBox(
                    width: 60,
                    height: 20,
                    child: RepaintBoundary(
                      child: ValueListenableBuilder(
                        valueListenable: ticks,
                        builder: (_, v, _) => Text('0:0$v'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await wait(tester, RenderStill.quiet * 3);
    expect(still(tester).holding, isTrue);
    // The clock ticks on its own layer: the card's picture stays.
    ticks.value = 1;
    await tester.pump();
    expect(still(tester).holding, isTrue);
    expect(find.text('0:01'), findsOneWidget);
  });

  testWidgets('let go of when it leaves the screen', (tester) async {
    final shown = ValueNotifier(true);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ValueListenableBuilder(
          valueListenable: shown,
          builder: (_, v, _) => v
              ? const Still(child: SizedBox(width: 100, height: 100))
              : const SizedBox(),
        ),
      ),
    );
    await wait(tester, RenderStill.quiet * 3);
    shown.value = false;
    await tester.pump();
    expect(find.byType(Still), findsNothing);
  });

  testWidgets('drawn live while a finger sinks it, held again after', (
    tester,
  ) async {
    final sink = ValueNotifier(1.0);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: ValueListenableBuilder(
            valueListenable: sink,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: const Still(
              child: SizedBox(width: 200, height: 80, child: Text('Hollow')),
            ),
          ),
        ),
      ),
    );
    await wait(tester, RenderStill.quiet * 3);
    expect(still(tester).holding, isTrue);
    sink.value = 0.96;
    await tester.pump();
    // Grown or shrunk, a picture would soften: what's shown is the card
    // itself, drawn live.
    expect(find.text('Hollow'), findsOneWidget);
    sink.value = 1;
    await wait(tester, RenderStill.quiet * 3);
    expect(still(tester).holding, isTrue);
  });

  testWidgets('waiting out of sight it takes no picture, nor as it comes '
      'in: only once it has been seen a while', (tester) async {
    var away = true;
    late StateSetter set;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return Offstage(
              offstage: away,
              child: const Center(
                child: Still(
                  child: SizedBox(width: 200, height: 80, child: Text('Sunny')),
                ),
              ),
            );
          },
        ),
      ),
    );
    RenderStill card() => tester.renderObject<RenderStill>(
      find.byType(Still, skipOffstage: false),
    );
    await wait(tester, RenderStill.quiet * 4);
    set(() => away = false);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(card().holding, isFalse, reason: 'frame $i');
    }
    await wait(tester, RenderStill.quiet * 3);
    expect(card().holding, isTrue);
    // Away again it's kept: back in sight, it's there as it was.
    set(() => away = true);
    await wait(tester, RenderStill.quiet * 3);
    set(() => away = false);
    await tester.pump();
    expect(card().holding, isTrue);
  });
}
