import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/data/notifications/notification_service.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/avisos.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/profile/settings_screen.dart';
import 'package:constelar/presentation/state/avisos_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// A phone that says yes and keeps what it's given.
class _FakePhone implements NotificationService {
  int asked = 0;
  int cancelled = 0;
  Set<int> kept = {};
  List<PhoneNotice> waiting = [];
  Set<int> withdrawn = {};

  @override
  Future<bool> permitted({bool ask = false}) async {
    if (ask) asked++;
    return true;
  }

  @override
  Future<void> replaceAll(
    List<PhoneNotice> notices, {
    Set<int> withdraw = const {},
  }) async {
    waiting = notices;
    withdrawn = withdraw;
  }

  @override
  Future<void> cancelAll({Set<int> except = const {}}) async {
    cancelled++;
    kept = except;
    waiting = [];
  }

  @override
  Future<void> showNow(PhoneNotice notice) async {}

  @override
  Future<void> showOngoing(
    PhoneNotice notice, {
    required DateTime since,
  }) async {}

  @override
  Future<void> cancel(int id) async {}
}

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('an awaited game gets a phone notice on its launch day; '
      'the switch in Perfil takes it away', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime(2026, 12, 7, 20);
    final phone = _FakePhone();
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.games.save(
      Game(
        id: 'g1',
        title: 'Estrella Lejana',
        status: GameStatus.pendiente,
        igdbId: 987654,
        addedAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      ),
    );
    await store.prefs.set(
      'estrenos',
      ReleaseCache(
        checkedAt: now,
        items: {'g:g1': ReleaseInfo(date: DateTime(2026, 12, 20))},
      ).encode(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
          notificationServiceProvider.overrideWithValue(phone),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);

    expect(phone.asked, 1, reason: 'asked once, with something to tell');
    final notice = phone.waiting.single;
    expect(notice.channel.name, 'Estrenos');
    expect(notice.title, 'Estrella Lejana ya salió');
    expect(notice.at, DateTime(2026, 12, 20, 10));
    expect(notice.route, '/juego/g1');
    expect(notice.color, AppColors.seron, reason: "a world's, in Tsuki's blue");

    // Turned off in Ajustes: nothing waits.
    appRouter.go('/inicio/perfil/ajustes');
    await _settle(tester);
    final toggle = find.descendant(
      of: find.ancestor(
        of: find.text('Avisos en el teléfono'),
        matching: find.byType(MergeSemantics),
      ),
      matching: find.byType(Switch),
    );
    await tester.scrollUntilVisible(
      toggle,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // Mid-screen, clear of the nav bar over the page's foot.
    await Scrollable.ensureVisible(tester.element(toggle), alignment: 0.5);
    await _settle(tester);
    await tester.tap(toggle);
    await _settle(tester);
    expect(phone.waiting, isEmpty);
    expect(phone.cancelled, greaterThan(0));
    expect(phone.kept, {litNoticeId}, reason: 'a world lit stays told');

    // Back on: scheduled again.
    await tester.tap(toggle);
    await _settle(tester);
    expect(phone.waiting.single.title, 'Estrella Lejana ya salió');
  });

  testWidgets('a streak with nothing yet today calls at nine; progress moves '
      'the call to tomorrow', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime(2026, 12, 7, 18);
    final phone = _FakePhone();
    SeronEntry seen(int day) => SeronEntry(
      key: 'vista:$day',
      source: SeronSource.solenVista,
      amount: 10,
      title: 'Película $day',
      at: DateTime(2026, 12, day, 20),
    );
    final store = MemoryStore(seron: MemorySeronRepository([seen(5), seen(6)]));
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
          notificationServiceProvider.overrideWithValue(phone),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);

    final notice = phone.waiting.single;
    // Lit today, it reaches the first milestone: the call says so.
    expect(notice.title, 'A un día de llegar a 3 días de racha');
    expect(notice.expanded, isTrue);
    // Nothing being crossed or watched: the general words, no buttons.
    expect(notice.body, contains('hasta medianoche'));
    expect(notice.actions, isEmpty);
    expect(notice.channel.name, 'Racha');
    expect(notice.at, DateTime(2026, 12, 7, 21));
    expect(notice.lasts, const Duration(hours: 2));
    expect(notice.route, '/inicio');

    await store.seron.credit([
      SeronCredit(
        key: 'vista:7',
        source: SeronSource.solenVista,
        amount: 10,
        title: 'Película 7',
        at: now,
      ),
    ]);
    await _settle(tester);
    expect(
      phone.waiting.single.title,
      'Tu mejor racha, 3 días, se apaga esta noche',
    );
    expect(phone.waiting.single.at, DateTime(2026, 12, 8, 21));
  });

  testWidgets('a plan made before the phone is ready is not taken for having '
      'asked', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final phone = _FakePhone();
    var ready = false;
    SeronEntry seen(int day) => SeronEntry(
      key: 'vista:$day',
      source: SeronSource.solenVista,
      amount: 10,
      title: 'Película $day',
      at: DateTime(2026, 12, day, 20),
    );
    final store = MemoryStore(seron: MemorySeronRepository([seen(5), seen(6)]));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 18)),
          notificationServiceProvider.overrideWith(
            (ref) => ready ? phone : const NoNotifications(),
          ),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);

    // As main does once the plugin has started.
    ready = true;
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ConstelarApp)),
    )..invalidate(notificationServiceProvider);
    await container.read(avisosSchedulerProvider).sync();
    await _settle(tester);
    expect(phone.asked, 1);
    expect(phone.waiting, hasLength(1));
  });

  testWidgets('the call names what lights the day, and its button lights it '
      'once', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime(2026, 12, 7, 18);
    final phone = _FakePhone();
    SeronEntry seen(int day) => SeronEntry(
      key: 'vista:$day',
      source: SeronSource.solenVista,
      amount: 10,
      title: 'Película $day',
      at: DateTime(2026, 12, day, 20),
    );
    final store = MemoryStore(
      seron: MemorySeronRepository([for (var d = 1; d <= 6; d++) seen(d)]),
    );
    await store.prefs.set('language', 'es');
    await store.games.save(
      Game(
        id: 'h',
        title: 'Hades',
        status: GameStatus.jugando,
        hours: 12,
        addedAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 11, 1),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
          notificationServiceProvider.overrideWithValue(phone),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);

    final notice = phone.waiting.first;
    // The day still dark: nothing in the shade is taken back.
    expect(phone.withdrawn, isEmpty);
    expect(notice.title, 'A un día de llegar a 7 días de racha');
    expect(notice.body, 'Una hora en Hades la mantiene viva hasta medianoche.');
    expect(notice.actions.single.title, 'Sumar una hora');
    expect(notice.color, AppColors.seron, reason: 'only a world keeps it lit');
    // Six days, short of the last call.
    expect(phone.waiting, hasLength(1));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ConstelarApp)),
    );
    final scheduler = container.read(avisosSchedulerProvider);
    final lit = scheduler.kindle(notice.actions.single.id);
    await _settle(tester);
    expect(await lit, isTrue);
    expect((await store.games.watch('h').first)!.hours, 13);
    // Lit: a second tap adds nothing, and the call moves to tomorrow.
    final again = scheduler.kindle(notice.actions.single.id);
    await _settle(tester);
    expect(await again, isFalse);
    expect((await store.games.watch('h').first)!.hours, 13);
    expect(phone.waiting.first.at.day, 8);
    // Tonight's call, already shown or not, is no longer true.
    expect(phone.withdrawn, {
      for (final k in rachaKeysOn('2026-12-07')) Aviso.idOf(k),
    });
    // Seven days now: tomorrow also has its last call.
    final calls = phone.waiting.where((n) => n.channel.id == 'racha');
    expect(calls.map((n) => n.title), [
      'Tu mejor racha, 7 días, se apaga esta noche',
      'Última hora para salvar tu racha de 7 días',
    ]);
  });

  testWidgets('a Travesía a step from done is told on its last day', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 9, 20);
    final phone = _FakePhone();
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.travesias.addAll([
      Travesia(
        id: 'S2026-12-07:0',
        span: TravesiaSpan.semana,
        kind: TravesiaKind.horas,
        target: 5,
        reward: 150,
        start: DateTime(2026, 12, 7),
        end: DateTime(2026, 12, 14),
      ),
    ]);
    await store.games.save(
      Game(
        id: 'g1',
        title: 'Hades',
        status: GameStatus.jugando,
        igdbId: 1,
        hours: 3,
        addedAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 12, 8),
      ),
    );
    await store.seron.credit([
      SeronCredit(
        key: 'horas:igdb:1',
        source: SeronSource.horas,
        amount: 30,
        title: 'Hades',
        at: DateTime(2026, 12, 8, 18),
      ),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
          notificationServiceProvider.overrideWithValue(phone),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    final notice = phone.waiting.singleWhere(
      (n) => n.channel.id == 'travesias',
    );
    expect(notice.title, 'La semana larga termina hoy');
    expect(notice.body, 'Vas 3 de 5: Suma 5 horas esta semana');
    expect(notice.at, DateTime(2026, 12, 13, 11));
    expect(notice.lasts, const Duration(hours: 13));
    expect(notice.color, AppColors.seron);

    // Tapped: that world's, and nothing breaks.
    appRouter.push('/travesias?mundo=sunny');
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });
}
