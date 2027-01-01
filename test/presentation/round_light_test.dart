import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/sky/round_light.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a round light is as strong as told at each ring, and gone past '
      'the last', (tester) async {
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawColor(const Color(0xFF000000), BlendMode.src);
      RoundLight.draw(
        canvas,
        const Offset(100, 100),
        const Color(0xFFFFFFFF),
        const [(0, 0.8), (50, 0.4), (90, 0)],
      );
      final image = await recorder.endRecording().toImage(200, 200);
      final bytes = (await image.toByteData())!;
      image.dispose();
      int at(int x, int y) => bytes.getUint8((y * 200 + x) * 4);
      expect(at(100, 100), closeTo(0.8 * 255, 5));
      // Half way between two rings, and the same on every side.
      for (final (x, y) in const [(125, 100), (75, 100), (100, 125)]) {
        expect(at(x, y), closeTo(0.6 * 255, 5));
      }
      expect(at(150, 100), closeTo(0.4 * 255, 5));
      expect(at(195, 100), 0);
    });
  });
}
