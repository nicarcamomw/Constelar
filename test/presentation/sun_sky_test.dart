import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/screens/sunny/sun_sky_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('what was seen goes round the sun, one orbit per genre', (
    tester,
  ) async {
    final store = MemoryStore();
    final t = DateTime(2026);
    for (final (k, g) in ['drama', 'drama', 'terror'].indexed) {
      await store.movies.save(
        Movie(
          id: 'm$k',
          title: 'Título $k',
          status: MovieStatus.vista,
          genres: [g],
          addedAt: t,
          updatedAt: t,
        ),
      );
    }
    await store.movies.save(
      Movie(
        id: 'p',
        title: 'Pendiente',
        status: MovieStatus.porVer,
        genres: const ['drama'],
        addedAt: t,
        updatedAt: t,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SunSkyScreen(),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('El cielo de Sunny'), findsOneWidget);
    expect(find.text('3 brasas · 2 órbitas'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
