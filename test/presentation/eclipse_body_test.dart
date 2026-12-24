import 'package:constelar/domain/logic/body_tone.dart';
import 'package:constelar/presentation/widgets/sky/eclipse_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the Sun or the Moon: counts how often it's made anew.
class _Body extends StatefulWidget {
  const _Body(this.tone);
  final BodyTone tone;
  static var made = 0;
  static BodyTone? last;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  @override
  void initState() {
    super.initState();
    _Body.made++;
  }

  @override
  Widget build(BuildContext context) {
    _Body.last = widget.tone;
    return const SizedBox.square(dimension: 180);
  }
}

Finder get _shadow => find.byWidgetPredicate(
  (w) => w is CustomPaint && '${w.painter.runtimeType}' == '_MoonShadow',
);

Widget _app({required bool solar, required DateTime now}) => MaterialApp(
  home: Center(
    child: EclipseBody(
      solar: solar,
      size: 180,
      now: now,
      tone: BodyTone.none,
      builder: (context, tone) => _Body(tone),
    ),
  ),
);

void main() {
  setUp(() => _Body.made = 0);

  testWidgets('any day, held: the Moon covers the Sun a while, nothing moves '
      'nor is made anew', (tester) async {
    await tester.pumpWidget(_app(solar: true, now: DateTime(2026, 12, 14, 12)));
    expect(_shadow, findsNothing);
    await tester.longPress(find.byType(EclipseBody));
    await tester.pump(EclipseBody.fade);
    expect(_shadow, findsOneWidget);
    expect(_Body.last!.wash, greaterThan(0.5)); // its light gone silver
    await tester.pump(EclipseBody.stay);
    await tester.pump(EclipseBody.fade);
    await tester.pump();
    expect(_shadow, findsNothing);
    expect(_Body.last, BodyTone.none);
    expect(_Body.made, 1);
  });

  testWidgets('a real eclipse of the Sun stays all day', (tester) async {
    // 2027-02-06, annular.
    await tester.pumpWidget(_app(solar: true, now: DateTime(2027, 2, 6, 12)));
    expect(_shadow, findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(_shadow, findsOneWidget);
  });

  testWidgets('the Moon goes copper red on hers, and only on hers', (
    tester,
  ) async {
    // 2025-03-14, total eclipse of the Moon.
    await tester.pumpWidget(_app(solar: false, now: DateTime(2025, 3, 14, 3)));
    expect(_Body.last!.r, greaterThan(_Body.last!.g * 2));
    expect(_shadow, findsNothing);
    // An eclipse of the Sun leaves her as she is.
    await tester.pumpWidget(_app(solar: false, now: DateTime(2027, 2, 6, 12)));
    expect(_Body.last, BodyTone.none);
  });

  testWidgets('hers is her night: red from the evening before, not the one '
      'after', (tester) async {
    await tester.pumpWidget(_app(solar: false, now: DateTime(2025, 3, 13, 22)));
    expect(_Body.last!.r, greaterThan(_Body.last!.g * 2));
    // The same body, on into the next evening.
    await tester.pumpWidget(_app(solar: false, now: DateTime(2025, 3, 14, 22)));
    expect(_Body.last, BodyTone.none);
  });

  testWidgets('with reduced motion it comes and goes at once', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _app(solar: false, now: DateTime(2026, 12, 14, 12)),
      ),
    );
    await tester.longPress(find.byType(EclipseBody));
    await tester.pump();
    expect(_Body.last!.r, greaterThan(_Body.last!.g * 2));
    await tester.pump(EclipseBody.stay);
    await tester.pump();
    expect(_Body.last, BodyTone.none);
  });
}
