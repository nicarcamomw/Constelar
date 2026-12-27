import 'dart:async';
import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/net_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a page of covers that come at once enters a few on each frame, '
      'fading, and all of them end up in', (tester) async {
    final cache = PaintingBinding.instance.imageCache;
    addTearDown(cache.clear);
    final asked = <Completer<ImageInfo>>[];
    final image = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(const Color(0xFF123456), BlendMode.src);
      return recorder.endRecording().toImage(4, 4);
    }))!;
    String url(int i) => 'https://images.igdb.com/$i.jpg';
    for (var i = 0; i < 12; i++) {
      final key = await tester.runAsync(
        () => NetImage.providerFor(
          url(i),
          null,
        ).obtainKey(ImageConfiguration.empty),
      );
      final c = Completer<ImageInfo>();
      asked.add(c);
      cache.putIfAbsent(key!, () => OneFrameImageStreamCompleter(c.future));
    }
    Widget page(int count) => Directionality(
      textDirection: TextDirection.ltr,
      child: Wrap(
        children: [
          for (var i = 0; i < count; i++)
            NetImage(key: ValueKey(i), url: url(i), width: 20, height: 20),
        ],
      ),
    );
    await tester.pumpWidget(page(12));
    int shown() => find.byType(RawImage).evaluate().length;
    for (final c in asked) {
      c.complete(ImageInfo(image: image.clone()));
    }
    final seen = <int>[];
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      seen.add(shown());
      if (i == 1) {
        // Fading, not there at once.
        final first = tester.widget<RawImage>(find.byType(RawImage).first);
        expect(first.opacity!.value, lessThan(1));
        // One that leaves while it waits its turn is simply not shown.
        await tester.pumpWidget(page(11));
      }
    }
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i] - seen[i - 1], lessThanOrEqualTo(6), reason: '$seen');
    }
    expect(seen.first, lessThanOrEqualTo(3), reason: '$seen');
    expect(seen.last, 11, reason: '$seen');
    await tester.pumpAndSettle();
    for (final w in tester.widgetList<RawImage>(find.byType(RawImage))) {
      expect(w.opacity!.value, 1);
    }
    expect(tester.takeException(), isNull);
  });
}
