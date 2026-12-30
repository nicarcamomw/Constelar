import 'dart:typed_data';

import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/ambient_backdrop.dart';
import 'package:constelar/presentation/widgets/ambiente/liquid_wave.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The wave as a liquid: its GPU program running, over an old screen that's
/// one flat blue and a new one that's black.
void main() {
  final whole = GlobalKey();
  late StateSetter set;
  late Ambiente ambiente;
  const origin = Offset(150, 20);
  final reach = (const Offset(300, 600) - origin).distance;

  Future<void> open(WidgetTester tester, Ambiente from) async {
    await tester.runAsync(LiquidWave.load);
    expect(LiquidWave.ready, isTrue, reason: 'the program compiles and runs');
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(300, 600);
    addTearDown(tester.view.reset);
    ambiente = from;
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
                        child: ColoredBox(
                          color: ambiente == from
                              ? const Color(0xFF0000C8)
                              : const Color(0xFF000000),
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

  int at(ByteData d, int x, int y, int channel) =>
      d.getUint8((y * 300 + x) * 4 + channel);

  Future<void> run(WidgetTester tester, int ms) async {
    for (var gone = 0; gone < ms; gone += 10) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  for (final from in Ambiente.values) {
    testWidgets(
      'from ${from.name}: the new screen within, the old one past it, '
      'and no gap anywhere on the way',
      (tester) async {
        await open(tester, from);
        final shot = ambienteSnapshot!()!;
        ambienteWave.value = (shot: shot, origin: origin, from: 0);
        set(() => ambiente = from.other);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        for (var step = 0; step < 7; step++) {
          await run(tester, 90);
          final pixels = await pixelsOf(tester);
          for (var y = 0; y < 600; y += 2) {
            for (final x in const [2, 150, 297]) {
              expect(at(pixels, x, y, 3), 255, reason: 'at $x, $y of $step');
            }
          }
          if (step != 1) continue;
          final r = AmbientWave.curve.transform(0.225) * reach;
          expect(r, lessThan(330), reason: 'still far from the bottom');
          // Toward Sunny the light of the day is within; toward Tsuki, night.
          if (from == Ambiente.sunny) {
            expect(at(pixels, 150, 40, 2), lessThan(120));
          }
          final far = at(pixels, 150, 596, 2);
          expect(
            far,
            from == Ambiente.tsuki ? 200 : inInclusiveRange(120, 200),
          );
          // Past the band the picture goes on as the band left it: no seam.
          for (var y = 380; y < 590; y++) {
            expect(
              (at(pixels, 150, y, 2) - at(pixels, 150, y + 1, 2)).abs(),
              lessThan(9),
              reason: 'a seam at $y',
            );
          }
        }
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(ambienteWave.value, isNull);
        expect(shot.debugDisposed, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('let go of a drag, it swells up from the circle under the '
      'finger, never leaping from it', (tester) async {
    await open(tester, Ambiente.sunny);
    ambienteWave.value = (
      shot: ambienteSnapshot!()!,
      origin: origin,
      from: 0.4,
    );
    set(() => ambiente = Ambiente.tsuki);
    await tester.pump();
    var pixels = await pixelsOf(tester);
    expect(at(pixels, 150, 100, 2), 200, reason: 'the picture, whole');
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 8));
    pixels = await pixelsOf(tester);
    final r = reach * 0.4;
    expect(at(pixels, 150, (20 + r - 40).round(), 2), lessThan(60));
    expect(
      at(pixels, 150, (20 + r + 70).round(), 2),
      greaterThan(170),
      reason: 'the old screen as it was, the swell only starting',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(ambienteWave.value, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one wave over another lets go of the first picture', (
    tester,
  ) async {
    await open(tester, Ambiente.tsuki);
    final first = ambienteSnapshot!()!;
    ambienteWave.value = (shot: first, origin: origin, from: 0);
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await run(tester, 200);
    final second = ambienteSnapshot!()!;
    ambienteWave.value = (shot: second, origin: origin, from: 0);
    set(() => ambiente = Ambiente.tsuki);
    await tester.pump();
    await run(tester, 1200);
    await tester.pump();
    expect(ambienteWave.value, isNull);
    expect(second.debugDisposed, isTrue);
    expect(tester.takeException(), isNull);
  });
}
