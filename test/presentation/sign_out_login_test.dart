import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/data/cloud/auth_service.dart';
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/screens/home/home_screen.dart';
import 'package:constelar/presentation/screens/profile/login_screen.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';
import 'account_test.dart' show FakeAuth;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('signing out brings the login back, over Inicio', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = FakeAuth()
      ..current = const CloudUser(
        uid: 'u1',
        name: 'Nico',
        email: 'n@example.com',
      );
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('welcome_seen', 'yes');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          authServiceProvider.overrideWithValue(auth),
          cloudStoreProvider.overrideWithValue(MemoryCloudStore()),
        ],
        child: const ConstelarApp(),
      ),
    );
    Future<void> wait([int n = 20]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    // Signed in, and the choice made: no login.
    expect(find.byType(LoginScreen), findsNothing);

    // Off to Perfil, then the session ends.
    appRouter.go('/inicio/perfil');
    await wait(10);
    await auth.signOut();
    await wait();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(await store.prefs.watch('welcome_seen').first, 'no');
    expect(find.text('Un universo espera'), findsOneWidget);

    // Going on without an account, it opens onto Inicio, not Perfil.
    await tester.tap(find.text('Seguir sin cuenta'));
    await wait(30);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);
    expect(await store.prefs.watch('welcome_seen').first, 'yes');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
