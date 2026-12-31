import 'dart:typed_data';

import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/ambient_backdrop.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final whole = GlobalKey();
  late StateSetter set;
  late Ambiente ambiente;

  // The old screen is blue with two green lines across; the new one, black.
  Future<void> open(WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(300, 600);
    addTearDown(tester.view.reset);
    ambiente = Ambiente.tsuki;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: whole,
          child: StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return AmbientScope(
                ambiente: ambiente,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AmbientScreen(
                        child: CustomPaint(
                          painter: _Lines(old: ambiente == Ambiente.tsuki),
                        ),
                      ),
                    ),
                    const Positioned.fill(child: AmbientWave()),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<ByteData> pixelsOf(WidgetTester tester) async {
    late ByteData pixels;
    await tester.runAsync(() async {
      final box =
          whole.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage();
      pixels = (await image.toByteData())!;
      image.dispose();
    });
    return pixels;
  }

  testWidgets('let go of a drag, the old screen stays whole until the wave '
      'sets off', (tester) async {
    await open(tester);
    ambienteWave.value = (
      shot: ambienteSnapshot!()!,
      origin: const Offset(150, 20),
      from: 0.5,
    );
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    var pixels = await pixelsOf(tester);
    int blueAt(int x, int y) => pixels.getUint8((y * 300 + x) * 4 + 2);
    expect(blueAt(150, 60), 200);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    pixels = await pixelsOf(tester);
    expect(blueAt(150, 60), lessThan(60));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(ambienteWave.value, isNull);
  });

  testWidgets('the wave over, nothing holds the picture of the old screen any '
      'more', (tester) async {
    await open(tester);
    ambienteWave.value = (
      shot: ambienteSnapshot!()!,
      origin: const Offset(150, 20),
      from: 0,
    );
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    final painter = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(AmbientWave),
            matching: find.byType(CustomPaint),
          ),
        )
        .first
        .painter;
    final shader = ((painter as dynamic).shot as Paint).shader!;
    expect(shader.debugDisposed, isFalse);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(ambienteWave.value, isNull);
    expect(shader.debugDisposed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the new screen is drawn only inside the circle, whole again '
      'once it has opened, and answers touches all along', (tester) async {
    await open(tester);
    Rect? cut() {
      Rect? found;
      void visit(Layer layer) {
        if (layer is ClipRRectLayer) found = layer.clipRRect!.outerRect;
        if (layer is ContainerLayer) {
          for (Layer? c = layer.firstChild; c != null; c = c.nextSibling) {
            visit(c);
          }
        }
      }

      visit(tester.binding.renderViews.single.debugLayer!);
      return found;
    }

    expect(cut(), isNull);
    const origin = Offset(150, 20);
    ambienteWave.value = (shot: ambienteSnapshot!()!, origin: origin, from: 0);
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    expect(cut(), isNull, reason: 'made ready whole, under the picture');
    await tester.pump(const Duration(milliseconds: 16));
    // In frames: one that came this late would be forgiven.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    final reach = (const Offset(300, 600) - origin).distance;
    final r = AmbientWave.curve.transform(0.25) * reach;
    expect((cut()!.center - origin).distance, lessThan(0.01));
    expect(cut()!.width / 2, inInclusiveRange(r, r + 8));
    // Inside, the new screen right up to the picture's edge: no gap.
    final pixels = await pixelsOf(tester);
    for (var y = 20; y < 600; y += 3) {
      expect(pixels.getUint8((y * 300 + 150) * 4 + 3), 255, reason: 'at $y');
    }
    final hit = HitTestResult();
    tester.binding.hitTestInView(
      hit,
      const Offset(20, 590),
      tester.view.viewId,
    );
    expect(
      hit.path.map((e) => e.target),
      contains(
        tester.renderObject(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is _Lines,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(ambienteWave.value, isNull);
    expect(cut(), isNull);
  });

  testWidgets("Sunny's rays wait for the wave's own light, and are all out "
      'once it is over', (tester) async {
    await open(tester);
    expect(SunnySky.raysOut, 1);
    ambienteWave.value = (
      shot: ambienteSnapshot!()!,
      origin: const Offset(150, 20),
      from: 0,
    );
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(SunnySky.raysOut, 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(SunnySky.raysOut, 1);
  });

  testWidgets('the wave pushes the old screen ahead of it, and leaves what is '
      'far from it where it was', (tester) async {
    await open(tester);
    const origin = Offset(150, 20);
    ambienteWave.value = (shot: ambienteSnapshot!()!, origin: origin, from: 0);
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    // On until the rim is just short of the first line.
    final reach = (const Offset(300, 600) - origin).distance;
    var ms = 0;
    while (AmbientWave.curve.transform(ms / 800) * reach < 150) {
      ms += 4;
    }
    for (var gone = 0; gone < ms; gone += 4) {
      await tester.pump(const Duration(milliseconds: 4));
    }

    final pixels = await pixelsOf(tester);
    int green(int x, int y) => pixels.getUint8((y * 300 + x) * 4 + 1);
    int blue(int x, int y) => pixels.getUint8((y * 300 + x) * 4 + 2);
    // Down from the origin, the greenest point against its blue.
    int lineIn(int from, int to) {
      var best = from;
      for (var y = from; y < to; y++) {
        if (green(150, y) - blue(150, y) > green(150, best) - blue(150, best)) {
          best = y;
        }
      }
      return best;
    }

    expect(blue(150, 60), lessThan(60), reason: 'inside: the new screen');
    expect(lineIn(178, 260), greaterThan(200 + 3), reason: 'pushed outward');
    expect(lineIn(400, 560), 500, reason: 'out of its reach: untouched');
    // The old screen still covers every corner it hasn't reached.
    expect(blue(1, 598), greaterThan(180));
    expect(blue(298, 598), greaterThan(180));

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(ambienteWave.value, isNull);
    expect(tester.takeException(), isNull);
  });
}

class _Lines extends CustomPainter {
  _Lines({required this.old});
  final bool old;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = old ? const Color(0xFF0000C8) : const Color(0xFF000000),
    );
    if (!old) return;
    for (final y in [200.0, 500.0]) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, 1),
        Paint()..color = const Color(0xFF00C800),
      );
    }
  }

  @override
  bool shouldRepaint(_Lines old) => old.old != this.old;
}
