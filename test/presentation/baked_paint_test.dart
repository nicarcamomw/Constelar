import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/sky/baked_paint.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

class _Plain extends CustomPainter {
  const _Plain(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, Paint()..color = color);

  @override
  bool shouldRepaint(_Plain old) => old.color != color;
}

void main() {
  const night = Color(0xFF000000), dawn = Color(0xFFFFFFFF);
  final key = GlobalKey();

  Widget sky(Color color, {bool still = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox.square(
            dimension: 20,
            child: BakedPaint(
              painter: _Plain(color),
              turning: const Duration(seconds: 1),
            ),
          ),
        ),
      ),
    ),
  );

  /// How bright it shows now, 0..255.
  Future<int> shown(WidgetTester tester) async {
    late int red;
    await tester.runAsync(() async {
      final box =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await box.toImage();
      final data = await image.toByteData();
      red = data!.getUint8((10 * image.width + 10) * 4);
      image.dispose();
    });
    return red;
  }

  testWidgets('a new light comes in little by little, not at once', (
    tester,
  ) async {
    await tester.pumpWidget(sky(night));
    expect(await shown(tester), 0);
    await tester.pumpWidget(sky(dawn));
    expect(await shown(tester), lessThan(10), reason: 'still the old one');
    await tester.pump(const Duration(milliseconds: 500));
    expect(await shown(tester), inInclusiveRange(90, 165));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(await shown(tester), 255);
    // Done: nothing keeps asking for frames.
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('at once with reduced motion', (tester) async {
    await tester.pumpWidget(sky(night, still: true));
    await tester.pumpWidget(sky(dawn, still: true));
    expect(await shown(tester), 255);
  });

  testWidgets('taken away halfway, it lets go of everything', (tester) async {
    await tester.pumpWidget(sky(night));
    await tester.pumpWidget(sky(dawn));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
