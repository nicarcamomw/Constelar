import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/widgets/racha/racha_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

Widget _app(Widget child, {required Racha racha, required int hour}) =>
    ProviderScope(
      overrides: [
        rachaProvider.overrideWithValue(racha),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 10, hour, 30)),
      ],
      child: MaterialApp(
        locale: const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates
            .followedBy(const [AppLocalizations.delegate])
            .toList(),
        home: Scaffold(body: child),
      ),
    );

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting();
  });

  testWidgets('the sheet shows the week, the next milestone and the best', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const r = Racha(length: 5, best: 9, start: null, today: true, recent: 0x5F);
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(child: RachaSheet()),
        racha: r,
        hour: 15,
      ),
    );
    expect(find.text('5 días seguidos'), findsOneWidget);
    expect(find.text('ÚLTIMOS 7 DÍAS'), findsOneWidget);
    // Thursday 10 Dec is today, the last of the week.
    expect(find.text('J'), findsOneWidget);
    expect(find.text('faltan 2 días'), findsOneWidget);
    expect(find.text('Mejor racha: 9 días'), findsOneWidget);
    // Six lit days on the strip, plus the 3-day milestone, plus the big one.
    expect(find.byIcon(Icons.local_fire_department_rounded), findsNWidgets(8));
  });

  testWidgets('late at night, a streak that waits for today wavers', (
    tester,
  ) async {
    const waiting = Racha(length: 5, best: 9, start: null, today: false);
    await tester.pumpWidget(
      _app(const Center(child: RachaChip()), racha: waiting, hour: 22),
    );
    expect(
      find.bySemanticsLabel('Racha de 5 días: hoy todavía no cuenta'),
      findsOneWidget,
    );
    expect(find.byType(FadeTransition), findsWidgets);
    // Lit, the waver stops: a lit chip asks for no frames.
    const lit = Racha(length: 5, best: 9, start: null, today: true);
    await tester.pumpWidget(
      _app(const Center(child: RachaChip()), racha: lit, hour: 22),
    );
    // The pill eases into its lit colors, then nothing ticks.
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.bySemanticsLabel('Racha de 5 días'), findsOneWidget);
  });
}
