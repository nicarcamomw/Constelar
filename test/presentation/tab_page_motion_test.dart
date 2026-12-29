import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/page_motion.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/home/home_screen.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
import 'package:constelar/presentation/screens/profile/settings_screen.dart';
import 'package:constelar/presentation/widgets/settled_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// How much of [page] is seen, by the two halves of its motion; 0 when it
/// isn't there. (Inicio builds a Perfil ahead, out of sight: not that one.)
double _seen(WidgetTester tester, Type page) {
  final motion = find.ancestor(
    of: find.byType(page),
    matching: find.byType(TabPageMotion),
  );
  var most = 0.0;
  for (final e in motion.evaluate()) {
    if (e.widget case TabPageMotion(child: final child)
        when page == HomeScreen || child is! HomeScreen) {
      final fades = find.descendant(
        of: find.byWidget(e.widget),
        matching: find.byType(SettledFade),
      );
      final both = fades
          .evaluate()
          .take(2)
          .map((f) => (f.widget as SettledFade).opacity.value);
      final seen = both.fold(1.0, (a, b) => a * b);
      if (seen > most) most = seen;
    }
  }
  return most;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  /// Goes from [from] to [to] by [go], and looks at each frame.
  Future<void> crosses(
    WidgetTester tester,
    Type from,
    Type to,
    VoidCallback go,
  ) async {
    go();
    await tester.pump();
    var faintest = 2.0, last = 1.0;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final a = _seen(tester, from), b = _seen(tester, to);
      // What leaves only ever fades: never whole one frame, gone the next.
      expect(a, lessThanOrEqualTo(last + 0.001));
      expect(last - a, lessThan(0.35), reason: '$from went at once');
      last = a;
      if (a + b < faintest) faintest = a + b;
    }
    expect(faintest, greaterThan(0.2), reason: 'an empty sky on the way');
    expect(_seen(tester, to), closeTo(1, 0.01));
    expect(last, 0);
  }

  testWidgets('Perfil and Ajustes come and give way together: neither goes '
      'at once, and there is always one of them', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);

    await crosses(
      tester,
      HomeScreen,
      ProfileScreen,
      () => appRouter.go('/inicio/perfil'),
    );
    await _settle(tester);
    await crosses(
      tester,
      ProfileScreen,
      SettingsScreen,
      () => appRouter.go('/inicio/perfil/ajustes'),
    );
    await _settle(tester);
    await crosses(tester, SettingsScreen, ProfileScreen, appRouter.pop);
    await _settle(tester);
    await crosses(tester, ProfileScreen, HomeScreen, appRouter.pop);
    expect(tester.takeException(), isNull);
  });
}
