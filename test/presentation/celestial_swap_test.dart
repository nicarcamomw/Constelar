import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/navigation/launch_cover.dart';
import 'package:constelar/presentation/widgets/ambiente/ambiente_warmup.dart';
import 'package:constelar/presentation/widgets/ambiente/celestial_swap.dart';
import 'package:constelar/presentation/widgets/sky/body_fade.dart';
import 'package:constelar/presentation/widgets/sky/home_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// A body that draws itself as faint as it's told, or doesn't know how.
class _Body extends StatelessWidget {
  const _Body(this.name, {required this.itself, required this.told});

  final String name;
  final bool itself;
  final void Function(String name, double seen) told;

  @override
  Widget build(BuildContext context) {
    final fade = BodyFade.of(context)!..byItself = itself;
    return HomeBody(
      light: SunnyColors.sol,
      child: CustomPaint(
        size: const Size.square(HomeBody.size),
        painter: _Told(fade, (seen) => told(name, seen)),
      ),
    );
  }
}

class _Told extends CustomPainter {
  _Told(this.fade, this.told) : super(repaint: fade);
  final BodyFade fade;
  final void Function(double seen) told;

  @override
  void paint(Canvas canvas, Size size) {
    told(fade.value);
    canvas.drawCircle(size.center(Offset.zero), size.width / 2, Paint());
  }

  @override
  bool shouldRepaint(_Told old) => false;
}

void main() {
  tearDown(() {
    LaunchCover.reset();
    AmbienteWarmup.ready.value = false;
  });

  final drawn = <String, double>{};

  Future<void> show(
    WidgetTester tester,
    Ambiente ambiente, {
    bool itself = true,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: CelestialSwap(
          ambiente: ambiente,
          tsuki: _Body('luna', itself: itself, told: (n, s) => drawn[n] = s),
          sunny: _Body('sol', itself: itself, told: (n, s) => drawn[n] = s),
        ),
      ),
    ),
  );

  /// The layers that fade something now, and how many pictures each holds.
  List<int> fading(WidgetTester tester) => [
    for (final layer in tester.layers.whereType<OpacityLayer>())
      if (layer.alpha! > 0 && layer.alpha! < 255)
        layer.depthFirstIterateChildren().whereType<PictureLayer>().length,
  ];

  /// Halfway through a turn to Sunny, with both bodies built.
  Future<void> halfway(WidgetTester tester, {required bool itself}) async {
    drawn.clear();
    await show(tester, Ambiente.tsuki, itself: itself);
    AmbienteWarmup.now();
    await tester.pump();
    await tester.pump();
    await show(tester, Ambiente.sunny, itself: itself);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('a body coming in that fades by itself takes no layer', (
    tester,
  ) async {
    await halfway(tester, itself: true);
    // Only the one going out, a single picture.
    expect(fading(tester), hasLength(1));
    await tester.pumpAndSettle();
    expect(fading(tester), isEmpty);
    expect(drawn['sol'], 1, reason: 'whole once it has arrived');
  });

  testWidgets('the picture of the one going out waits for the first frames '
      'of the turn to go by', (tester) async {
    bool pictured() => tester
        .widgetList<SnapshotWidget>(find.byType(SnapshotWidget))
        .any((w) => w.controller.allowSnapshotting);
    await show(tester, Ambiente.tsuki);
    await show(tester, Ambiente.sunny);
    await tester.pump(const Duration(milliseconds: 8));
    await tester.pump(const Duration(milliseconds: 8));
    expect(pictured(), isFalse);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(pictured(), isTrue);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 1100));
    expect(pictured(), isFalse);
  });

  testWidgets('one that does not is faded around, as ever', (tester) async {
    await halfway(tester, itself: false);
    expect(fading(tester), hasLength(2));
    expect(drawn['sol'], 1, reason: 'and not twice over');
    await tester.pumpAndSettle();
    expect(fading(tester), isEmpty);
  });

  testWidgets('the one waiting is drawn once, whole, under the launch screen', (
    tester,
  ) async {
    drawn.clear();
    await show(tester, Ambiente.tsuki);
    AmbienteWarmup.now();
    await tester.pump();
    await tester.pump();
    expect(drawn.keys, ['luna']);
    LaunchCover.rehearsing.value = true;
    await tester.pump();
    expect(drawn['sol'], 1);
    LaunchCover.rehearsing.value = false;
    await tester.pump();
    drawn.clear();
    await tester.pump(const Duration(seconds: 1));
    expect(drawn, isEmpty);
  });
}
