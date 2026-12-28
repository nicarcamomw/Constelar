import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/arrival_flash.dart';
import 'package:constelar/presentation/widgets/ambiente/celestial_swap.dart';
import 'package:constelar/presentation/widgets/settled_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StateSetter set;
  late Ambiente ambiente;

  Future<void> open(WidgetTester tester) async {
    ambiente = Ambiente.tsuki;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return Align(
              alignment: Alignment.topCenter,
              child: CelestialSwap(
                ambiente: ambiente,
                tsuki: const Text('luna'),
                sunny: const Text('sol'),
              ),
            );
          },
        ),
      ),
    );
    // The other body built, out of sight.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
  }

  double seen(WidgetTester tester, String body) => tester
      .widget<SettledFade>(
        find
            .ancestor(
              of: find.text(body, skipOffstage: false),
              matching: find.byType(SettledFade, skipOffstage: false),
            )
            .first,
      )
      .opacity
      .value;

  testWidgets('under the wave, the body coming in is drawn once on the frame '
      'nobody sees, and then comes in from out of sight', (tester) async {
    await open(tester);
    final shot = (await tester.runAsync(() => createTestImage()))!;
    ambienteWave.value = (shot: shot, origin: null, from: 0);
    addTearDown(() {
      ambienteWave.value = null;
      shot.dispose();
    });
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    expect(seen(tester, 'sol'), inExclusiveRange(0.9, 1));
    expect(ArrivalFlash.makingReady.value, isTrue);

    await tester.pump(const Duration(milliseconds: 16));
    expect(seen(tester, 'sol'), 0);
    expect(ArrivalFlash.makingReady.value, isFalse);
    await tester.pump(const Duration(milliseconds: 100));
    expect(seen(tester, 'sol'), lessThan(0.2));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(seen(tester, 'sol'), 1);
  });

  testWidgets('with no wave to hide it, it is out of sight from the first '
      'frame', (tester) async {
    await open(tester);
    set(() => ambiente = Ambiente.sunny);
    await tester.pump();
    expect(seen(tester, 'sol'), 0);
    expect(ArrivalFlash.makingReady.value, isFalse);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(seen(tester, 'sol'), 1);
  });
}
