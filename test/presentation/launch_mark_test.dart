import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:constelar/presentation/navigation/eclipse_mark.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/android_vector.dart';

const _res = 'android/app/src/main/res';

Future<Uint8List> _drawn(void Function(ui.Canvas) draw) async {
  const side = 432;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..drawColor(const ui.Color(0xFF04060D), ui.BlendMode.src)
    ..translate(side / 2, side / 2)
    ..scale(side / EclipseMark.box);
  draw(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  final bytes = await image.toByteData();
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}

/// As the eye has it, by squares of 12: an edge falls on other pixels when
/// it's drawn through another way, and nobody sees that.
List<double> _seen(Uint8List image) {
  const side = 432, of = 12, n = side ~/ of;
  final out = List.filled(n * n * 3, 0.0);
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      for (var c = 0; c < 3; c++) {
        out[((y ~/ of) * n + x ~/ of) * 3 + c] +=
            image[(y * side + x) * 4 + c] / (of * of);
      }
    }
  }
  return out;
}

void main() {
  test('the phone\'s launch screen and the app draw the same eclipse, at any '
      'moment', () async {
    final phone = AndroidVector.read(_res, 'drawable-v31/splash_eclipse.xml');
    // Arriving, a light along the crescent, its tips gleaming, and long
    // after: whenever the app takes it over.
    for (final ms in const [
      0.0, 120.0, 300.0, 400.0, 500.0, 600.0, 700.0, 860.0, 1000.0, //
      1100.0, 1300.0, 1450.0, 1700.0, 2100.0, //
      2600.0, 3333.0, 4500.0, 5100.0, 7000.0, 8300.0, 9900.0,
    ]) {
      final a = await _drawn((c) => phone.draw(c, ms));
      final b = await _drawn((c) => EclipseMark.draw(c, ms: ms));
      var worst = 0;
      for (var i = 0; i < a.length; i++) {
        worst = math.max(worst, (a[i] - b[i]).abs());
      }
      expect(worst, lessThan(12), reason: 'at $ms ms');
    }
  });

  for (final sun in [false, true]) {
    test('it turns into the ${sun ? 'sun' : 'moon'} on Inicio from the very '
        'moment it\'s in, and by the end that one is all there is', () async {
      // A plain face, twice as wide as the body in it.
      const side = 364;
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
          .drawColor(const ui.Color(0xFF00FF00), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final look = await picture.toImage(side, side);
      final EclipseLanding into = (
        center: const ui.Offset(0, -30),
        radius: 91,
        sun: sun,
        face: EclipseMark.face(look, side / 4, sun: sun),
      );
      Future<Uint8List> at(double ms, double gone) =>
          _drawn((c) => EclipseMark.draw(c, ms: ms, gone: gone, into: into));
      // Its light running, a tip gleaming, its stars still on their way.
      for (final ms in const [1000.0, 1300.0, 1600.0, 2100.0, 4500.0]) {
        final a = _seen(await at(ms, 0)), b = _seen(await at(ms, 0.0005));
        var worst = 0.0;
        for (var i = 0; i < a.length; i++) {
          worst = math.max(worst, (a[i] - b[i]).abs());
        }
        expect(worst, lessThan(5), reason: 'no leap at $ms ms');
      }
      int green(Uint8List image, double x, double y) {
        final k = 432 / EclipseMark.box;
        final i = ((216 + y * k).round() * 432 + (216 + x * k).round()) * 4 + 1;
        return image[i];
      }

      // The real one, whole, before the void over Inicio clears.
      final there = await at(3000, 0.9);
      for (final (x, y) in const [(0, -30), (-80, -30), (80, -30), (0, 50)]) {
        expect(green(there, x.toDouble(), y.toDouble()), 255);
      }
      // Gone: nothing of it over Inicio.
      final end = await at(3000, 1);
      final nothing = await _drawn((_) {});
      expect(end, nothing);
      look.dispose();
      picture.dispose();
    });
  }

  test('it goes on living for longer than the app ever takes to open, and '
      'its theme says so', () {
    final phone = AndroidVector.read(_res, 'drawable-v31/splash_eclipse.xml');
    expect(phone.lasts, inInclusiveRange(10000, 12000));
    for (final values in ['values-v31', 'values-night-v31']) {
      expect(
        File('$_res/$values/styles.xml').readAsStringSync(),
        contains('AnimationDuration">12000<'),
        reason: values,
      );
    }
  });
}
