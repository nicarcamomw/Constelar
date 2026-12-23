import 'dart:ui' as ui;

import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/presentation/widgets/cover_tone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<MemoryImage> _cover(Color color) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(color, BlendMode.src);
  final image = await recorder.endRecording().toImage(40, 60);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return MemoryImage(png!.buffer.asUint8List());
}

void main() {
  testWidgets('a page takes its cover\'s color, at once the second time', (
    tester,
  ) async {
    Color? shown;
    Widget page(ImageProvider? cover) => MaterialApp(
      home: CoverTone.image(
        image: cover,
        ground: AppColors.vacio,
        child: Toned(
          AppColors.seron,
          builder: (_, tone) {
            shown = tone;
            return const SizedBox();
          },
        ),
      ),
    );
    final (green, grey) = (await tester.runAsync(
      () async => (
        await _cover(const Color(0xFF109030)),
        await _cover(const Color(0xFF777777)),
      ),
    ))!;

    await tester.pumpWidget(page(green));
    // Not known yet: the app's own.
    expect(shown, AppColors.seron);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 1));
    final hue = HSLColor.fromColor(shown!).hue;
    expect(hue, inInclusiveRange(110, 150));

    final green2 = shown;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(page(green));
    expect(shown, green2);

    // One with no color, and none at all: the app's own.
    for (final cover in [grey, null]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(page(cover));
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(shown, AppColors.seron);
    }
  });
}
