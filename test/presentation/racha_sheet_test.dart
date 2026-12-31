import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/state/sky_providers.dart';
import 'package:constelar/presentation/widgets/racha/racha_chip.dart';
import 'package:constelar/presentation/widgets/settled_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

Widget _app(
  Widget child, {
  required Racha racha,
  required int hour,
  List<RachaSpark> sparks = const [],
  MemoryPrefsRepository? prefs,
  RachaKindling kindling = (world: null, series: null),
}) => ProviderScope(
  overrides: [
    rachaProvider.overrideWithValue(racha),
    rachaSparksProvider.overrideWithValue(sparks),
    rachaKindlingProvider.overrideWithValue(kindling),
    // Seen catching fire today already, unless the test says otherwise.
    prefsRepositoryProvider.overrideWithValue(
      prefs ?? MemoryPrefsRepository({'racha_encendida_vista': '2026-12-10'}),
    ),
    clockProvider.overrideWithValue(() => DateTime(2026, 12, 10, hour, 30)),
  ],
  child: MaterialApp(
    locale: const Locale('es'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates.followedBy(
      const [AppLocalizations.delegate],
    ).toList(),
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

  testWidgets('what could light today fits with the letters twice as big', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final at = DateTime(2026, 12, 9);
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(child: RachaSheet()),
        racha: const Racha(length: 5, best: 9, start: null, today: false),
        hour: 15,
        kindling: (
          world: Game(
            id: 'h',
            title: 'Hades',
            status: GameStatus.jugando,
            addedAt: at,
            updatedAt: at,
          ),
          series: null,
        ),
      ),
    );
    expect(find.text('Hades'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    expect(find.byType(SettledFade), findsWidgets);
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

  testWidgets('the sheet says what lit today, a row per work', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const r = Racha(length: 2, best: 9, start: null, today: true, recent: 3);
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(child: RachaSheet()),
        racha: r,
        hour: 15,
        sparks: [
          const RachaSpark(
            title: 'Dune',
            sunny: true,
            what: {SeronSource.solenVista},
          ),
          const RachaSpark(
            title: 'Hades',
            sunny: false,
            what: {SeronSource.horas, SeronSource.estrella},
            hours: 2,
          ),
          for (final t in ['A', 'B', 'C'])
            RachaSpark(
              title: t,
              sunny: true,
              what: const {SeronSource.solenEpisodios},
            ),
        ],
      ),
    );
    expect(find.text('HOY LA ENCENDIÓ'), findsOneWidget);
    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('Vista'), findsOneWidget);
    expect(find.text('+2\u00a0h · Estrella'), findsOneWidget);
    // Four rows, then a count.
    expect(find.text('C'), findsNothing);
    expect(find.text('y 1 más'), findsOneWidget);
    expect(find.byIcon(Icons.wb_sunny_rounded), findsNWidgets(3));
    expect(find.byIcon(Icons.nightlight_round), findsOneWidget);
    // Each day of the week reads whole to a screen reader.
    expect(find.bySemanticsLabel('jueves: con avance'), findsOneWidget);
    expect(find.bySemanticsLabel('lunes: sin avance'), findsOneWidget);
  });

  testWidgets('the first time it is seen lit today, the flame catches', (
    tester,
  ) async {
    final prefs = MemoryPrefsRepository({'racha_encendida_vista': '2026-12-9'});
    const lit = Racha(length: 5, best: 9, start: null, today: true);
    await tester.pumpWidget(
      _app(
        const Center(child: RachaChip()),
        racha: lit,
        hour: 15,
        prefs: prefs,
      ),
    );
    await tester.pump();
    // Still yesterday's chip, a beat before it catches.
    expect(find.text('4'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('5'), findsOneWidget);
    expect(await prefs.watch('racha_encendida_vista').first, '2026-12-10');
    expect(tester.hasRunningAnimations, isFalse);

    // Once a day: opened again, it's simply lit.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _app(
        const Center(child: RachaChip()),
        racha: lit,
        hour: 16,
        prefs: prefs,
      ),
    );
    await tester.pump();
    expect(find.text('5'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('under a sheet the flame waits, and catches once it closes', (
    tester,
  ) async {
    final prefs = MemoryPrefsRepository({'racha_encendida_vista': '2026-12-9'});
    const lit = Racha(length: 5, best: 9, start: null, today: true);
    // Inicio lives in its own navigator, under the root one, as in the app.
    await tester.pumpWidget(
      _app(
        Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => const Center(child: RachaChip()),
          ),
        ),
        racha: lit,
        hour: 15,
        prefs: prefs,
      ),
    );
    final context = tester.element(find.byType(RachaChip));
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => const SizedBox(height: 200),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    // Waiting: still yesterday's count, and nothing written.
    expect(find.text('4'), findsOneWidget);
    expect(await prefs.watch('racha_encendida_vista').first, '2026-12-9');

    Navigator.of(context, rootNavigator: true).pop();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('5'), findsOneWidget);
    expect(await prefs.watch('racha_encendida_vista').first, '2026-12-10');
  });
}
