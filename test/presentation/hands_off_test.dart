import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/core/theme/app_theme.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/navigation/warm_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A tab out of sight builds, and takes on a change of world, only while
/// nothing touches the screen: either costs several frames' time.
void main() {
  Widget app(Ambiente a, List<Ambiente> built) => MaterialApp(
    theme: appThemeFor(a),
    themeAnimationDuration: Duration.zero,
    home: AmbientScope(
      ambiente: a,
      child: TickerMode(
        enabled: false,
        child: WarmTab(
          order: 0,
          child: Builder(
            builder: (context) {
              built.add(AmbientScope.of(context));
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    ),
  );

  testWidgets('a hidden tab waits for the finger to lift', (tester) async {
    final built = <Ambiente>[];
    await tester.pumpWidget(app(Ambiente.tsuki, built));

    // Held down past the time it would build: it waits.
    final finger = await tester.startGesture(const Offset(50, 50));
    await tester.pump(WarmTab.start);
    await tester.pump(const Duration(seconds: 3));
    expect(built, isEmpty);
    await finger.up();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(built, [Ambiente.tsuki]);

    // The world changes: it keeps the old one while it's touched.
    await tester.pumpWidget(app(Ambiente.sunny, built));
    final again = await tester.startGesture(const Offset(50, 50));
    await tester.pump(AmbientHold.settle);
    await tester.pump(const Duration(seconds: 3));
    expect(built, isNot(contains(Ambiente.sunny)));
    await again.up();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(built.last, Ambiente.sunny);
  });

  testWidgets('untouched, it builds on its time', (tester) async {
    final built = <Ambiente>[];
    await tester.pumpWidget(app(Ambiente.tsuki, built));
    await tester.pump(WarmTab.start);
    await tester.pump();
    expect(built, [Ambiente.tsuki]);
  });
}
