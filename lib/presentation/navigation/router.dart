import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../screens/game/game_detail_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/library/library_screen.dart';
import '../screens/placeholder_screen.dart';
import 'app_shell.dart';

final _rootKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/inicio',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/inicio', builder: (_, _) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/biblioteca', builder: (_, _) => const LibraryScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/buscar',
            builder: (_, _) => const PlaceholderScreen(
              title: 'Buscar',
              kanji: '探',
              line: 'Encuentra cualquier juego y súmalo a tu biblioteca.',
              phase: 'Fase 2 · IGDB',
            ),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/perfil',
            builder: (_, _) => const PlaceholderScreen(
              title: 'Perfil',
              kanji: '己',
              line: 'Tu rango, tus máscaras de Usurpador y el cielo de Asobi.',
              phase: 'Fases 3 y 4',
            ),
          ),
        ]),
      ],
    ),
    // A game opens full screen, over the nav bar.
    GoRoute(
      path: '/juego/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: GameDetailScreen(id: state.pathParameters['id']!),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: (context, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: child,
        ),
      ),
    ),
  ],
);
