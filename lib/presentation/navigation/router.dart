import 'package:go_router/go_router.dart';

import '../screens/home/home_screen.dart';
import '../screens/placeholder_screen.dart';
import 'app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/inicio',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/inicio', builder: (_, _) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/biblioteca',
            builder: (_, _) => const PlaceholderScreen(
              title: 'Biblioteca',
              kanji: '書庫',
              line: 'Tus mundos: jugando, terminados, 100 %, pendientes y apagados.',
              phase: 'Fase 1',
            ),
          ),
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
  ],
);
