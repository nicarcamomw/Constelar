import 'dart:ui' as ui;

import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:constelar/presentation/widgets/glass/glass_shader.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _key = GlobalKey();

Widget _card(Ambiente a) => MediaQuery(
  data: const MediaQueryData(size: Size(200, 160), devicePixelRatio: 2),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: AmbientScope(
      ambiente: a,
      child: RepaintBoundary(
        key: _key,
        child: const ColoredBox(
          color: Color(0xFF0A1530),
          child: Padding(
            padding: EdgeInsets.all(30),
            child: GlassCard(child: SizedBox.expand()),
          ),
        ),
      ),
    ),
  ),
);

Future<List<int>> _pixels(WidgetTester tester) async {
  final boundary =
      _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List().toList();
  }))!;
}

void main() {
  tearDown(GlassShader.forget);

  for (final a in Ambiente.values) {
    testWidgets('glass in one pass looks as the layers did (${a.name})', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 320);
      tester.view.devicePixelRatio = 2;
      await tester.runAsync(GlassShader.load);
      expect(GlassShader.shader, isNotNull);
      await tester.pumpWidget(_card(a));
      final onePass = await _pixels(tester);

      GlassShader.forget();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_card(a));
      final layered = await _pixels(tester);

      expect(onePass.length, layered.length);
      var off = 0;
      for (var i = 0; i < onePass.length; i++) {
        // The gradients' dithering differs by a step or two.
        if ((onePass[i] - layered[i]).abs() > 3) off++;
      }
      // Only some antialiased pixels at the rounded corners.
      expect(off / onePass.length, lessThan(0.002));
    });
  }
}
