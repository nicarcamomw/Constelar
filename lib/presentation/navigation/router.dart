import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/game.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/sunny/movie.dart' show Movie, MovieStatus;
import '../../domain/sunny/movie_result.dart' show MovieResult, PersonResult;

import '../../core/theme/ambient_palette.dart';
import '../../domain/ambiente/ambiente.dart';
import '../screens/game/studio_screen.dart';
import '../screens/boveda/boveda_screen.dart';
import '../screens/boveda/bovedas_screen.dart';
import '../screens/boveda/public_bovedas_screen.dart';
import '../screens/calendar/calendar_screen.dart';
import '../screens/cronica/cronica_screen.dart';
import '../screens/cronica/duelo_screen.dart';
import '../screens/cronica/hermandad_screen.dart';
import '../screens/cronica/lazo_screen.dart';
import '../screens/cronica/lazos_screen.dart';
import '../screens/cronica/transcend_screen.dart';
import '../screens/explore/sunny_explore_screen.dart';
import '../screens/explore/tsuki_explore_screen.dart';
import '../screens/game/game_detail_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/library/library_screen.dart';
import '../screens/madriguera/madriguera_screen.dart';
import '../screens/profile/about_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/settings_screen.dart';
import '../screens/search/result_sheet.dart';
import '../screens/search/search_screen.dart';
import '../screens/sky/sky_screen.dart';
import '../screens/sunny/pared_screen.dart';
import '../screens/sunny/sun_sky_screen.dart';
import '../widgets/sky/sky_clock.dart' show SkyRouteObserver;
import '../screens/stats/stats_screen.dart';
import '../screens/metas/metas_screen.dart';
import '../screens/travesias/travesias_screen.dart';
import '../screens/usurpador/trophy_reveal_screen.dart';
import '../screens/usurpador/usurpador_screen.dart';
import '../screens/usurpador/usurpadores_screen.dart';
import '../screens/sunny/movies/cine_stats_screen.dart';
import '../screens/sunny/movies/movie_detail_screen.dart';
import '../screens/sunny/movies/movie_library_screen.dart';
import '../screens/sunny/movies/movie_search_screen.dart';
import '../screens/sunny/movies/person_screen.dart';
import '../screens/year/year_screen.dart';
import '../widgets/ambiente/por_ambiente.dart';
import '../widgets/gone_page.dart';
import 'app_shell.dart';
import 'back_preview.dart';
import 'tab_carousel.dart';
import 'warm_tab.dart';
import '../widgets/settled_fade.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// One navigator per tab: tapping the tab you're on finds what scrolls in it.
final branchKeys = List.generate(4, (_) => GlobalKey<NavigatorState>());

final appRouter = GoRouter(
  navigatorKey: _rootKey,
  // Skies rest while a sheet or a dialog covers them.
  observers: [SkyRouteObserver()],
  initialLocation: '/inicio',
  // A link to nowhere (an old one, or a mistyped one): said as anything
  // else that's gone, with the way home.
  errorBuilder: (_, _) => const GonePage(),
  routes: [
    StatefulShellRoute(
      builder: (context, state, shell) =>
          AppShell(shell: shell, branchKeys: branchKeys),
      // Side by side: another tab slides in, through those between.
      navigatorContainerBuilder: (context, shell, children) =>
          TabCarousel(index: shell.currentIndex, children: children),
      branches: [
        StatefulShellBranch(
          navigatorKey: branchKeys[0],
          routes: [
            GoRoute(
              path: '/inicio',
              pageBuilder: (context, state) =>
                  _covered(state, const HomeScreen()),
              routes: [
                // Perfil, from the avatar up top: under the same sky and
                // nav bar, back to Inicio.
                GoRoute(
                  path: 'perfil',
                  pageBuilder: (context, state) => CustomTransitionPage(
                    key: state.pageKey,
                    child: const ProfileScreen(),
                    transitionDuration: const Duration(milliseconds: 300),
                    reverseTransitionDuration: const Duration(
                      milliseconds: 240,
                    ),
                    transitionsBuilder: _surfaceInTab,
                  ),
                  routes: [
                    // Its gear.
                    GoRoute(
                      path: 'ajustes',
                      pageBuilder: (context, state) => CustomTransitionPage(
                        key: state.pageKey,
                        child: const SettingsScreen(),
                        transitionDuration: const Duration(milliseconds: 300),
                        reverseTransitionDuration: const Duration(
                          milliseconds: 240,
                        ),
                        transitionsBuilder: _surfaceInTab,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          navigatorKey: branchKeys[1],
          // Built ahead, off stage (see WarmTab): never on the tap.
          preload: true,
          routes: [
            GoRoute(
              path: '/biblioteca',
              pageBuilder: (context, state) => _covered(
                state,
                const WarmTab(
                  order: 1,
                  child: PorAmbiente(
                    tsuki: LibraryScreen(),
                    sunny: MovieLibraryScreen(),
                  ),
                ),
              ),
              routes: [
                // A status's whole shelf, from its "Ver todos": under the
                // same sky and nav bar.
                GoRoute(
                  path: 'estado/:status',
                  pageBuilder: (context, state) => CustomTransitionPage(
                    key: state.pageKey,
                    child: _AtRest(
                      child: MovieShelfScreen(
                        status: MovieStatus.values.firstWhere(
                          (s) => s.name == state.pathParameters['status'],
                          orElse: () => MovieStatus.porVer,
                        ),
                      ),
                    ),
                    transitionDuration: const Duration(milliseconds: 300),
                    reverseTransitionDuration: const Duration(
                      milliseconds: 240,
                    ),
                    transitionsBuilder: _surfaceInTab,
                  ),
                ),
                // The same in Tsuki: a status's whole shelf of worlds.
                GoRoute(
                  path: 'mundos/:status',
                  pageBuilder: (context, state) => CustomTransitionPage(
                    key: state.pageKey,
                    child: _AtRest(
                      child: GameShelfScreen(
                        status: GameStatus.values.firstWhere(
                          (s) => s.name == state.pathParameters['status'],
                          orElse: () => GameStatus.jugando,
                        ),
                      ),
                    ),
                    transitionDuration: const Duration(milliseconds: 300),
                    reverseTransitionDuration: const Duration(
                      milliseconds: 240,
                    ),
                    transitionsBuilder: _surfaceInTab,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          navigatorKey: branchKeys[2],
          // Built ahead, off stage (see WarmTab): never on the tap.
          preload: true,
          routes: [
            GoRoute(
              path: '/buscar',
              builder: (_, _) => const WarmTab(
                order: 0,
                child: PorAmbiente(
                  tsuki: SearchScreen(),
                  sunny: MovieSearchScreen(),
                ),
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          navigatorKey: branchKeys[3],
          // Built ahead, off stage (see WarmTab): never on the tap. What it
          // shows is only asked for once it's first seen (ExploreAwake).
          preload: true,
          routes: [
            GoRoute(
              path: '/explorar',
              builder: (_, _) => const WarmTab(
                order: 2,
                child: PorAmbiente(
                  tsuki: TsukiExploreScreen(),
                  sunny: SunnyExploreScreen(),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
    // A game opens full screen, over the nav bar.
    GoRoute(
      path: '/juego/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: GameDetailScreen(id: state.pathParameters['id']!),
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        transitionsBuilder: _surface,
      ),
    ),
    // A game from IGDB not yet in the library: its own page, like a movie.
    GoRoute(
      path: '/juego/igdb/:igdb',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) {
        final args = state.extra is ResultPageArgs
            ? state.extra! as ResultPageArgs
            : null;
        return CustomTransitionPage(
          key: state.pageKey,
          child: GameResultPage(
            igdbId: int.tryParse(state.pathParameters['igdb']!) ?? 0,
            initial: args?.result,
            similar: args?.similar ?? true,
          ),
          transitionDuration: const Duration(milliseconds: 340),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          transitionsBuilder: _surface,
        );
      },
    ),
    // A studio's worlds (Team Cherry's), from a world's ficha.
    GoRoute(
      path: '/estudio/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: StudioScreen(
          id: int.tryParse(state.pathParameters['id']!) ?? 0,
          name: state.extra is String ? state.extra! as String : null,
        ),
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        transitionsBuilder: _surface,
      ),
    ),
    // Someone's movies and series (an actor, a director).
    GoRoute(
      path: '/persona/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: PersonScreen(
          id: int.tryParse(state.pathParameters['id']!) ?? 0,
          initial: state.extra is PersonResult
              ? state.extra! as PersonResult
              : null,
        ),
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        transitionsBuilder: _surface,
      ),
    ),
    // A movie of Sunny's cinema, full screen too.
    GoRoute(
      path: '/pelicula/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: MovieDetailScreen(
          id: Uri.decodeComponent(state.pathParameters['id']!),
          initial: state.extra is MovieResult
              ? state.extra! as MovieResult
              : null,
        ),
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/cronica',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const CronicaScreen(),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/pared',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => _surfaced(state, const ParedScreen()),
    ),
    GoRoute(
      path: '/pared/:index',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => _surfaced(
        state,
        ParedChapterScreen(
          index: int.tryParse(state.pathParameters['index'] ?? '') ?? -1,
        ),
      ),
    ),
    GoRoute(
      path: '/lazo/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: LazoScreen(id: state.pathParameters['id'] ?? ''),
        transitionDuration: const Duration(milliseconds: 360),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/lazos',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => _surfaced(
        state,
        LazosScreen(
          view:
              LazosView.values.asNameMap()[state.uri.queryParameters['ver']] ??
              LazosView.mapa,
        ),
      ),
    ),
    GoRoute(
      path: '/duelo/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) =>
          _surfaced(state, DueloScreen(id: state.pathParameters['id'] ?? '')),
    ),
    GoRoute(
      path: '/hermandad/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => _surfaced(
        state,
        HermandadScreen(id: state.pathParameters['id'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/bovedas',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => _surfaced(state, const BovedasScreen()),
    ),
    GoRoute(
      path: '/bovedas/publicas',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => _surfaced(state, const PublicBovedasScreen()),
    ),
    GoRoute(
      path: '/bovedas/publicas/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => _surfaced(
        state,
        PublicBovedaScreen(id: state.pathParameters['id'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/boveda/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) =>
          _surfaced(state, BovedaScreen(id: state.pathParameters['id'] ?? '')),
    ),
    GoRoute(
      path: '/trascender',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const TranscendScreen(),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/cronica/:index',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: CronicaChapterScreen(
          index: int.tryParse(state.pathParameters['index'] ?? '') ?? -1,
        ),
        transitionDuration: const Duration(milliseconds: 360),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/usurpadores',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const UsurpadoresScreen(),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/usurpador/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: UsurpadorScreen(id: state.pathParameters['id']!),
        transitionDuration: const Duration(milliseconds: 520),
        reverseTransitionDuration: const Duration(milliseconds: 360),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/cielo',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const SkyScreen(),
        transitionDuration: const Duration(milliseconds: 520),
        reverseTransitionDuration: const Duration(milliseconds: 360),
        transitionsBuilder: _closingIn(1.06),
      ),
    ),
    // Sunny's own sky.
    GoRoute(
      path: '/cielo-sunny',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const SunSkyScreen(),
        transitionDuration: const Duration(milliseconds: 520),
        reverseTransitionDuration: const Duration(milliseconds: 360),
        transitionsBuilder: _closingIn(1.06),
      ),
    ),
    // Tu año en Constelar: the year told in pages.
    GoRoute(
      path: '/tu-ano',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const YearScreen(),
        transitionDuration: const Duration(milliseconds: 560),
        reverseTransitionDuration: const Duration(milliseconds: 360),
        transitionsBuilder: _closingIn(1.08),
      ),
    ),
    // Privacy, credits, licenses and version.
    GoRoute(
      path: '/acerca',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const AboutScreen(),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    // What's to come, by day.
    GoRoute(
      path: '/calendario',
      parentNavigatorKey: _rootKey,
      pageBuilder: (_, state) => _surfaced(state, const CalendarScreen()),
    ),
    // Sunny's cinema in numbers.
    GoRoute(
      path: '/cine',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const CineStatsScreen(),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/estadisticas',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const StatsScreen(),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/metas',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: MetasScreen(
          year: state.extra is int ? state.extra! as int : null,
        ),
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    GoRoute(
      path: '/travesias',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        // A notice opens the world it speaks of, whichever is on.
        child: switch (Ambiente.values
            .asNameMap()[state.uri.queryParameters['mundo']]) {
          final a? => AmbientScope(ambiente: a, child: const TravesiasScreen()),
          null => const TravesiasScreen(),
        },
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    // La Madriguera: similar games, from a library world or an IGDB result;
    // in Sunny, similar movies and series, from one or TMDB's
    // (passed as extra; without one there's nothing to start from).
    GoRoute(
      path: '/madriguera',
      parentNavigatorKey: _rootKey,
      redirect: (context, state) =>
          state.extra is Game ||
              state.extra is GameResult ||
              state.extra is Movie ||
              state.extra is MovieResult
          ? null
          : '/inicio',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: switch (state.extra) {
          final Game g => MadrigueraScreen.fromGame(g),
          final GameResult r => MadrigueraScreen.fromResult(r),
          final Movie m => MadrigueraScreen.fromMovie(m),
          final MovieResult r => MadrigueraScreen.fromMovieResult(r),
          _ => const SizedBox.shrink(),
        },
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: _surface,
      ),
    ),
    // "Trofeo ganado": over whatever screen is open, which shows through
    // while the void darkens.
    GoRoute(
      path: '/trofeo/:id',
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        opaque: false,
        child: TrophyRevealScreen(id: state.pathParameters['id']!),
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 360),
        transitionsBuilder: (context, animation, _, child) =>
            SettledFade(opacity: animation, child: child),
      ),
    ),
  ],
);

/// How a page comes over another: it fades in while it rises a little,
/// like something surfacing; it leaves the same way, quicker. Only the page
/// that moves is drawn apart; the one below stays.
///
/// No scale: text drawn at a new size has its letters made again, and a
/// page growing 3 % made every letter on it again on each frame (15 to 25
/// ms a frame on a phone on OpenGL ES, the opening of every page stuttered).
/// A tab's own page: it comes with its tab, and gives way to a page of
/// its own opened over it (a whole shelf, Perfil), fading out as that one
/// surfaces, rather than staying under it: the two share the sky, and
/// what each holds would show through the other.
Page<void> _covered(GoRouterState state, Widget child) => CustomTransitionPage(
  key: state.pageKey,
  child: child,
  transitionDuration: Duration.zero,
  reverseTransitionDuration: Duration.zero,
  transitionsBuilder: _givingWay,
);

Widget _givingWay(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondary,
  Widget child,
) => SettledFade(opacity: _fadeAway.animate(secondary), child: child);

/// Gone in the first part of the other's coming (and back in its last
/// part of leaving): the two are never half there together for long.
final _fadeAway = Tween(
  begin: 1.0,
  end: 0.0,
).chain(CurveTween(curve: const Interval(0, 0.45, curve: Curves.easeOut)));

Page<void> _surfaced(GoRouterState state, Widget child) => CustomTransitionPage(
  key: state.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 340),
  reverseTransitionDuration: const Duration(milliseconds: 260),
  transitionsBuilder: _surface,
);

/// A page over the whole screen, tab bar included.
Widget _surface(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondary,
  Widget child,
) => BackPreview(animation: animation, builder: _surfacing, child: child);

/// The same for a page inside a tab, under its bar and over its sky.
Widget _surfaceInTab(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondary,
  Widget child,
) =>
    BackPreview.within(animation: animation, builder: _surfacing, child: child);

Widget _surfacing(Animation<double> animation, Widget child) => Builder(
  builder: (context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    // Still with the phone's animations off: only the fade.
    final still = MediaQuery.disableAnimationsOf(context);
    return SettledFade(
      opacity: curved,
      child: SlideTransition(
        position: still
            ? const AlwaysStoppedAnimation(Offset.zero)
            : _rise.animate(curved),
        child: child,
      ),
    );
  },
);

/// How a sky (or the year) comes: closing in on it from [from] its size.
RouteTransitionsBuilder _closingIn(double from) =>
    (context, animation, _, child) => BackPreview(
      animation: animation,
      builder: (animation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SettledFade(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: from, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
      child: child,
    );

final _rise = Tween(begin: const Offset(0, 0.03), end: Offset.zero);

/// A tab's page of its own (a whole shelf) shares its covers' flights with
/// the ficha, but not with the tab's page it opens over: while it comes or
/// goes, its covers stay in it, rather than each flying from wherever the
/// tab's page had it (some from off the screen).
class _AtRest extends StatefulWidget {
  const _AtRest({required this.child});
  final Widget child;

  @override
  State<_AtRest> createState() => _AtRestState();
}

class _AtRestState extends State<_AtRest> {
  Animation<double>? _route;
  var _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context)?.animation;
    if (route == _route) return;
    _route?.removeStatusListener(_status);
    _route = route?..addStatusListener(_status);
    // Not yet on its first frame: a page being opened can still read as
    // there (its coming starts after it's first built), and the flights
    // are picked from that frame. Once it's drawn, its status says.
    _still = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _route != null) _status(_route!.status);
    });
  }

  void _status(AnimationStatus status) {
    final still = status == AnimationStatus.completed;
    if (still != _still) setState(() => _still = still);
  }

  @override
  void dispose() {
    _route?.removeStatusListener(_status);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      HeroMode(enabled: _still, child: widget.child);
}
