import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/widgets/loading_block.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
    // On the sky's beat: it asks for its next frame a moment after each.
    bool moves() {
      tester.binding.delayed(const Duration(milliseconds: 14));
      return tester.binding.hasScheduledFrame;
    }

    await tester.pump(const Duration(milliseconds: 16));
    expect(moves(), isTrue);
    // Gone out of sight, it stops.
    await show(tester, inSight: false);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('it can be seen, in the color of its ambiente', (tester) async {
    Future<Color> corner(Ambiente world) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        AmbientScope(
          ambiente: world,
          child: TickerMode(
            enabled: false,
            child: Center(
              child: RepaintBoundary(
                key: key,
                child: const ColoredBox(
                  color: Color(0xFF000000),
                  child: LoadingBlock(width: 80, height: 120),
                ),
              ),
            ),
          ),
        ),
      );
      return (await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage();
        final bytes = (await image.toByteData())!;
        final at = (20 * image.width + 16) * 4;
        image.dispose();
        return Color.fromARGB(
          255,
          bytes.getUint8(at),
          bytes.getUint8(at + 1),
          bytes.getUint8(at + 2),
        );
      }))!;
    }

    final tsuki = await corner(Ambiente.tsuki);
    final sunny = await corner(Ambiente.sunny);
    // It was once so faint it could hardly be told from the night.
    expect(tsuki.b, greaterThan(0.1));
    expect(sunny.r, greaterThan(0.1));
    expect(tsuki.b, greaterThan(tsuki.r));
    expect(sunny.r, greaterThan(sunny.b));
  });
}
