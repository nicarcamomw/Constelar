import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/arrival_flash.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ambienteSwitchedAt = null);

  testWidgets('a body built ahead lights up as the switch brings it in, once', (
    tester,
  ) async {
    Widget body({required bool shown}) => MaterialApp(
      home: TickerMode(
        enabled: shown,
        child: const ArrivalFlash(
          color: SunnyColors.sol,
          radius: 40,
          child: SizedBox.square(dimension: 80),
        ),
      ),
    );
    // Waiting out of sight, long before any switch.
    await tester.pumpWidget(body(shown: false));
    await tester.pump(const Duration(seconds: 3));
    expect(tester.hasRunningAnimations, isFalse);

    ambienteSwitchedAt = DateTime.now();
    await tester.pumpWidget(body(shown: true));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();

    // Out of sight and back, with no switch: nothing more.
    await tester.pumpWidget(body(shown: false));
    await tester.pumpWidget(body(shown: true));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.hasRunningAnimations, isFalse);
  });
}
