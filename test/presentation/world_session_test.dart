import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/data/notifications/notification_service.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/state/avisos_providers.dart'
    show notificationServiceProvider;
import 'package:constelar/presentation/state/session_providers.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a world lit counts its time, and adds it when put out', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var now = DateTime(2026, 12, 20, 21);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hollow Knight',
          status: GameStatus.jugando,
          hours: 3,
          addedAt: now,
          updatedAt: now,
        ),
      ]),
    );
    final container = ProviderContainer(
      overrides: [
        ...store.overrides,
        gameSearchServiceProvider.overrideWithValue(DemoGameSearch()),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GameDetailScreen(id: 'h'),
        ),
      ),
    );
    Future<void> wait([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait(12);
    expect(find.text('Encender este mundo'), findsOneWidget);
    await tester.tap(find.text('Encender este mundo'));
    await wait();
    expect(find.text('ENCENDIDO'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);

    // An hour and a half later, the clock says so.
    now = now.add(const Duration(hours: 1, minutes: 30));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:30:00'), findsOneWidget);

    await tester.tap(find.text('Apagar'));
    await wait();
    final game = await store.games.watch('h').first;
    expect(game!.hours, 4.5);
    // And into its journal.
    final session = (await store.games.watchEvents('h').first).last;
    expect(session.kind, GameEventKind.session);
    expect(session.hours, 1.5);
    expect(find.text('Encender este mundo'), findsOneWidget);
    expect(find.text('+1,5\u00a0h a Hollow Knight'), findsOneWidget);

    // A word about it, from the notice.
    await tester.tap(find.text('Anotar'));
    await wait();
    expect(find.text('Editar sesión'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Vencí a Hornet');
    await tester.tap(find.byTooltip('Más tiempo'));
    await wait(1);
    await tester.tap(find.text('Guardar'));
    await wait();
    final told = (await store.games.watchEvents('h').first).last;
    expect((told.hours, told.note), (2, 'Vencí a Hornet'));
    expect((await store.games.watch('h').first)!.hours, 5);
    await tester.pump(const Duration(seconds: 6));

    // And one written by hand, for yesterday.
    await tester.tap(find.byTooltip('Anotar una sesión').first);
    await wait();
    expect(find.text('Hoy'), findsWidgets);
    await tester.tap(find.byTooltip('Un día antes'));
    await tester.tap(find.byTooltip('Menos tiempo'));
    await wait(2);
    expect(find.text('Ayer'), findsOneWidget);
    await tester.tap(find.text('Guardar'));
    await wait();
    final events = await store.games.watchEvents('h').first;
    final byHand = events.firstWhere((e) => e.hours == 0.5);
    expect(byHand.at, now.subtract(const Duration(days: 1)));
    expect((await store.games.watch('h').first)!.hours, 5.5);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('lit too long: left unanswered it stays, refused it adds none', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var now = DateTime(2026, 12, 20, 9);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hollow Knight',
          status: GameStatus.jugando,
          hours: 3,
          addedAt: now,
          updatedAt: now,
        ),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(DemoGameSearch()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GameDetailScreen(id: 'h'),
        ),
      ),
    );
    Future<void> wait([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait(12);
    await tester.tap(find.text('Encender este mundo'));
    await wait();
    now = now.add(const Duration(hours: 10));
    await tester.pump(const Duration(seconds: 1));

    // A touch outside the question isn't an answer.
    await tester.tap(find.text('Apagar'));
    await wait();
    expect(find.text('No sumar'), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await wait();
    expect(find.text('No sumar'), findsNothing);
    expect(find.text('ENCENDIDO'), findsOneWidget);
    expect((await store.games.watch('h').first)!.hours, 3);

    await tester.tap(find.text('Apagar'));
    await wait();
    await tester.tap(find.text('No sumar'));
    await wait();
    expect(find.text('Encender este mundo'), findsOneWidget);
    expect(find.text('Apagado, sin sumar horas'), findsOneWidget);
    expect((await store.games.watch('h').first)!.hours, 3);
    await tester.pump(const Duration(seconds: 6));
  });

  test(
    'the phone shows the lit world, counting, and its button puts it out',
    () async {
      var now = DateTime(2026, 12, 20, 21);
      final store = MemoryStore(
        games: MemoryGameRepository([
          Game(
            id: 'h',
            title: 'Hollow Knight',
            status: GameStatus.jugando,
            addedAt: now,
            updatedAt: now,
          ),
        ]),
      );
      final phone = _Phone();
      final container = ProviderContainer(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
          notificationServiceProvider.overrideWithValue(phone),
        ],
      );
      addTearDown(container.dispose);
      container.listen(sessionNoticeProvider, (_, _) {});
      Future<void> settle() =>
          Future<void>.delayed(const Duration(milliseconds: 50));

      await container.read(sessionActionsProvider).start('h');
      await settle();
      expect(phone.shown?.title, 'Hollow Knight');
      expect(phone.shown?.mark, NoticeMark.tsuki);
      expect(phone.since!.isAtSameMomentAs(now), isTrue);
      expect(phone.shown?.actions.single.id, sessionEndAction);

      now = now.add(const Duration(minutes: 30));
      expect(
        await container.read(sessionNoticeProvider).act(sessionEndAction),
        isTrue,
      );
      await settle();
      expect(phone.cancelled, isNotEmpty);
      expect((await store.games.watch('h').first)!.hours, 0.5);
      expect(await container.read(sessionNoticeProvider).act('otra'), isFalse);

      // Put out from two places at once: its time counts once.
      final actions = container.read(sessionActionsProvider);
      await actions.start('h');
      await settle();
      final lit = container.read(worldSessionProvider)!;
      now = now.add(const Duration(hours: 1));
      expect(await Future.wait([actions.end(lit), actions.end(lit)]), [1, 0]);
      expect((await store.games.watch('h').first)!.hours, 1.5);

      // Left lit for days: the notice's button doesn't add them unasked.
      await actions.start('h');
      await settle();
      now = now.add(const Duration(days: 3));
      expect(
        await container.read(sessionNoticeProvider).act(sessionEndAction),
        isTrue,
      );
      await settle();
      expect(container.read(worldSessionProvider), isNotNull);
      expect((await store.games.watch('h').first)!.hours, 1.5);
    },
  );
}

class _Phone implements NotificationService {
  PhoneNotice? shown;
  DateTime? since;
  final cancelled = <int>[];

  @override
  Future<void> showOngoing(
    PhoneNotice notice, {
    required DateTime since,
  }) async {
    shown = notice;
    this.since = since;
  }

  @override
  Future<void> cancel(int id) async => cancelled.add(id);

  @override
  Future<bool> permitted({bool ask = false}) async => true;
  @override
  Future<void> replaceAll(
    List<PhoneNotice> notices, {
    Set<int> withdraw = const {},
  }) async {}
  @override
  Future<void> cancelAll({Set<int> except = const {}}) async {}
  @override
  Future<void> showNow(PhoneNotice notice) async {}
}
