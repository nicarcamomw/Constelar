import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/back_preview.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
import 'package:constelar/presentation/screens/profile/settings_screen.dart';
import 'package:constelar/presentation/screens/stats/stats_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// What Android sends as a finger drags in from the left edge.
Future<void> _back(WidgetTester tester, String what, [double? progress]) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    const StandardMethodCodec().encodeMethodCall(
      MethodCall(
        what,
        progress == null
            ? null
            : {
                'touchOffset': [5.0 + 300 * progress, 300.0],
                'progress': progress,
                'swipeEdge': 0,
              },
      ),
    ),
    (_) {},
  );
  await tester.pump();
}

String get _path => appRouter.state.uri.path;

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = MemoryStore();
  await store.prefs.set('language', 'es');
  await tester.pumpWidget(
    ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
  );
  await _settle(tester);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('a full page follows the finger: let go short it stays, all '
      'the way it goes', (tester) async {
    await _open(tester);
    appRouter.push('/estadisticas');
    await _settle(tester);
    expect(_path, '/estadisticas');

    await _back(tester, 'startBackGesture', 0);
    await _back(tester, 'updateBackGestureProgress', 0.4);
    // Held: still there, and what's under it is in sight.
    expect(_path, '/estadisticas');
    expect(find.text('Inicio').evaluate(), isNotEmpty);
    await _back(tester, 'cancelBackGesture');
    await _settle(tester);
    expect(_path, '/estadisticas');
    expect(find.byType(StatsScreen), findsOneWidget);

    await _back(tester, 'startBackGesture', 0);
    await _back(tester, 'updateBackGestureProgress', 0.6);
    await _back(tester, 'commitBackGesture');
    await _settle(tester);
    expect(_path, '/inicio');
    expect(find.byType(StatsScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a page inside a tab gives way to the one under it, one page '
      'a gesture', (tester) async {
    await _open(tester);
    appRouter.go('/inicio/perfil/ajustes');
    await _settle(tester);
    double shown() => tester
        .widget<FadeTransition>(
          find
              .descendant(
                of: find.ancestor(
                  of: find.byType(SettingsScreen),
                  matching: find.byType(BackPreview),
                ),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    await _back(tester, 'startBackGesture', 0);
    expect(shown(), 1);
    await _back(tester, 'updateBackGestureProgress', 0.3);
    expect(shown(), inExclusiveRange(0, 1));
    await _back(tester, 'commitBackGesture');
    await _settle(tester);
    expect(_path, '/inicio/perfil');
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);

    // And the next one, from Perfil.
    await _back(tester, 'startBackGesture', 0);
    await _back(tester, 'updateBackGestureProgress', 1);
    await _back(tester, 'commitBackGesture');
    await _settle(tester);
    expect(_path, '/inicio');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a page left open in another tab, or under a full page, '
      'keeps still', (tester) async {
    await _open(tester);
    appRouter.go('/inicio/perfil');
    await _settle(tester);
    await tester.tap(find.text('Biblioteca'));
    await _settle(tester);
    expect(_path, '/biblioteca');
    // Back from Biblioteca goes home, where Perfil waits as it was.
    await _back(tester, 'startBackGesture', 0);
    await _back(tester, 'commitBackGesture');
    await _settle(tester);
    expect(_path, '/inicio/perfil');

    appRouter.push('/estadisticas');
    await _settle(tester);
    await _back(tester, 'startBackGesture', 0);
    await _back(tester, 'updateBackGestureProgress', 0.5);
    await _back(tester, 'commitBackGesture');
    await _settle(tester);
    expect(_path, '/inicio/perfil');
    expect(tester.takeException(), isNull);
  });
}
