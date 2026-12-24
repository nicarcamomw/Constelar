import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:constelar/domain/stats/year_review.dart';
import 'package:constelar/presentation/screens/year/year_paint.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _side = 300.0;

/// How much light there is around the point [r] (in half sides) out from
/// the middle, at [turn] of the way round, once [painter] has finished.
Future<double> _light(CustomPainter painter, double turn, double r) async {
  final recorder = ui.PictureRecorder();
  painter.paint(ui.Canvas(recorder), const Size.square(_side));
  final image = await recorder.endRecording().toImage(300, 300);
  final bytes = (await image.toByteData())!;
  image.dispose();
  final a = -math.pi / 2 + 2 * math.pi * turn;
  final cx = _side / 2 + math.cos(a) * r, cy = _side / 2 + math.sin(a) * r;
  var sum = 0.0;
  for (var y = (cy - 12).round(); y <= cy + 12; y++) {
    for (var x = (cx - 12).round(); x <= cx + 12; x++) {
      if (x < 0 || y < 0 || x > 299 || y > 299) continue;
      sum += bytes.getUint8((y * 300 + x) * 4 + 3);
    }
  }
  return sum;
}

void main() {
  testWidgets("the year's last days settle as bright as the rest", (t) async {
    await t.runAsync(() async {
      Future<double> day(int d) => _light(
        YearRing(
          t: kAlwaysCompleteAnimation,
          active: {d},
          length: 365,
          color: const Color(0xFF8C7CFF),
        ),
        d / 365,
        _side / 2 - 10,
      );
      final summer = await day(182);
      expect(await day(364), closeTo(summer, summer * 0.1));
      expect(await day(350), closeTo(summer, summer * 0.1));
    });
  });

  testWidgets("the sky's last star doesn't stay flaring", (t) async {
    await t.runAsync(() async {
      YearSky sky(int day, List<int> before) => YearSky(
        t: kAlwaysCompleteAnimation,
        stars: [
          for (final d in [...before, day])
            YearStar(day: d, sunny: false, title: 'x', rating: 3),
        ],
        length: 365,
        locale: 'en',
      );
      // The same star, alone (settled) and as the last of three.
      Future<double> around(YearSky s) async {
        final recorder = ui.PictureRecorder();
        s.paint(ui.Canvas(recorder), const Size.square(_side));
        final image = await recorder.endRecording().toImage(300, 300);
        final bytes = (await image.toByteData())!;
        image.dispose();
        var sum = 0.0;
        // Its half of the sky: the others are in the other one.
        for (var y = 0; y < 300; y++) {
          for (var x = 0; x < 110; x++) {
            sum += bytes.getUint8((y * 300 + x) * 4 + 3);
          }
        }
        return sum;
      }

      final alone = await around(sky(273, const []));
      final last = await around(sky(273, const [90, 91]));
      expect(last, closeTo(alone, alone * 0.05));
    });
  });
}
