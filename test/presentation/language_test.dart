import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() => Intl.defaultLocale = 'es');

  test(
    'the phone\'s language if Constelar speaks it, else Spanish; a choice wins',
    () {
      expect(
        resolveLocale(AppLanguage.sistema, const Locale('ja', 'JP')),
        const Locale('ja'),
      );
      expect(
        resolveLocale(AppLanguage.sistema, const Locale('fr')),
        const Locale('es'),
      );
      expect(
        resolveLocale(AppLanguage.en, const Locale('ja')),
        const Locale('en'),
      );
    },
  );

  test('every language names the domain', () {
    for (final l in AppLocalizations.supportedLocales.map(
      lookupAppLocalizations,
    )) {
      expect(l.genre('Mundo abierto'), isNotEmpty);
      expect(
        l.genre('Algo nuevo'),
        'Algo nuevo',
        reason: 'unknown genres stay as they are',
      );
    }
    expect(
      lookupAppLocalizations(const Locale('en')).genre('Terror'),
      'Horror',
    );
    expect(lookupAppLocalizations(const Locale('ja')).starsCount(3), '3個の星');
  });

  testWidgets('choosing English in Perfil turns the whole app, and stays', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Biblioteca'), findsOneWidget);

    appRouter.go('/inicio/perfil/ajustes');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.scrollUntilVisible(
      find.text('English'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // Clear the floating nav bar before tapping.
    await Scrollable.ensureVisible(
      tester.element(find.text('English')),
      alignment: 0.5,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('English'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('LANGUAGE'), findsOneWidget);
    // Even in Perfil's list of frames, which used to keep the old names.
    appRouter.pop();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.scrollUntilVisible(
      find.text('FRAME'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Luz', skipOffstage: false), findsNothing);
    expect(find.text('Light', skipOffstage: false), findsWidgets);
    expect(await store.prefs.watch('language').first, 'en');
    expect(Intl.defaultLocale, 'en');
  });
}
