import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/widgets/ambiente/ambient_tide.dart';
import 'package:constelar/presentation/widgets/sky/glow_batch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const size = Size(412, 900);

  Future<ByteData> drawn(void Function(Canvas canvas) paint) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawColor(const Color(0xFF101830), BlendMode.src);
    paint(canvas);
    final image = await recorder.endRecording().toImage(412, 900);
    final data = (await image.toByteData())!;
    image.dispose();
    return data;
  }

  int at(ByteData d, int x, int y, int channel) =>
      d.getUint8((y * 412 + x) * 4 + channel);

  testWidgets('a hidden glow leaves the ones after it to be seen', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final batch = GlowBatch(3)
        ..set(0, 100, 100, 20, 0xFFFFFF, 1)
        ..set(1, 0, 0, 0, 0, 0)
        ..set(2, 300, 300, 20, 0xFFFFFF, 1);
      final d = await drawn(batch.draw);
      expect(at(d, 100, 100, 0), greaterThan(200));
      expect(at(d, 300, 300, 0), greaterThan(200));
    });
  });

  testWidgets('the day comes with light, the night with shade ahead, both '
      'with dust behind', (tester) async {
    const origin = Offset(206, 112);
    Future<ByteData> tide(Ambiente to, double v, {double after = 0}) => drawn(
      (canvas) => AmbientTide.paint(
        canvas,
        size,
        to,
        origin: origin,
        reach: 815,
        v: v,
        after: after,
      ),
    );
    await tester.runAsync(() async {
      // The rim is at 112 + 815 * .6 = 601.
      final day = await tide(Ambiente.sunny, 0.6);
      expect(at(day, 206, 598, 0), greaterThan(0x10 + 40));
      final night = await tide(Ambiente.tsuki, 0.6);
      expect(at(night, 206, 625, 2), lessThan(0x30 - 8));
      // Dust left all the way down to it, not only by the switch, and many
      // fine grains of it, no few big dots.
      for (final sky in [day, night]) {
        for (final top in [330, 420, 510]) {
          var lit = 0;
          for (var y = top; y < top + 70; y++) {
            for (var x = 1; x < 411; x++) {
              // Brighter than what's on either side of it.
              final here = at(sky, x, y, 1);
              if (here > at(sky, x - 1, y, 1) + 5 &&
                  here >= at(sky, x + 1, y, 1) + 5) {
                lit++;
              }
            }
          }
          expect(lit, greaterThan(25), reason: 'from $top');
        }
      }
      // Set off from where a finger let go: nothing yet, and nothing once
      // it's done.
      for (final (v, after) in [(0.5, 0.5), (1.0, 0.0)]) {
        for (final to in Ambiente.values) {
          final d = await tide(to, v, after: after);
          for (var y = 0; y < 900; y += 7) {
            expect(at(d, (y * 13) % 412, y, 0), 0x10);
          }
        }
      }
    });
  });
}
