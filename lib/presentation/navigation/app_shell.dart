import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/glow.dart';
import '../screens/profile/login_screen.dart';

import 'package:go_router/go_router.dart';

import '../../core/theme/ambient_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../data/cloud/auth_service.dart' show CloudUser;
import '../state/ambiente_providers.dart';
import '../state/cloud_providers.dart' show cloudUserProvider;
import '../state/avisos_providers.dart';
import '../state/estrenos_providers.dart';
import '../state/library_providers.dart' show gamesProvider;
import '../state/movie_providers.dart'
    show moviesProvider, movieSearchServiceProvider, tmdbProxyUrl;
import '../state/profile_news_providers.dart';
import '../state/search_providers.dart'
    show gameSearchServiceProvider, igdbProxyUrl, trendingProvider;
import '../widgets/usurpador/framed_avatar.dart';
import '../widgets/glass/glass.dart';
import '../widgets/pressable.dart';
import '../widgets/ambiente/ambient_crossfade.dart';
import '../widgets/ambiente/ambient_backdrop.dart';
import '../widgets/racha/racha_horizon.dart';
import '../widgets/sky/sky_parallax.dart';
import '../../l10n/l10n.dart';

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

/// Asks Buscar's field for the keyboard: bumped when Buscar is tapped while
/// already open. The search screen listens and takes focus.
class SearchFocusNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void request() => state++;
}

final searchFocusProvider = NotifierProvider<SearchFocusNotifier, int>(
  SearchFocusNotifier.new,
);

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell, this.branchKeys});

  final StatefulNavigationShell shell;

  /// Each tab's navigator, to find what scrolls in it.
  final List<GlobalKey<NavigatorState>>? branchKeys;

  static List<IconData> icons(Ambiente a) => a == Ambiente.sunny
      ? const [
          Icons.wb_sunny_rounded,
          Icons.video_library_rounded,
          Icons.manage_search_rounded,
          Icons.person_rounded,
        ]
      : const [
          Icons.nightlight_round,
          Icons.grid_view_rounded,
          Icons.travel_explore_rounded,
          Icons.person_rounded,
        ];

  static List<String> labels(AppLocalizations l) => [
    l.navHome,
    l.navLibrary,
    l.navSearch,
    l.navProfile,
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
        Timer(const Duration(milliseconds: 900), () {
          if (mounted) maybeShowLogin(context);
        }),
      );
      // Buscar's lists after that: their decoding stays out of the way of
      // the first animations.
      _later.add(
        Timer(const Duration(milliseconds: 1800), () {
          if (mounted) _warmUpSearch();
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
    if (igdbProxyUrl.isNotEmpty) ref.read(trendingProvider);
    if (tmdbProxyUrl.isNotEmpty) {
      final movies = ref.read(movieSearchServiceProvider);
      // Todo, Películas and Series: switching between them is instant too.
      for (final series in const [null, false, true]) {
        movies.trending(series: series).ignore();
      }
    }
  }

  /// The fichas you're most likely to open next: the titles and games
  /// touched last. One at a time and a breath apart, so the servers' per
  /// phone limits never notice, and they stop when the app goes.
  Future<void> _prefetchLibrary() async {
    const gap = Duration(milliseconds: 250);
    if (tmdbProxyUrl.isNotEmpty) {
      final movies = [...await ref.read(moviesProvider.future)]
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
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
      final games = [...await ref.read(gamesProvider.future)]
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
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
    if (_shell.currentIndex != 0) _shell.goBranch(0);
    showLoginAfterSignOut(context);
  }

  @override
  void dispose() {
    _signedIn.close();
    for (final t in _later) {
      t.cancel();
    }
    _away.dispose();
    super.dispose();
  }

  StatefulNavigationShell get _shell => widget.shell;

  void _select(int i) {
    final again = i == _shell.currentIndex;
    if (!again) HapticFeedback.selectionClick();
    // Another tab: the sky's layers ease back into line.
    if (!again) SkyParallax.scroll.value = 0;
    _away.value = false;
    if (again && i == searchTab && !_deeper(i)) {
      // Buscar, tapped again on its own page: up to the field, keyboard open.
      _toTop(i);
      ref.read(searchFocusProvider.notifier).request();
      return;
    }
    if (again && _toTop(i)) return;
    _shell.goBranch(i, initialLocation: again);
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
    if (n.metrics.axis != Axis.vertical) return false;
    // Inicio's own scroll gives the sky its depth.
    if (n.depth == 0 && n is ScrollUpdateNotification) {
      SkyParallax.scroll.value = _shell.currentIndex == 0
          ? n.metrics.pixels.clamp(0.0, 2000.0)
          : 0;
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
    final onProfile = _shell.currentIndex == 3;
    final libraryNews = ref.watch(libraryNewsProvider);
    final onLibrary = _shell.currentIndex == 1;
    // Biblioteca open: its releases are no longer news.
    if (onLibrary && libraryNews) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) markLibrarySeen(ref);
      });
    }
    // Profile seen (or the first look ever): what it holds is no longer new.
    if (news == ProfileNews.noBaseline ||
        (onProfile && news == ProfileNews.some)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) markProfileSeen(ref);
      });
    }
    Widget bar({required bool vertical}) => _GlassNavBar(
      current: _shell.currentIndex,
      onSelect: _select,
      onHoldHome: _switchAmbiente,
      profileDot: news == ProfileNews.some && !onProfile,
      libraryDot: libraryNews && !onLibrary,
      vertical: vertical,
    );
    return PopScope(
      // Back from another tab goes home first; from home, it leaves.
      canPop: _shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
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
              const AmbientBackdrop(),
              // The streak, low on the sky, over either ambiente.
              const RachaHorizon(),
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
                            padding: EdgeInsets.only(
                              left: pad.left + railSpace,
                            ),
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
                  child: RepaintBoundary(
                    child: _NavDock(away: _away, child: bar(vertical: false)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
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
          duration: AmbientBackdrop.duration,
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

/// Slides the bar away while scrolling down or typing. Only this rebuilds
/// as the keyboard moves, not the shell.
class _NavDock extends StatelessWidget {
  const _NavDock({required this.away, required this.child});

  final ValueListenable<bool> away;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return ValueListenableBuilder<bool>(
      valueListenable: away,
      child: child,
      builder: (context, scrolledAway, child) {
        final hidden = typing || scrolledAway;
        return IgnorePointer(
          ignoring: hidden,
          child: AnimatedSlide(
            offset: hidden ? const Offset(0, 1.6) : Offset.zero,
            duration: AppMotion.normal,
            curve: hidden ? AppMotion.exit : AppMotion.enter,
            child: AnimatedOpacity(
              opacity: hidden ? 0 : 1,
              duration: AppMotion.fast,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _GlassNavBar extends StatelessWidget {
  const _GlassNavBar({
    required this.current,
    required this.onSelect,
    required this.onHoldHome,
    required this.profileDot,
    this.libraryDot = false,
    this.vertical = false,
  });

  final int current;
  final ValueChanged<int> onSelect;
  final ValueChanged<Offset?> onHoldHome;

  /// A rail down the left edge (wide screens) instead of a bar at the foot.
  final bool vertical;

  /// Something new in Profile since it was last opened.
  final bool profileDot;

  /// Something awaited came out (a game, an episode) since Biblioteca was
  /// last opened.
  final bool libraryDot;

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    final ambiente = AmbientScope.of(context);
    final icons = AppShell.icons(ambiente);
    final labels = AppShell.labels(context.l);
    final n = icons.length;
    // Frosted, not blurred: it rides over every scroll, and a live blur
    // under it would be worked out again on every one of those frames.
    final panel = GlassPanel(
      frosted: true,
      radius: AppRadius.pill,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Stack(
        children: [
          // One light that glides to the chosen tab, stretching as it goes.
          Positioned.fill(
            child: RepaintBoundary(
              child: _TabLight(
                index: current,
                count: n,
                vertical: vertical,
                accent: accent,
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
                        3 when profileDot => context.l.navProfileNew,
                        _ => null,
                      },
                      // Profile wears the Controller's own face and frame.
                      avatar: i == 3,
                      dot: (i == 3 && profileDot) || (i == 1 && libraryDot),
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
    this.avatar = false,
    this.dot = false,
  });

  final bool avatar;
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
        child: SizedBox(
          height: 52,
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
                    child: avatar
                        ? const SizedBox(
                            height: 24,
                            child: OverflowBox(
                              maxHeight: 31,
                              child: RepaintBoundary(
                                child: FramedAvatar(size: 22),
                              ),
                            ),
                          )
                        : AnimatedSwitcher(
                            duration: AppMotion.normal,
                            transitionBuilder: (child, a) => FadeTransition(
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
                        decoration: BoxDecoration(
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
              const SizedBox(height: 3),
              // Only the color changes: the label is never laid out again.
              AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: AppFonts.ui(
                  size: AppFontSize.micro,
                  weight: FontWeight.w600,
                  color: selected ? AppColors.luna : AppColors.lunaFaint,
                ),
                // The bar has a fixed height: its labels grow a little
                // with the phone's text size, not without limit.
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The light under the chosen tab. On a change it glides there like a drop
/// of liquid: the edge in front leaps ahead, the one behind catches up, so
/// it stretches on the way and settles round. One rounded rect and its glow,
/// painted; nothing is laid out or rebuilt while it moves.
class _TabLight extends StatefulWidget {
  const _TabLight({
    required this.index,
    required this.count,
    required this.vertical,
    required this.accent,
  });

  final int index, count;
  final bool vertical;
  final Color accent;

  @override
  State<_TabLight> createState() => _TabLightState();
}

class _TabLightState extends State<_TabLight>
    with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    value: 1,
  );
  late double _from = widget.index.toDouble();

  @override
  void didUpdateWidget(_TabLight old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    // From wherever it is now, even halfway through another glide.
    _from = _TabLightPainter.span(_from, old.index.toDouble(), _move.value).$1;
    if (MediaQuery.disableAnimationsOf(context)) {
      _from = widget.index.toDouble();
      _move.value = 1;
    } else {
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: widget.accent),
      duration: AppMotion.slow,
      builder: (context, color, _) => CustomPaint(
        painter: _TabLightPainter(
          move: _move,
          from: _from,
          to: widget.index.toDouble(),
          count: widget.count,
          vertical: widget.vertical,
          color: color ?? widget.accent,
        ),
      ),
    );
  }
}

class _TabLightPainter extends CustomPainter {
  _TabLightPainter({
    required this.move,
    required this.from,
    required this.to,
    required this.count,
    required this.vertical,
    required this.color,
  }) : super(repaint: move);

  final Animation<double> move;
  final double from, to;
  final int count;
  final bool vertical;
  final Color color;

  static final _fill = Paint();
  static final _rim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  static final _glow = Paint()
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);

  /// Where the light starts and ends, in tabs, [t] of the way from [from]
  /// to [to]: the leading edge on a quick curve, the trailing one on a
  /// slower one, so it stretches and then gathers.
  static (double, double) span(double from, double to, double t) {
    final lead = Curves.easeOutCubic.transform((t / 0.75).clamp(0.0, 1.0));
    final trail = Curves.easeInOutCubic.transform(
      ((t - 0.12) / 0.88).clamp(0.0, 1.0),
    );
    final a = from + (to - from) * (to >= from ? trail : lead);
    final b = from + (to - from) * (to >= from ? lead : trail);
    return (math.min(a, b), math.max(a, b) + 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (start, end) = span(from, to, move.value);
    final cell = (vertical ? size.height : size.width) / count;
    final rect = vertical
        ? Rect.fromLTRB(0, start * cell, size.width, end * cell)
        : Rect.fromLTRB(start * cell, 0, end * cell, size.height);
    // A little slimmer while it stretches, as a drop thins out.
    final stretch = (end - start) - 1;
    final thin = 1 - 0.08 * stretch.clamp(0.0, 1.0);
    final shape = RRect.fromRectAndRadius(
      vertical
          ? Rect.fromCenter(
              center: rect.center,
              width: rect.width * thin,
              height: rect.height,
            )
          : Rect.fromCenter(
              center: rect.center,
              width: rect.width,
              height: rect.height * thin,
            ),
      const Radius.circular(AppRadius.pill),
    );
    canvas.drawRRect(
      shape.deflate(4),
      _glow..color = color.withValues(alpha: 0.26),
    );
    canvas.drawRRect(
      shape,
      _fill
        ..shader = ui.Gradient.linear(
          shape.outerRect.topCenter,
          shape.outerRect.bottomCenter,
          [color.withValues(alpha: 0.26), color.withValues(alpha: 0.06)],
        ),
    );
    canvas.drawRRect(
      shape.deflate(0.5),
      _rim..color = color.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(_TabLightPainter old) =>
      old.from != from ||
      old.to != to ||
      old.count != count ||
      old.vertical != vertical ||
      old.color != color ||
      old.move != move;
}

/// Wide enough (a tablet, or a phone on its side) for the tabs to stand in
/// a rail down the left instead of a bar along the foot.
bool isWideLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 720;

/// The rail's width, and the room it keeps at the left of the tabs.
const railWidth = 84.0;
const railSpace = railWidth + AppSpacing.md * 2;

/// Room at the bottom of a scrolling screen so the nav bar never covers it.
/// With the rail at the side, only the safe area and a little air.
double navBarClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom +
    (isWideLayout(context) ? AppSpacing.xl : 100);
