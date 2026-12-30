import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/core/theme/app_theme.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/presentation/navigation/hands_off.dart';
import 'package:constelar/presentation/navigation/tab_carousel.dart';
import 'package:constelar/presentation/widgets/ambiente/por_ambiente.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Both worlds' side of a tab stay built, so a change of world builds
/// neither; and what would build on the way to a tab waits for it.
void main() {
  final built = <String>[];
  Widget side(String name) => Builder(
    builder: (context) {
      built.add('$name ${AmbientScope.of(context).name}');
      return Center(child: Text(name, textDirection: TextDirection.ltr));
    },
  );
  late Widget kept;

  Widget app(Ambiente a, {bool seen = true}) => MaterialApp(
    theme: appThemeFor(a),
    themeAnimationDuration: Duration.zero,
    home: AmbientScope(
      ambiente: a,
      child: TickerMode(enabled: seen, child: kept),
    ),
  );

  setUp(() {
    built.clear();
    kept = PorAmbiente(tsuki: side('Luna'), sunny: side('Sol'));
  });

  for (final seen in [true, false]) {
    testWidgets('a change of world builds nothing again '
        '(${seen ? 'in sight' : 'behind'})', (tester) async {
      await tester.pumpWidget(app(Ambiente.tsuki, seen: seen));
      expect(built, ['Luna tsuki']);
      await tester.pump(PorAmbiente.after);
      await tester.pump();
      expect(built, ['Luna tsuki', 'Sol sunny'], reason: 'on a quiet moment');
      expect(find.text('Sol'), findsNothing);

      for (final a in [Ambiente.sunny, Ambiente.tsuki, Ambiente.sunny]) {
        await tester.pumpWidget(app(a, seen: seen));
        await tester.pump(const Duration(seconds: 3));
        expect(find.text(a == Ambiente.sunny ? 'Sol' : 'Luna'), findsOne);
        expect(find.text(a == Ambiente.sunny ? 'Luna' : 'Sol'), findsNothing);
      }
      expect(built, hasLength(2));
    });
  }

  testWidgets('not while it\'s touched; needed before, it\'s built then', (
    tester,
  ) async {
    await tester.pumpWidget(app(Ambiente.tsuki));
    final finger = await tester.startGesture(const Offset(50, 50));
    await tester.pump(PorAmbiente.after);
    await tester.pump(const Duration(seconds: 2));
    expect(built, ['Luna tsuki']);
    await tester.pumpWidget(app(Ambiente.sunny));
    expect(built, ['Luna tsuki', 'Sol sunny']);
    await finger.up();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the tabs say when they slide, and when they are there', (
    tester,
  ) async {
    Widget tabs(int i) => MaterialApp(
      home: TabCarousel(
        index: i,
        children: const [SizedBox(), SizedBox(), SizedBox()],
      ),
    );
    await tester.pumpWidget(tabs(0));
    expect(BigMoves.on, isFalse);
    await tester.pumpWidget(tabs(1));
    expect(BigMoves.on, isTrue);
    var there = false;
    BigMoves.over().then((_) => there = true).ignore();
    await tester.pump(const Duration(milliseconds: 100));
    // Turned halfway: still the same move.
    await tester.pumpWidget(tabs(2));
    await tester.pump(const Duration(milliseconds: 100));
    expect(there, isFalse);
    await tester.pumpAndSettle();
    expect(BigMoves.on, isFalse);
    expect(there, isTrue);

    // Gone in the middle: nothing is left waiting.
    await tester.pumpWidget(tabs(0));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    expect(BigMoves.on, isFalse);
  });
}
