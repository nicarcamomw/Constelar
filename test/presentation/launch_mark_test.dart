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

void main() {
  test('the phone\'s launch screen and the app draw the same eclipse, at any '
      'moment', () async {
    final phone = AndroidVector.read(_res, 'drawable-v31/splash_eclipse.xml');
    // Arriving, a light along the crescent, its tips gleaming, and long
    // after: whenever the app takes it over.
    for (final ms in const [
      0.0, 120.0, 400.0, 700.0, 860.0, 1000.0, 1300.0, 1700.0, 2100.0, //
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
