import 'hands_off.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../core/frame_log.dart';
import '../widgets/drawn_in.dart';
import '../widgets/glow.dart';
import '../widgets/glow_decoration.dart';
import '../screens/profile/login_screen.dart';
import '../screens/welcome/first_steps_screen.dart';

import 'package:go_router/go_router.dart';

import '../../core/theme/ambient_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/constelar_icons.dart';
import '../../core/theme/tokens.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../data/cloud/auth_service.dart' show CloudUser;
import '../state/ambiente_providers.dart';
import '../state/cloud_providers.dart' show cloudUserProvider;
import '../state/avisos_providers.dart';
import '../state/read_awake.dart';
import '../state/estrenos_providers.dart';
import '../state/explore_providers.dart'
    show exploreFamiliesProvider, exploreKnownProvider, exploreMissedProvider;
import '../state/library_providers.dart' show gamesProvider;
import '../state/lore_providers.dart';
import '../state/movie_providers.dart'
    show
        moviesProvider,
        movieSearchServiceProvider,
        tmdbProxyUrl,
        movieFeedProvider,
        movieFeedPagesProvider,
        movieStreamingProvider,
        movieRecentSearchesProvider,
        ownedMovieProvider,
        searchHideOwnedProvider,
        searchLogosProvider;
import '../state/profile_news_providers.dart';
import '../state/search_providers.dart'
    show
        gameSearchServiceProvider,
        igdbProxyUrl,
        trendingProvider,
        gameRecentSearchesProvider,
        gameSearchHideOwnedProvider,
        libraryByIgdbProvider,
        searchConsolesProvider;
import '../widgets/glass/glass.dart';
import '../widgets/pressable.dart';
import '../widgets/ambiente/ambient_crossfade.dart';
import '../widgets/ambiente/ambient_backdrop.dart';
import '../widgets/ambiente/world_rehearsal.dart';
import '../widgets/season/season_sky.dart';
import '../widgets/racha/racha_horizon.dart';
import '../widgets/sky/sky_parallax.dart';
import '../../l10n/l10n.dart';
import '../widgets/glass/glide_light.dart';
import '../../data/remote/cover_cache.dart';
import '../../domain/sunny/movie_result.dart';
import '../perf/lab.dart';
import '../widgets/settled_fade.dart';
import '../state/search_page_providers.dart';
import '../widgets/explore/hero_sky.dart' show HeroLightLayer;
import 'tab_carousel.dart';

/// The frame around every tab: one sky behind everything (so it never
/// restarts between tabs, and opens the other ambiente's sky when the
/// switch turns) and a floating glass nav bar.
///
/// The bar:
/// - a light that slides to the tab you pick, in the ambiente's color, with
///   each ambiente's own icons (the moon or the sun at home);
/// - tapping the tab you're on goes back to its top;
/// - holding Inicio switches between Tsuki and Sunny;
/// - it steps aside while you scroll down or type, and comes back when you
///   scroll up;
/// - Android's back goes to Inicio before leaving the app.
/// The Buscar tab's place in the bar.
const searchTab = 2;

/// Explorar's.
const exploreTab = 3;

/// Asks Buscar's field for the keyboard: bumped when Buscar is tapped while
/// already open. That world's search screen listens and takes focus (the
/// other waits built, and would hear of it as its world comes).
class SearchFocusNotifier extends Notifier<(int, Ambiente?)> {
  @override
  (int, Ambiente?) build() => (0, null);
  void request(Ambiente world) => state = (state.$1 + 1, world);
}

final searchFocusProvider =
    NotifierProvider<SearchFocusNotifier, (int, Ambiente?)>(
      SearchFocusNotifier.new,
    );

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell, this.branchKeys});

  final StatefulNavigationShell shell;

  /// Each tab's navigator, to find what scrolls in it.
  final List<GlobalKey<NavigatorState>>? branchKeys;

  static List<IconData> icons(Ambiente a) => a == Ambiente.sunny
      ? const [
          ConstelarIcons.sun,
          Icons.video_library_rounded,
          Icons.manage_search_rounded,
          Icons.explore_rounded,
        ]
      : const [
          ConstelarIcons.moon,
          Icons.grid_view_rounded,
          Icons.travel_explore_rounded,
          Icons.explore_rounded,
        ];

  static List<String> labels(AppLocalizations l) => [
    l.navHome,
    l.navLibrary,
    l.navSearch,
    l.navExplore,
  ];

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// Stepped aside while scrolling down. A notifier, not state: hiding the
  /// bar rebuilds the bar only, never the tabs under it.
  final _away = ValueNotifier(false);

  /// What waits for the first animations to pass; dropped with the shell.
  final _later = <Timer>[];

  @override
  void initState() {
    super.initState();
    ambienteWave.addListener(_waved);
    // The session ends (signed out, the account deleted): back to the login,
    // over Inicio.
    _signedIn = ref.listenManual(cloudUserProvider, (before, now) {
      final ended = before?.value != null && now.hasValue && now.value == null;
      if (ended && mounted) _backToLogin();
    });
    // Once the first frame is up: what came out of what's awaited.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && loginFirst) openOnLogin(context);
      if (mounted) ref.read(estrenosRefresherProvider).refreshIfStale();
      // The login, if it was due but not known in time to open on it.
      _later.add(
        Timer(const Duration(milliseconds: 900), () async {
          if (!mounted || await maybeShowLogin(context)) return;
          // No login to come first (no cloud, or chosen before): the first
          // steps by themselves, for whoever has nothing kept yet.
          if (mounted) await maybeShowFirstSteps(context);
        }),
      );
      // Buscar's lists after that: their decoding stays out of the way of
      // the first animations.
      _later.add(
        Timer(const Duration(milliseconds: 1800), () {
          if (!mounted) return;
          _keepSearchReady();
          _warmUpSearch();
          // The story in the app's language, so the first chapter opened
          // never shows a moment of the original.
          ref
              .read(
                loreTextsProvider(Localizations.localeOf(context).languageCode)
                    .future,
              )
              .ignore();
        }),
      );
      // Then the library's latest fichas, one by one: kept on the phone,
      // they open with everything at once instead of waiting for the net.
      _later.add(
        Timer(const Duration(seconds: 4), () {
          if (mounted) _prefetchLibrary().ignore();
        }),
      );
    });
    // The phone's notices follow the library: a game marked as playing, a
    // series dropped, a new launch day.
    ref.listenManual(
      avisosSignatureProvider,
      (_, _) => ref.read(avisosSchedulerProvider).sync(),
      fireImmediately: true,
    );
  }

  /// Both Buscar tabs' first lists, asked now: opening either is instant,
  /// and the servers (asleep after a while) are awake by the first search.
  /// Only with the real servers; the demo ones have nothing to wake.
  void _warmUpSearch() {
    // Their first covers and posters too, onto the phone: the first look
    // at either shows its pictures at once instead of filling in.
    if (igdbProxyUrl.isNotEmpty) {
      ref
          .read(trendingProvider.future)
          .then(
            (games) => _keepPictures([
              for (final g in games.take(12))
                g.coverUrl(size: 't_cover_big_2x'),
            ]),
          )
          .ignore();
    }
    if (tmdbProxyUrl.isNotEmpty) {
      final movies = ref.read(movieSearchServiceProvider);
      // Todo, Películas and Series: switching between them is instant too.
      for (final series in const [null, false, true]) {
        final first = movies.trending(series: series);
        if (series == null) {
          first
              .then(
                (page) => _keepPictures([
                  for (final r in page.items.take(12))
                    MovieResult.image(r.poster),
                ]),
              )
              .ignore();
        } else {
          first.ignore();
        }
      }
    }
  }

  /// What either Buscar shows before a word is typed, kept current from
  /// here. A tab out of sight doesn't hear its data change (Riverpod
  /// pauses it), so it would be built half empty ahead of time and fill
  /// in on the first visit, in the middle of the tab's arrival. Held from
  /// the nav bar, always in sight, it's there whole when the tab is built.
  void _keepSearchReady() {
    void keep(ProviderListenable<Object?> p) => ref.listenManual(p, (_, _) {});
    for (final p in <ProviderListenable<Object?>>[
      trendingProvider,
      libraryByIgdbProvider,
      searchConsolesProvider,
      gameSearchHideOwnedProvider,
      gameRecentSearchesProvider,
      ownedMovieProvider,
      gameFilterGenresProvider,
      movieFilterGenresProvider,
      exploreFamiliesProvider,
      searchHideOwnedProvider,
      searchLogosProvider,
      movieRecentSearchesProvider,
    ]) {
      keep(p);
    }
    // Sunny's first posters, and where each streams (shown on them).
    final streaming = <Object>{};
    ref.listenManual(movieFeedPagesProvider(ref.read(movieFeedProvider)), (
      _,
      paged,
    ) {
      if (!ref.read(searchLogosProvider)) return;
      for (final r in paged.items.take(12)) {
        if (streaming.add(r.ref)) keep(movieStreamingProvider(r.ref));
      }
    }, fireImmediately: true);
  }

  /// Fetches [urls] to the covers' cache one at a time, quietly; a picture
  /// that fails is simply fetched again when it's shown.
  Future<void> _keepPictures(List<String?> urls) async {
    for (final url in urls) {
      if (!mounted) return;
      if (url == null) continue;
      try {
        await coverCache.getSingleFile(url);
      } on Object {
        // Shown later, tried again then.
      }
    }
  }

  /// The fichas you're most likely to open next: the titles and games
  /// touched last. One at a time and a breath apart, so the servers' per
  /// phone limits never notice, and they stop when the app goes.
  Future<void> _prefetchLibrary() async {
    const gap = Duration(milliseconds: 250);
    if (tmdbProxyUrl.isNotEmpty) {
      final movies = [...await ref.readAwake(moviesProvider.future)]
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      if (!mounted) return;
      final service = ref.read(movieSearchServiceProvider);
      for (final m in movies.take(12)) {
        final t = m.ref;
        if (!mounted) return;
        if (t == null) continue;
        await service
            .movie(t.id, series: t.series)
            .then<void>((_) {}, onError: (Object _) {});
        await Future<void>.delayed(gap);
      }
    }
    if (igdbProxyUrl.isNotEmpty && mounted) {
      final games = [...await ref.readAwake(gamesProvider.future)]
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      if (!mounted) return;
      final service = ref.read(gameSearchServiceProvider);
      for (final g in games.take(8)) {
        final id = g.igdbId;
        if (!mounted) return;
        if (id == null) continue;
        await service.game(id).then<void>((_) {}, onError: (Object _) {});
        await Future<void>.delayed(gap);
      }
    }
  }

  late final ProviderSubscription<AsyncValue<CloudUser?>> _signedIn;

  /// Whatever was open over the tabs closes, Inicio comes up under the
  /// login, and the login comes over it.
  void _backToLogin() {
    Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
    // Inicio itself, not a page over it (Perfil, where signing out is).
    _shell.goBranch(0, initialLocation: true);
    showLoginAfterSignOut(context);
  }

  /// A world coming in: what would build meanwhile waits ([BigMoves]).
  void _waved() => ambienteWave.value == null
      ? BigMoves.end(ambienteWave)
      : BigMoves.start(ambienteWave);

  @override
  void dispose() {
    ambienteWave.removeListener(_waved);
    BigMoves.end(ambienteWave);
    _signedIn.close();
    for (final t in _later) {
      t.cancel();
    }
    _away.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(AppShell old) {
    super.didUpdateWidget(old);
    // Explorar left: what was kept there won't be in its rows next time,
    // and the rows that didn't come are asked for once more.
    if (old.shell.currentIndex == exploreTab &&
        _shell.currentIndex != exploreTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(exploreKnownProvider.notifier).again();
        ref.read(exploreMissedProvider).askAgain();
      });
    }
  }

  StatefulNavigationShell get _shell => widget.shell;

  /// How far each tab was last scrolled: the sky's depth on it.
  final _depths = <int, double>{};

  void _select(int i) {
    final again = i == _shell.currentIndex;
    if (!again) HapticFeedback.selectionClick();
    // Another tab: the sky's layers ease to where that one is scrolled.
    if (!again) SkyParallax.goTo(_depths[i] ?? 0);
    _away.value = false;
    if (again && i == searchTab && !_deeper(i)) {
      // Buscar, tapped again on its own page: up to the field, keyboard open.
      _toTop(i);
      ref
          .read(searchFocusProvider.notifier)
          .request(ref.read(ambienteProvider));
      return;
    }
    // A page open over the tab's first: tapped again, back to the first
    // (the scroll to the top is for the first page itself).
    if (again && !_deeper(i) && _toTop(i)) return;
    _shell.goBranch(i, initialLocation: again);
  }

  /// What's asked in the Buscar in sight, taken off. False if nothing was.
  bool _leaveSearch() {
    final left = switch (ref.read(ambienteProvider)) {
      Ambiente.tsuki => leaveGameSearch(ref),
      Ambiente.sunny => leaveMovieSearch(ref),
    };
    if (left) _toTop(searchTab);
    return left;
  }

  /// Whether the tab has a page open over its first one.
  bool _deeper(int i) => widget.branchKeys?[i].currentState?.canPop() ?? false;

  /// Scrolls the tab back to its top. False if it was there already.
  bool _toTop(int i) {
    final root = widget.branchKeys?[i].currentContext;
    if (root == null) return false;
    ScrollableState? found;
    void visit(Element e) {
      if (found != null) return;
      if (e is StatefulElement &&
          e.state is ScrollableState &&
          (e.state as ScrollableState).axisDirection == AxisDirection.down) {
        found = e.state as ScrollableState;
        return;
      }
      // The other world's side of the tab isn't it.
      if (e.widget case Offstage(offstage: true)) return;
      e.visitChildren(visit);
    }

    (root as Element).visitChildren(visit);
    final position = found?.position;
    if (position == null || position.pixels <= position.minScrollExtent) {
      return false;
    }
    final still = MediaQuery.disableAnimationsOf(context);
    if (still || position.pixels > 4000) {
      position.jumpTo(position.minScrollExtent);
    } else {
      position.animateTo(
        position.minScrollExtent,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
    return true;
  }

  void _switchAmbiente(Offset? from) {
    // A new sky still opening: as on the switch, the hold waits for it
    // rather than turning it back halfway.
    if (ambienteOpening.value) return;
    final now = ref.read(ambienteProvider);
    HapticFeedback.heavyImpact();
    ref
        .read(ambienteActionsProvider)
        .switchTo(
          now == Ambiente.tsuki ? Ambiente.sunny : Ambiente.tsuki,
          from: from,
        );
  }

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollUpdateNotification) SkyParallax.moved();
    if (FrameLog.enabled) {
      if (n is ScrollStartNotification) FrameLog.mark('scroll ${n.depth}');
      if (n is ScrollEndNotification) FrameLog.mark('scroll fin ${n.depth}');
    }
    if (n.metrics.axis != Axis.vertical) return false;
    // The page's own scroll gives the sky its depth, on every tab.
    if (n.depth == 0 && n is ScrollUpdateNotification) {
      SkyParallax.scroll.value = _depths[_shell.currentIndex] = n.metrics.pixels
          .clamp(0.0, 2000.0);
    }
    bool? away;
    if (n is ScrollUpdateNotification) {
      final delta = n.scrollDelta ?? 0;
      if (n.metrics.pixels <= n.metrics.minScrollExtent) {
        away = false;
      } else if (delta > 2 && n.metrics.pixels > 80) {
        away = true;
      } else if (delta < -2) {
        away = false;
      }
    } else if (n is ScrollEndNotification && n.metrics.extentAfter <= 0) {
      // At the very end: back, so nothing stays hidden under it.
      away = false;
    }
    if (away != null) _away.value = away;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final wide = isWideLayout(context);
    final news = ref.watch(profileNewsProvider);
    final libraryNews = ref.watch(libraryNewsProvider);
    final onLibrary = _shell.currentIndex == 1;
    // Biblioteca open: its releases are no longer news.
    if (onLibrary && libraryNews) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) markLibrarySeen(ref);
      });
    }
    // The first look ever: what Perfil holds isn't news. (Opening Perfil
    // marks it seen too; its dot is on the avatar up on Inicio.)
    if (news == ProfileNews.noBaseline) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) markProfileSeen(ref);
      });
    }
    Widget bar({required bool vertical}) => _GlassNavBar(
      current: _shell.currentIndex,
      onSelect: _select,
      onHoldHome: _switchAmbiente,
      libraryDot: libraryNews && !onLibrary,
      vertical: vertical,
    );
    return PopScope(
      // Back from another tab goes home first; from home, it leaves.
      canPop: _shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // In Buscar, first out of what's asked, to its first screen.
        if (_shell.currentIndex == searchTab && _leaveSearch()) return;
        _select(0);
      },
      child: BackdropGroup(
        child: Scaffold(
          backgroundColor: AmbientPalette.of(context).background,
          // The keyboard only pushes the tabs up (see _KeyboardInset): the sky,
          // Tsuki or Sunny stay put, and the bar steps aside below it.
          resizeToAvoidBottomInset: false,
          body: Stack(
            fit: StackFit.expand,
            children: [
              AmbientScreen(child: _screen(context, pad, wide, bar)),
              // Over all of it, as the ambiente changes: the old screen,
              // wiped away by a circle from the switch.
              const AmbientWave(),
              const WorldRehearser(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _screen(
    BuildContext context,
    EdgeInsets pad,
    bool wide,
    Widget Function({required bool vertical}) bar,
  ) => Stack(
    fit: StackFit.expand,
    children: [
      // (The measuring build's lab can take the sky away.)
      const LabGate(part: LabPart.sky, child: AmbientBackdrop()),
      // The time of the year, now and then: snow, far fireworks.
      const SeasonSky(),
      // The streak, low on the sky, over either ambiente.
      const RachaHorizon(),
      // Explorar's light: of the sky, so it doesn't slide with the tabs.
      HeroLightLayer(at: TabCarousel.at, tab: exploreTab),
      // The tabs paint apart from the bar and the sky: one moving
      // never repaints the others.
      RepaintBoundary(
        child: _KeyboardInset(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            // On a wide screen the rail takes the left edge: the tabs
            // start past it, its safe area already counted.
            child: wide
                ? Padding(
                    padding: EdgeInsets.only(left: pad.left + railSpace),
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: true,
                      child: _shell,
                    ),
                  )
                : _shell,
          ),
        ),
      ),
      // The page scrolled up passes under the clock and the icons,
      // not through them.
      if (pad.top > 0)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _StatusVeil(statusBar: pad.top),
        ),
      if (wide)
        Positioned(
          left: pad.left + AppSpacing.md,
          top: pad.top,
          bottom: pad.bottom,
          // Shrinks to fit a short screen (a small phone on its side).
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: RepaintBoundary(child: bar(vertical: true)),
            ),
          ),
        )
      else
        Positioned(
          left: AppSpacing.page,
          right: AppSpacing.page,
          bottom: pad.bottom + AppSpacing.md,
          child: LabGate(
            part: LabPart.bar,
            child: RepaintBoundary(
              child: _NavDock(away: _away, child: bar(vertical: false)),
            ),
          ),
        ),
    ],
  );
}

/// The sky's own dark under the phone's status bar, fading out just below
/// it: a page scrolled up slips beneath the clock and the icons instead of
/// colliding with them. It ends above where every tab's content starts, so
/// a page at rest is untouched. Its color follows the ambiente with the
/// sky; otherwise it's one small still layer.
class _StatusVeil extends StatelessWidget {
  const _StatusVeil({required this.statusBar});

  final double statusBar;

  /// How far below the status bar it fades out (tabs start further down).
  static const _fade = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final height = statusBar + _fade;
    return IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: AmbientPalette.of(context).background),
          // Under the wave the screen changes at once inside its circle.
          duration: ambienteWave.value != null
              ? Duration.zero
              : AmbientBackdrop.duration,
          curve: Curves.easeInOutCubic,
          builder: (context, dark, _) => SizedBox(
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    dark!.withValues(alpha: 0.88),
                    dark.withValues(alpha: 0.72),
                    dark.withValues(alpha: 0),
                  ],
                  stops: [0, statusBar * 0.7 / height, 1],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Makes room for the keyboard under the tabs alone: what Scaffold would do
/// for the whole screen, minus the sky and the bar.
class _KeyboardInset extends StatelessWidget {
  const _KeyboardInset({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // Always the same widgets, whatever the keyboard does: a different
    // shape here would start every tab over.
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: MediaQuery(
        // The keyboard is already made room for; under it, the bottom safe
        // area is covered too.
        data: MediaQuery.of(context)
            .removeViewInsets(removeBottom: true)
            .removePadding(removeBottom: keyboard > 0),
        child: child,
      ),
    );
  }
}

/// Draws the bar in (narrower, icons only) while scrolling down, so it
/// stays in reach without covering the page; slides it away only while
/// typing. Only this rebuilds as the keyboard moves, not the shell.
class _NavDock extends StatefulWidget {
  const _NavDock({required this.away, required this.child});

  final ValueListenable<bool> away;
  final Widget child;

  @override
  State<_NavDock> createState() => _NavDockState();
}

class _NavDockState extends State<_NavDock>
    with SingleTickerProviderStateMixin {
  /// 0: the whole bar; 1: drawn in, icons only, while the page reads on.
  late final _shrink = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
    value: widget.away.value ? 1 : 0,
  );
  late final _eased = CurvedAnimation(
    parent: _shrink,
    curve: AppMotion.enter,
    reverseCurve: AppMotion.enter.flipped,
  );

  @override
  void initState() {
    super.initState();
    widget.away.addListener(_follow);
  }

  void _follow() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _shrink.value = widget.away.value ? 1 : 0;
    } else if (widget.away.value) {
      _shrink.forward();
    } else {
      _shrink.reverse();
    }
  }

  @override
  void dispose() {
    widget.away.removeListener(_follow);
    _eased.dispose();
    _shrink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only the keyboard puts it away whole: scrolled, it draws in and stays
    // in reach.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final width = MediaQuery.sizeOf(context).width;
    return IgnorePointer(
      ignoring: typing,
      child: AnimatedSlide(
        offset: typing ? const Offset(0, 1.6) : Offset.zero,
        duration: AppMotion.normal,
        curve: typing ? AppMotion.exit : AppMotion.enter,
        child: AnimatedOpacity(
          opacity: typing ? 0 : 1,
          duration: AppMotion.fast,
          // Narrower too, toward the middle.
          child: DrawnIn.inset(
            by: _eased,
            inset: width * 0.09,
            child: _NavShrink(t: _eased, child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// How far the bar is drawn in (0..1), for its items: the motion itself, so
/// what follows it is laid out again on each frame, not built.
class _NavShrink extends InheritedWidget {
  const _NavShrink({required this.t, required super.child});
  final Animation<double> t;

  static Animation<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NavShrink>()?.t ??
      kAlwaysDismissedAnimation;

  @override
  bool updateShouldNotify(_NavShrink old) => old.t != t;
}

class _GlassNavBar extends StatelessWidget {
  const _GlassNavBar({
    required this.current,
    required this.onSelect,
    required this.onHoldHome,
    this.libraryDot = false,
    this.vertical = false,
  });

  final int current;
  final ValueChanged<int> onSelect;
  final ValueChanged<Offset?> onHoldHome;

  /// A rail down the left edge (wide screens) instead of a bar at the foot.
  final bool vertical;

  /// Something awaited came out (a game, an episode) since Biblioteca was
  /// last opened.
  final bool libraryDot;

  @override
  Widget build(BuildContext context) {
    final n = AppShell.icons(Ambiente.tsuki).length;
    // Read inside, in each side of the crossfade: each in its own world's
    // colors and icons.
    final panel = Builder(builder: _panel);
    // From one world's colors to the other's as the sky turns, not in one
    // frame. The panel is frosted (no live blur), so two of it for half a
    // second cost little.
    if (!vertical) return AmbientCrossfade(child: panel);
    // The rail's cells are a fixed height each, so the light can slide
    // between them as it does along the bar.
    return SizedBox(
      width: railWidth,
      height: n * 68 + AppSpacing.sm * 2,
      child: AmbientCrossfade(child: panel),
    );
  }

  Widget _panel(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    final ambiente = AmbientScope.of(context);
    final icons = AppShell.icons(ambiente);
    final labels = AppShell.labels(context.l);
    final n = icons.length;
    // Frosted, not blurred: it rides over every scroll, and a live blur
    // under it would be worked out again on every one of those frames.
    return GlassPanel(
      frosted: true,
      radius: AppRadius.pill,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Stack(
        children: [
          // One light that glides to the chosen tab, stretching as it goes.
          Positioned.fill(
            child: RepaintBoundary(
              child: GlideLight(
                index: current,
                count: n,
                vertical: vertical,
                color: accent,
              ),
            ),
          ),
          Flex(
            direction: vertical ? Axis.vertical : Axis.horizontal,
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: RepaintBoundary(
                    child: _NavItem(
                      icon: icons[i],
                      label: labels[i],
                      hint: switch (i) {
                        0 => context.l.navHoldToSwitch,
                        1 when libraryDot => context.l.navLibraryNew,
                        _ => null,
                      },
                      dot: i == 1 && libraryDot,
                      selected: i == current,
                      accent: accent,
                      onTap: () => onSelect(i),
                      onLongPress: i == 0 ? onHoldHome : null,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.hint,
    this.onLongPress,
    this.dot = false,
  });

  final bool dot;
  final IconData icon;
  final String label;
  final String? hint;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final ValueChanged<Offset?>? onLongPress;

  @override
  Widget build(BuildContext context) {
    // Only what draws in follows the bar's frames (its height, the label's
    // fold and fade): the icon, the press and the dot are made once.
    final shrink = _NavShrink.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      hint: hint,
      excludeSemantics: true,
      onLongPress: onLongPress == null ? null : () => onLongPress!(null),
      child: Pressable(
        radius: AppRadius.pill,
        // The shell clicks when the tab changes.
        haptic: false,
        color: accent,
        onTap: onTap,
        onLongPressAt: onLongPress,
        // Drawn in while the page scrolls on: the icons alone.
        child: DrawnIn.height(
          by: shrink,
          from: 52,
          to: 38,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.1 : 1,
                    duration: AppMotion.normal,
                    curve: Curves.easeOutBack,
                    child: AnimatedSwitcher(
                      duration: AppMotion.normal,
                      transitionBuilder: (child, a) => SettledFade(
                        opacity: a,
                        child: RotationTransition(
                          turns: Tween(begin: -0.12, end: 0.0).animate(a),
                          child: child,
                        ),
                      ),
                      child: GlowIcon(
                        icon,
                        key: ValueKey(icon),
                        size: 22,
                        color: selected ? accent : AppColors.lunaFaint,
                        glow: selected ? accent : null,
                        blur: 14,
                      ),
                    ),
                  ),
                  Positioned(
                    top: -3,
                    right: -6,
                    child: AnimatedScale(
                      scale: dot ? 1 : 0,
                      duration: AppMotion.normal,
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: GlowDecoration(
                          shape: BoxShape.circle,
                          color: accent,
                          border: Border.all(
                            color: AmbientPalette.of(context).background,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.7),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // The label folds away as the bar draws in, fading first.
              ClipRect(
                child: DrawnIn.fold(
                  by: shrink,
                  // Faded in its own colour, not through a layer: no
                  // offscreen pass each frame the bar draws in.
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(
                        end: selected ? AppColors.luna : AppColors.lunaFaint,
                      ),
                      duration: AppMotion.fast,
                      builder: (context, color, _) => _FadingLabel(
                        label,
                        color: color ?? AppColors.lunaFaint,
                        away: shrink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tab's name, gone by the time the bar is halfway in ([away]). Faded in
/// its own colour, in a few steps the eye takes for one: its letters are
/// made again only on those, and never in the world out of sight.
class _FadingLabel extends StatefulWidget {
  const _FadingLabel(this.label, {required this.color, required this.away});

  final String label;
  final Color color;
  final Animation<double> away;

  @override
  State<_FadingLabel> createState() => _FadingLabelState();
}

class _FadingLabelState extends State<_FadingLabel> {
  static const _steps = 6;

  late int _shown = _step;
  var _seen = true;

  int get _step =>
      ((1 - widget.away.value * 1.8).clamp(0.0, 1.0) * _steps).ceil();

  @override
  void initState() {
    super.initState();
    widget.away.addListener(_follow);
  }

  @override
  void didUpdateWidget(_FadingLabel old) {
    super.didUpdateWidget(old);
    if (old.away == widget.away) return;
    old.away.removeListener(_follow);
    widget.away.addListener(_follow);
    _shown = _step;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _seen = TickerMode.valuesOf(context).enabled;
    _shown = _step;
  }

  @override
  void dispose() {
    widget.away.removeListener(_follow);
    super.dispose();
  }

  void _follow() {
    if (_seen && _step != _shown) setState(() => _shown = _step);
  }

  @override
  Widget build(BuildContext context) => Text(
    widget.label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppFonts.ui(
      size: AppFontSize.micro,
      weight: FontWeight.w600,
      color: widget.color.withValues(alpha: widget.color.a * _shown / _steps),
    ),
    // The bar has a fixed height: its labels grow a little with the phone's
    // text size, not without limit.
    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
  );
}

/// Wide enough (a tablet, or a phone on its side) for the tabs to stand in
/// a rail down the left instead of a bar along the foot.
bool isWideLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 720;

/// Room beside the rail for two columns of cards (a tablet on its side):
/// one would stretch each from side to side.
bool twoColumns(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 1000;

/// Between those two: a row that runs past its column's edge ([Bleed]) ends
/// before the other one begins.
const columnGap = AppSpacing.page * 2;

/// The rail's width, and the room it keeps at the left of the tabs.
const railWidth = 84.0;
const railSpace = railWidth + AppSpacing.md * 2;

/// Room at the bottom of a scrolling screen so the nav bar never covers it.
/// With the rail at the side, only the safe area and a little air.
double navBarClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom +
    (isWideLayout(context) ? AppSpacing.xl : 100);
