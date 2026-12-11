import 'package:constelar/data/notifications/notification_service.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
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
  List<PhoneNotice> waiting = [];

  @override
  Future<bool> permitted({bool ask = false}) async {
    if (ask) asked++;
    return true;
  }

  @override
  Future<void> replaceAll(List<PhoneNotice> notices) async {
    waiting = notices;
  }

  @override
  Future<void> cancelAll() async {
    cancelled++;
    waiting = [];
  }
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

    // Turned off in Perfil: nothing waits.
    await tester.tap(find.text('Perfil'));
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
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(toggle);
    await _settle(tester);
    expect(phone.waiting, isEmpty);
    expect(phone.cancelled, greaterThan(0));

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
    expect(notice.title, 'Tu racha de 2 días se apaga esta noche');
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
    expect(phone.waiting.single.title, contains('3 días'));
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
}
