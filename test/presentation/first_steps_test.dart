import 'package:constelar/data/cloud/auth_service.dart' show AuthService;
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/usurpadores/requirement.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/profile/login_gate.dart';
import 'package:constelar/presentation/screens/profile/login_screen.dart';
import 'package:constelar/presentation/screens/welcome/first_steps_screen.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:constelar/presentation/widgets/import/letterboxd_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';
import 'account_test.dart' show FakeAuth;

class _NoCloud extends FakeAuth {
  @override
  bool get available => false;
}

Game _game() => Game(
  id: 'g1',
  title: 'Hades',
  status: GameStatus.terminado,
  addedAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late MemoryStore store;
  late ProviderContainer container;

  Future<void> open(
    WidgetTester tester, {
    AuthService? auth,
    Game? kept,
    Size size = const Size(412, 900),
    double letters = 1,
    String language = 'es',
    bool still = false,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    store = MemoryStore()..prefs.set('first_steps_seen', 'no');
    if (kept != null) await store.games.save(kept);
    container = ProviderContainer(
      overrides: [
        ...store.overrides,
        authServiceProvider.overrideWithValue(auth ?? _NoCloud()),
        cloudStoreProvider.overrideWithValue(MemoryCloudStore()),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                ref
                  ..watch(syncControllerProvider)
                  ..watch(ambienteProvider);
                return Center(
                  child: TextButton(
                    onPressed: () async {
                      if (await maybeShowLogin(context)) return;
                      if (context.mounted) await maybeShowFirstSteps(context);
                    },
                    child: const Text('abrir'),
                  ),
                );
              },
            ),
          ),
        ),
        GoRoute(
          path: '/buscar',
          builder: (_, _) => const Scaffold(body: Text('buscador')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(letters),
              disableAnimations: still,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('abrir'));
  }

  // The skies never stop: no pumpAndSettle.
  Future<void> settle(WidgetTester tester, [int tenths = 14]) async {
    for (var i = 0; i < tenths; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<String?> seen() => store.prefs.watch('first_steps_seen').first;

  Future<void> toTheEnd(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Seguir'));
      await settle(tester);
    }
  }

  testWidgets('four pages, and out to look for the first movie in Sunny', (
    tester,
  ) async {
    await open(tester);
    await settle(tester);
    expect(find.text('Tsuki guarda tus juegos').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Seguir'));
    await settle(tester);
    expect(
      find.text('Sunny guarda tu cine y tus series').hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.text('Seguir'));
    await settle(tester);
    expect(find.textContaining('Akane llega'), findsOneWidget);
    await tester.tap(find.text('Seguir'));
    await settle(tester);
    expect(await seen(), 'no', reason: 'not over yet');

    await tester.tap(find.text('Con una película o serie'));
    await settle(tester);
    expect(find.byType(FirstStepsScreen), findsNothing);
    expect(find.text('buscador'), findsOneWidget);
    expect(container.read(ambienteProvider), Ambiente.sunny);
    expect(await seen(), 'yes');
  });

  testWidgets('a game begins in Tsuki; Letterboxd opens over it', (
    tester,
  ) async {
    await open(tester);
    await settle(tester);
    await toTheEnd(tester);
    await tester.tap(find.text('Traer mi historial de Letterboxd'));
    await settle(tester);
    expect(find.byType(LetterboxdCard), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await settle(tester);
    expect(find.byType(LetterboxdCard), findsNothing);
    await tester.tap(find.text('Con un juego'));
    await settle(tester);
    expect(find.text('buscador'), findsOneWidget);
    expect(container.read(ambienteProvider), Ambiente.tsuki);
  });

  testWidgets('skipped, it stays skipped', (tester) async {
    await open(tester);
    await settle(tester);
    await tester.tap(find.text('Saltar'));
    await settle(tester);
    expect(find.byType(FirstStepsScreen), findsNothing);
    expect(find.text('abrir'), findsOneWidget);
    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.byType(FirstStepsScreen), findsNothing);
  });

  testWidgets('back goes a page back, and out from the first', (tester) async {
    await open(tester);
    await settle(tester);
    await tester.tap(find.text('Seguir'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Tsuki guarda tus juegos').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(FirstStepsScreen), findsNothing);
    expect(await seen(), 'yes');
  });

  testWidgets('someone with a library never sees it', (tester) async {
    await open(tester, kept: _game());
    await settle(tester);
    expect(find.byType(FirstStepsScreen), findsNothing);
    expect(await seen(), 'yes');
  });

  testWidgets('the login opens onto it, without an account', (tester) async {
    await open(tester, auth: FakeAuth());
    await settle(tester, 40);
    await tester.tap(find.text('Seguir sin cuenta'));
    // The gate halfway open, then gone with its picture.
    await settle(tester, 6);
    final gate = find.descendant(
      of: find.byType(FirstStepsScreen),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is GatePainter,
      ),
    );
    expect(gate, findsOneWidget);
    final painter = tester.widget<CustomPaint>(gate).painter! as GatePainter;
    expect(painter.route.value, inExclusiveRange(0.3, 0.9));
    expect(tester.takeException(), isNull);
    await settle(tester, 20);
    expect(gate, findsNothing);
    expect(tester.takeException(), isNull);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Tsuki guarda tus juegos').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Saltar'));
    await settle(tester);
    expect(find.text('abrir').hitTestable(), findsOneWidget);
  });

  testWidgets('the login opens onto it with a new account, too', (
    tester,
  ) async {
    await open(tester, auth: FakeAuth());
    await settle(tester, 40);
    await tester.tap(find.text('Ingresar con Google'));
    await settle(tester, 50);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(FirstStepsScreen), findsOneWidget);
  });

  testWidgets('with reduced motion it fades and jumps, no gate', (
    tester,
  ) async {
    await open(tester, auth: FakeAuth(), still: true);
    await settle(tester);
    await tester.tap(find.text('Seguir sin cuenta'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Seguir'));
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Sunny guarda tu cine y tus series').hitTestable(),
      findsOneWidget,
    );
  });

  for (final (size, letters, language) in const [
    (Size(320, 480), 1.0, 'es'),
    (Size(360, 720), 2.0, 'es'),
    (Size(860, 390), 1.0, 'en'),
    (Size(1000, 1300), 1.0, 'ja'),
  ]) {
    testWidgets('it lays out whole at $size, letters $letters, $language', (
      tester,
    ) async {
      await open(tester, size: size, letters: letters, language: language);
      await settle(tester);
      final l = lookupAppLocalizations(Locale(language));
      for (var i = 0; i < 3; i++) {
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(l.firstStepsNext));
        await settle(tester);
      }
      expect(tester.takeException(), isNull);
      // Everything on the last page can be reached.
      await tester.ensureVisible(find.text(l.firstStepsLetterboxd));
      await settle(tester, 3);
      expect(find.text(l.firstStepsLetterboxd).hitTestable(), findsOneWidget);
    });
  }

  test('Akane does come with the first finished game, as it says', () {
    final now = DateTime(2026, 2);
    final seron = SeronRules.creditsFor(
      _game(),
      now,
    ).fold(0, (sum, c) => sum + c.amount);
    final p = ControllerProgress(seron: seron, games: [_game()]);
    expect(UsurpadorCatalog.akane.isEarnable(p), isTrue);
  });
}
