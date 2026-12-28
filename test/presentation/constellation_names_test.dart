import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/sky/sky_constellations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the constellations are named in the app\'s language', () {
    List<String> names(String code) {
      final l = lookupAppLocalizations(Locale(code));
      return [for (final c in realConstellations) c.name(l)];
    }

    expect(names('es'), contains('Osa Mayor'));
    expect(names('en'), contains('Southern Cross'));
    expect(names('ja'), contains('オリオン座'));
    for (final code in ['es', 'en', 'ja']) {
      expect(names(code).toSet(), hasLength(realConstellations.length));
    }
  });

  testWidgets('with reduced motion a constellation is there whole, for as '
      'long as it would be', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      MediaQuery.fromView(
        view: tester.view,
        child: Localizations(
          locale: const Locale('es'),
          delegates: AppLocalizations.localizationsDelegates,
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: ConstellationOverlay(accent: Color(0xFF88AAFF)),
          ),
        ),
      ),
    );
    await tester.pump();
    SkyConstellations.show(const Offset(400, 300));
    await tester.pump();
    final lines = find.descendant(
      of: find.byType(ConstellationOverlay),
      matching: find.byType(CustomPaint),
    );
    for (final wait in const [0, 1000, 1000]) {
      await tester.pump(Duration(milliseconds: wait));
      expect(lines, paints..something((m, _) => m == #drawLine));
    }
    await tester.pump(const Duration(seconds: 3));
    expect(lines, isNot(paints..something((m, _) => m == #drawLine)));
  });
}
