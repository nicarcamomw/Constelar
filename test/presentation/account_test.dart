import 'dart:async';

import 'package:constelar/data/cloud/auth_service.dart';
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/profile/account_card.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

class FakeAuth implements AuthService {
  final _user = StreamController<CloudUser?>.broadcast();
  CloudUser? current;

  @override
  bool get available => true;

  @override
  Stream<CloudUser?> watchUser() async* {
    yield current;
    yield* _user.stream;
  }

  @override
  Future<CloudUser?> signIn() async {
    current = const CloudUser(uid: 'u1', name: 'Nico', email: 'n@example.com');
    _user.add(current);
    return current;
  }

  @override
  Future<void> signOut() async {
    current = null;
    _user.add(null);
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('signing in brings the library to the cloud; signing out stops', (
    tester,
  ) async {
    final at = DateTime(2026, 11, 30);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hades',
          status: GameStatus.jugando,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    final cloud = MemoryCloudStore();
    final auth = FakeAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          authServiceProvider.overrideWithValue(auth),
          cloudStoreProvider.overrideWithValue(cloud),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: AccountSection()),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('CUENTA'), findsOneWidget);
    expect(find.text('Entrar con Google'), findsOneWidget);

    await tester.tap(find.text('Entrar con Google'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Nico'), findsOneWidget);
    expect(find.text('Todo guardado en la nube'), findsOneWidget);
    expect(cloud.data['u1/games']!['h']!['title'], 'Hades');
    expect(cloud.profiles['u1']!['name'], 'Nico');

    await tester.tap(find.text('Cerrar sesión'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Entrar con Google'), findsOneWidget);
    expect(
      (await store.games.watchAll().first).single.title,
      'Hades',
      reason: 'the phone keeps its library',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('no cloud here (web, tests): no account section', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: MemoryStore().overrides,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AccountSection()),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(SectionLabel), findsNothing);
  });
}
