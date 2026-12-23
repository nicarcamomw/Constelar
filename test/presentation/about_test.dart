import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/profile/about_screen.dart';
import 'package:constelar/presentation/screens/profile/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  /// The app at [route], in [language], on a small phone with large text.
  Future<void> open(WidgetTester tester, String route, String language) async {
    tester.view.physicalSize = const Size(360 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryStore();
    await store.prefs.set('language', language);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          appVersionProvider.overrideWith((ref) async => '0.1.1 (277)'),
        ],
        child: const ConstelarApp(),
      ),
    );
    appRouter.go(route);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Stands in for the phone's browser: what it's asked to open.
  List<String> browser(WidgetTester tester, {bool works = true}) {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final opened = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'launch') return true;
      opened.add((call.arguments as Map)['url'] as String);
      return works;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return opened;
  }

  Future<void> close(WidgetTester tester) async {
    appRouter.go('/inicio');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  }

  for (final language in ['es', 'en', 'ja']) {
    testWidgets('Acerca de fits and credits everyone, in $language', (
      tester,
    ) async {
      await open(tester, '/acerca', language);
      expect(find.textContaining('0.1.1 (277)'), findsOneWidget);
      final seen = <String>{};
      for (var i = 0; i < 12; i++) {
        for (final t in tester.widgetList<Text>(find.byType(Text))) {
          seen.add(t.data ?? '');
        }
        await tester.drag(find.byType(ListView).last, const Offset(0, -250));
        await tester.pump(const Duration(milliseconds: 300));
      }
      final all = seen.join('\n');
      for (final who in ['IGDB', 'TMDB', 'IMDb', 'JustWatch', 'NASA SVS']) {
        expect(all, contains(who));
      }
      // To the letter: TMDB asks for it.
      expect(
        all,
        contains('uses the TMDB API but is not endorsed or certified by TMDB'),
      );
      await close(tester);
    });
  }

  testWidgets('from the login, the policy can be read before signing in', (
    tester,
  ) async {
    await open(tester, '/inicio', 'es');
    final app = tester.element(find.byType(Scaffold).first);
    Navigator.of(app, rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()))
        .ignore();
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final link = find.text('Política de privacidad');
    // On a phone this small it's a little further down.
    await tester.ensureVisible(link);
    await tester.pump();
    expect(link.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    final opened = browser(tester);
    await tester.tap(link);
    await tester.pump(const Duration(milliseconds: 100));
    expect(opened, [privacyPolicyUrl]);
    await close(tester);
  });

  testWidgets('the policy opens in the language read; and it says so when '
      'it cannot open', (tester) async {
    await open(tester, '/acerca', 'ja');
    final opened = browser(tester);
    await tester.tap(find.text('プライバシーポリシー'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opened, ['$privacyPolicyUrl#en']);
    browser(tester, works: false);
    await tester.tap(find.text('プライバシーポリシー'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('リンクを開けませんでした'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await close(tester);
  });
}
