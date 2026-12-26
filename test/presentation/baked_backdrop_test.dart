import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/baked_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a light picture is calmed for the words over it, a dark one '
      'left as it is', (tester) async {
    Future<int> baked(Color color, {double brightest = 1}) async {
      final rec = ui.PictureRecorder();
      Canvas(rec).drawPaint(Paint()..color = color);
      final source = await rec.endRecording().toImage(20, 20);
      final image = await bakeBackdrop(
        source,
        width: 20,
        height: 20,
        opacity: 1,
        blur: 0,
        fadeFrom: 1,
        dim: 0.62,
        brightest: brightest,
      );
      final px = (await image.toByteData())!;
      expect(px.getUint8(3), 255, reason: 'darker, never see-through');
      return px.getUint8(0);
    }

    await tester.runAsync(() async {
      const white = Color(0xFFFFFFFF), dusk = Color(0xFF606060);
      expect(await baked(white), closeTo(158, 2));
      expect(
        await baked(white, brightest: BakedBackdrop.forWords),
        closeTo(BakedBackdrop.forWords * 255, 3),
      );
      expect(
        await baked(dusk, brightest: BakedBackdrop.forWords),
        await baked(dusk),
      );
    });
  });

  testWidgets('a backdrop comes in once its picture does, sharp or blurred', (
    tester,
  ) async {
    final key = GlobalKey();
    // A picture to show: bright bars on a dark ground.
    final bytes = (await tester.runAsync(() async {
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.drawRect(
        const Rect.fromLTWH(0, 0, 120, 160),
        Paint()..color = const Color(0xFF203060),
      );
      for (var i = 0; i < 6; i++) {
        c.drawRect(
          Rect.fromLTWH(i * 20.0, 0, 10, 160),
          Paint()..color = Color.lerp(Colors.orange, Colors.cyan, i / 5)!,
        );
      }
      final img = await rec.endRecording().toImage(120, 160);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    }))!;
    final picture = MemoryImage(bytes);
    await tester.binding.setSurfaceSize(const Size(400, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: const Color(0xFF0B1020),
          child: Row(
            textDirection: TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: BakedBackdrop.image(image: picture)),
              Expanded(
                child: BakedBackdrop.image(
                  image: picture,
                  blur: 20,
                  opacity: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // Decoding happens off the test's clock.
    await tester.runAsync(() async {
      await precacheImage(picture, tester.element(find.byKey(key)));
    });
    // Baking happens off the test's clock too, a step at a time.
    for (var i = 0; i < 10; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
    }
    await tester.pumpAndSettle();
    expect(find.byType(RawImage), findsNWidgets(2));
  });

  testWidgets('changed while the one before is still being made, it ends up '
      'with the new picture', (tester) async {
    Future<MemoryImage> flat(Color color) async {
      final rec = ui.PictureRecorder();
      Canvas(rec).drawPaint(Paint()..color = color);
      final img = await rec.endRecording().toImage(20, 20);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return MemoryImage(data!.buffer.asUint8List());
    }

    final (red, blue) = (await tester.runAsync(
      () async => (
        await flat(const Color(0xFFFF0000)),
        await flat(const Color(0xFF0000FF)),
      ),
    ))!;
    Widget page(ImageProvider image) => Center(
      child: SizedBox.square(
        dimension: 40,
        child: BakedBackdrop.image(image: image, opacity: 1),
      ),
    );
    await tester.pumpWidget(page(red));
    final context = tester.element(find.byType(BakedBackdrop));
    await tester.runAsync(() async {
      await precacheImage(red, context);
      if (context.mounted) await precacheImage(blue, context);
    });
    // The red one starts being made on this frame; the page wants the blue
    // one, already here, before it's done.
    await tester.pump();
    await tester.pumpWidget(page(blue));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
    }
    await tester.pumpAndSettle();
    final shown = tester.widget<RawImage>(find.byType(RawImage).last).image!;
    final px = (await tester.runAsync(
      () => shown.toByteData(format: ui.ImageByteFormat.rawRgba),
    ))!;
    expect(px.getUint8(0), lessThan(20), reason: 'no red left');
    expect(px.getUint8(2), greaterThan(200), reason: 'the blue one');
  });

  test('the fade is in the pixels: full at the top, nothing at the bottom '
      'edge, no hard line', () async {
    final rec = ui.PictureRecorder();
    Canvas(rec).drawRect(
      const Rect.fromLTWH(0, 0, 40, 60),
      Paint()..color = const Color(0xFF8090FF),
    );
    final source = await rec.endRecording().toImage(40, 60);
    final baked = await bakeBackdrop(
      source,
      width: 50,
      height: 100,
      opacity: 0.5,
      blur: 6,
      fadeFrom: 0.2,
    );
    final px = (await baked.toByteData(format: ui.ImageByteFormat.rawRgba))!
        .buffer
        .asUint8List();
    int alpha(int y) => px[(y * 50 + 25) * 4 + 3];
    expect(alpha(0), closeTo(128, 2));
    expect(alpha(10), closeTo(128, 2));
    expect(alpha(99), lessThan(3));
    // Down the fade, each row a little fainter: never a jump.
    for (var y = 21; y < 100; y++) {
      expect(alpha(y), lessThanOrEqualTo(alpha(y - 1)));
      expect(alpha(y - 1) - alpha(y), lessThan(4));
    }
  });
}
