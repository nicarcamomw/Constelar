import 'dart:math' as math;

import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/movies/tonight_sheet.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Movie film(String title, List<String> genres) => Movie(
    id: title,
    title: title,
    status: MovieStatus.porVer,
    genres: genres,
    runtime: 120,
    addedAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
  final laughs = [
    for (final t in ['Elf', 'Clue', 'Superbad']) film(t, const ['comedia']),
  ];
  final sad = film('Her', const ['drama', 'romance']);

  // A touch is answered a moment after: seen in steps.
  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(WidgetTester tester, List<Movie> toSee, int seed) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TonightSheet(
              key: ValueKey(seed),
              toSee: toSee,
              random: math.Random(seed),
            ),
          ),
        ),
      ),
    );
    await frames(tester);
  }

  /// The title under the cover (the cover itself may say it too).
  String shown(List<Movie> all) => all
      .map((m) => m.title)
      .singleWhere((t) => find.text(t).evaluate().isNotEmpty);

  testWidgets('a mood narrows the pick; touched again, any goes', (
    tester,
  ) async {
    final all = [...laughs, sad];
    for (var seed = 0; seed < 6; seed++) {
      await pump(tester, all, seed);
      expect(find.byType(GlassChip), findsNWidgets(3));
      expect(find.text('Con tensión'), findsNothing, reason: 'none waits');

      await tester.tap(find.text('Para llorar'));
      await frames(tester);
      expect(shown(all), 'Her');
      expect(find.text('Otra'), findsNothing, reason: 'the only one');

      await tester.tap(find.text('Algo liviano'));
      await frames(tester);
      // All three before any comes back, and never twice in a row.
      final round = <String>[shown(all)];
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Otra'));
        await frames(tester);
        round.add(shown(all));
      }
      expect(round.take(3).toSet(), {'Elf', 'Clue', 'Superbad'});
      expect(round.skip(3).toSet(), {'Elf', 'Clue', 'Superbad'});
      expect(round[3], isNot(round[2]));

      await tester.tap(find.text('Algo liviano'));
      await frames(tester);
      final any = <String>{shown(all)};
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Otra'));
        await frames(tester);
        any.add(shown(all));
      }
      expect(any, hasLength(4));
    }
  });

  testWidgets('with one waiting there is no mood to choose', (tester) async {
    await pump(tester, [sad], 1);
    expect(find.byType(GlassChip), findsNothing);
    expect(find.text('Her'), findsWidgets);
  });
}
