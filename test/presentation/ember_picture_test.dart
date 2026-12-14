import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/racha/ember_picture.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the streak notice\'s picture: a PNG of its side, made once', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final png = await EmberPicture.of(12);
      // The PNG signature.
      expect(png.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      final codec = await ui.instantiateImageCodec(png);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, EmberPicture.side);
      expect(frame.image.height, EmberPicture.side);
      frame.image.dispose();
      // Kept: the same length isn't drawn again.
      expect(identical(await EmberPicture.of(12), png), isTrue);
      // The last call is drawn apart.
      expect(identical(await EmberPicture.of(12, last: true), png), isFalse);
    });
  });
}
