import 'package:constelar/data/cloud/auth_service.dart';
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/profile/welcome_sheet.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';
import 'account_test.dart' show FakeAuth;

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
    AuthService auth,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    final cloud = MemoryCloudStore();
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
                    onPressed: () => maybeShowWelcome(context, ref),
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

  testWidgets('the first time: Entrar con Google signs in and the sky '
      'goes to the cloud; never again after', (tester) async {
    final (prefs, cloud) = await open(tester, FakeAuth());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Bienvenido a Constelar'), findsOneWidget);
    expect(find.text('Seguir sin cuenta'), findsOneWidget);

    await tester.tap(find.text('Entrar con Google'));
    await settle(tester);
    expect(find.text('Bienvenido a Constelar'), findsNothing);
    expect(
      find.text('Hola, Nico. Tu cielo ya está en la nube.'),
      findsOneWidget,
    );
    expect(await prefs.watch('welcome_seen').first, 'yes');
    expect(cloud.profiles['u1']?['name'], 'Nico');

    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Bienvenido a Constelar'), findsNothing);
  });

  testWidgets('a failed sign-in says why, and the sheet stays to try again', (
    tester,
  ) async {
    await open(tester, _BrokenAuth());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    await tester.tap(find.text('Entrar con Google'));
    await settle(tester);
    expect(find.text('No se pudo entrar con Google'), findsOneWidget);
    expect(find.text('Google sign-in returned no ID token'), findsOneWidget);
    expect(find.text('Bienvenido a Constelar'), findsOneWidget);
    expect(find.text('Entrar con Google'), findsOneWidget);
  });

  testWidgets('Seguir sin cuenta closes it, for good', (tester) async {
    final (prefs, _) = await open(tester, FakeAuth());
    await tester.tap(find.text('abrir'));
    await settle(tester);
    await tester.tap(find.text('Seguir sin cuenta'));
    await settle(tester);
    expect(find.text('Bienvenido a Constelar'), findsNothing);
    expect(await prefs.watch('welcome_seen').first, 'yes');
  });

  testWidgets('someone already signed in never sees it', (tester) async {
    final auth = FakeAuth()..current = const CloudUser(uid: 'u1', name: 'Nico');
    await open(tester, auth);
    await tester.tap(find.text('abrir'));
    await settle(tester);
    expect(find.text('Bienvenido a Constelar'), findsNothing);
  });

  test('a failure in a few words', () {
    expect(signInErrorDetail(StateError('no token')), 'no token');
    expect(signInErrorDetail(Exception('x')), '_Exception');
  });
}
