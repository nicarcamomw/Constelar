import 'dart:async';

import 'package:constelar/data/cloud/auth_service.dart';
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/profile/login_screen.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';
import 'account_test.dart' show FakeAuth;

/// Signs in, but the cloud never answers.
class _SilentCloud extends MemoryCloudStore {
  @override
  Future<Map<String, Map<String, Object?>>> readAll(String uid, String c) =>
      Completer<Map<String, Map<String, Object?>>>().future;
}

/// Signs in, and the cloud fails.
class _DeadCloud extends MemoryCloudStore {
  @override
  Future<Map<String, Map<String, Object?>>> readAll(String uid, String c) =>
      Future.error(StateError('unavailable'));
}

/// The Controller closes Google's sheet.
class _ShyAuth extends FakeAuth {
  @override
  Future<CloudUser?> signIn() async => null;
}

/// Google says no, with Firebase's reason.
class _BrokenAuth extends FakeAuth {
  @override
  Future<CloudUser?> signIn() async =>
      throw StateError('Google sign-in returned no ID token');
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<(MemoryPrefsRepository, MemoryCloudStore)> open(
    WidgetTester tester,
    AuthService auth, {
    MemoryCloudStore? cloudStore,
    Size size = const Size(412, 900),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    final cloud = cloudStore ?? MemoryCloudStore();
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
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                // The sync starts listening, as in the app.
                ref.watch(syncControllerProvider);
                return Center(
                  child: TextButton(
                    onPressed: () => maybeShowLogin(context),
                    child: const Text('abrir'),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (store.prefs, cloud);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the first time: Ingresar con Google signs in and the sky '
      'goes to the cloud; never again after', (tester) async {
    final (prefs, cloud) = await open(tester, FakeAuth());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Un universo espera'), findsOneWidget);
    expect(find.text('Seguir sin cuenta'), findsOneWidget);

    await tester.tap(find.text('Ingresar con Google'));
    await settle(tester);
    expect(find.text('Hola, Nico'), findsOneWidget);
    expect(find.text('El cielo ya llegó.'), findsOneWidget);
    // On to the app by itself.
    await settle(tester);
    await settle(tester);
    expect(find.byType(LoginScreen), findsNothing);
    expect(await prefs.watch('welcome_seen').first, 'yes');
    expect(cloud.profiles['u1']?['name'], 'Nico');

    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Un universo espera'), findsNothing);
  });

  testWidgets('a failed sign-in says why, and the login stays to try again', (
    tester,
  ) async {
    await open(tester, _BrokenAuth());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    await tester.tap(find.text('Ingresar con Google'));
    await settle(tester);
    expect(find.text('No se pudo ingresar con Google'), findsOneWidget);
    expect(find.text('Google sign-in returned no ID token'), findsOneWidget);
    expect(find.text('Un universo espera'), findsOneWidget);
    expect(find.text('Ingresar con Google'), findsOneWidget);
  });

  testWidgets('a slow cloud keeps nobody at the door', (tester) async {
    await open(tester, FakeAuth(), cloudStore: _SilentCloud());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    await tester.tap(find.text('Ingresar con Google'));
    await settle(tester);
    expect(find.text('Trayendo el cielo…'), findsOneWidget);
    expect(find.text('Seguir sin cuenta').hitTestable(), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.text('El cielo sigue llegando: va a ir apareciendo.'),
      findsOneWidget,
    );
    await settle(tester);
    await settle(tester);
    await settle(tester);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('a cloud that fails is told, not called saved', (tester) async {
    await open(tester, FakeAuth(), cloudStore: _DeadCloud());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    await tester.tap(find.text('Ingresar con Google'));
    await settle(tester);
    expect(find.textContaining('la nube no respondió'), findsOneWidget);
    expect(find.text('El cielo ya llegó.'), findsNothing);
    await settle(tester);
    await settle(tester);
  });

  testWidgets('backing out of Google leaves the login as it was', (
    tester,
  ) async {
    await open(tester, _ShyAuth());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    await tester.tap(find.text('Ingresar con Google'));
    await settle(tester);
    expect(find.text('Ingresar con Google'), findsOneWidget);
    expect(find.text('No se pudo ingresar con Google'), findsNothing);
  });

  testWidgets('it fits a small phone, scrolling if it must', (tester) async {
    await open(tester, FakeAuth(), size: const Size(320, 480));
    await tester.tap(find.text('abrir'));
    await settle(tester);
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Seguir sin cuenta'));
    await tester.pump();
    expect(find.text('Seguir sin cuenta').hitTestable(), findsOneWidget);
  });

  testWidgets('Seguir sin cuenta closes it, for good', (tester) async {
    final (prefs, _) = await open(tester, FakeAuth());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    await tester.tap(find.text('Seguir sin cuenta'));
    await settle(tester);
    expect(find.text('Un universo espera'), findsNothing);
    expect(await prefs.watch('welcome_seen').first, 'yes');
  });

  testWidgets('someone already signed in never sees it', (tester) async {
    final auth = FakeAuth()..current = const CloudUser(uid: 'u1', name: 'Nico');
    await open(tester, auth);
    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Un universo espera'), findsNothing);
  });

  testWidgets('back on a new phone without its session, it asks again; '
      'without an account by choice, it doesn\'t', (tester) async {
    // The phone it comes from: signed in, and that's remembered.
    final auth = FakeAuth()..current = const CloudUser(uid: 'u1', name: 'Nico');
    final (prefs, _) = await open(tester, auth);
    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Un universo espera'), findsNothing);
    expect(await prefs.watch('con_cuenta').first, 'yes');

    // The same library, with nobody signed in.
    auth.current = null;
    await auth.signOut();
    await settle(tester);
    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Un universo espera'), findsOneWidget);

    await tester.tap(find.text('Seguir sin cuenta'));
    await settle(tester);
    await settle(tester);
    expect(await prefs.watch('con_cuenta').first, 'no');
    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Un universo espera'), findsNothing);
  });

  test('a failure in a few words', () {
    expect(signInErrorDetail(StateError('no token')), 'no token');
    expect(signInErrorDetail(Exception('x')), '_Exception');
  });
}
