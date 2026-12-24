import 'dart:typed_data';

import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/ambient_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The old screen is blue with two green lines across; the new one, black.
  testWidgets('the wave pushes the old screen ahead of it, and leaves what is '
      'far from it where it was', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(300, 600);
    addTearDown(tester.view.reset);
    final whole = GlobalKey();
    var ambiente = Ambiente.tsuki;
    late StateSetter set;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: whole,
          child: StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return AmbientScope(
                ambiente: ambiente,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AmbientScreen(
                        child: CustomPaint(
                          painter: _Lines(old: ambiente == Ambiente.tsuki),
                        ),
                      ),
                    ),
                    const Positioned.fill(child: AmbientWave()),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    const origin = Offset(150, 20);
    ambienteWave.value = (shot: ambienteSnapshot!()!, origin: origin, from: 0);
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    // On until the rim is just short of the first line.
    final reach = (const Offset(300, 600) - origin).distance;
    var ms = 0;
    while (AmbientWave.curve.transform(ms / 800) * reach < 150) {
      ms += 4;
    }
    await tester.pump(Duration(milliseconds: ms));

    late ByteData pixels;
    await tester.runAsync(() async {
      final box =
          whole.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage();
      pixels = (await image.toByteData())!;
      image.dispose();
    });
    int green(int x, int y) => pixels.getUint8((y * 300 + x) * 4 + 1);
    int blue(int x, int y) => pixels.getUint8((y * 300 + x) * 4 + 2);
    // Down from the origin, the greenest point against its blue.
    int lineIn(int from, int to) {
      var best = from;
      for (var y = from; y < to; y++) {
        if (green(150, y) - blue(150, y) > green(150, best) - blue(150, best)) {
          best = y;
        }
      }
      return best;
    }

    expect(blue(150, 60), lessThan(60), reason: 'inside: the new screen');
    expect(lineIn(178, 260), greaterThan(200 + 3), reason: 'pushed outward');
    expect(lineIn(400, 560), 500, reason: 'out of its reach: untouched');
    // The old screen still covers every corner it hasn't reached.
    expect(blue(1, 598), greaterThan(180));
    expect(blue(298, 598), greaterThan(180));

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(ambienteWave.value, isNull);
    expect(tester.takeException(), isNull);
  });
}

class _Lines extends CustomPainter {
  _Lines({required this.old});
  final bool old;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = old ? const Color(0xFF0000C8) : const Color(0xFF000000),
    );
    if (!old) return;
    for (final y in [200.0, 500.0]) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, 1),
        Paint()..color = const Color(0xFF00C800),
      );
    }
  }

  @override
  bool shouldRepaint(_Lines old) => old.old != this.old;
}
