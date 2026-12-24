import 'dart:async';
import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/net_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a picture that could not come is asked for again on coming back',
    (tester) async {
      const url = 'https://images.igdb.com/a.jpg';
      final cache = PaintingBinding.instance.imageCache;
      final key = await tester.runAsync(
        () =>
            NetImage.providerFor(url, null).obtainKey(ImageConfiguration.empty),
      );
      final image = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawColor(const Color(0xFF123456), BlendMode.src);
        return recorder.endRecording().toImage(4, 4);
      });

      // Without internet.
      final asked = Completer<ImageInfo>();
      cache.putIfAbsent(key!, () => OneFrameImageStreamCompleter(asked.future));
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: NetImage(url: url, error: Text('nada')),
        ),
      );
      asked.completeError('offline');
      await tester.pump();
      await tester.pump();
      expect(find.text('nada'), findsOneWidget);

      // Back, with it.
      cache
        ..evict(key)
        ..putIfAbsent(
          key,
          () => OneFrameImageStreamCompleter(
            Future.value(ImageInfo(image: image!)),
          ),
        );
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('nada'), findsNothing);
      expect(find.byType(RawImage), findsOneWidget);
      cache.clear();
    },
  );
}
