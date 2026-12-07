import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/baked_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    await tester.pumpAndSettle();
    expect(find.byType(CustomPaint), findsNWidgets(2));
  });
}
