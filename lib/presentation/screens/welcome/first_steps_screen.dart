import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/sunny/solen.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/ambiente_providers.dart';
import '../../state/cloud_providers.dart';
import '../../state/library_providers.dart';
import '../../state/lore_providers.dart';
import '../../state/movie_providers.dart';
import '../../state/sky_providers.dart' show prefsRepositoryProvider;
import '../../widgets/arrive.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/import/import_card.dart';
import '../../widgets/import/steam_card.dart';
import '../../widgets/pressable.dart';
import '../../widgets/settled_fade.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sky/sunny_sun.dart';
import '../../widgets/sky/tsuki_moon.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../profile/login_gate.dart';

const _seenKey = 'first_steps_seen';

/// The login as it was when it closed, and the line it opens along: the
/// first steps come out from behind it. [shot] is the screen's to dispose.
typedef LoginGate = ({ui.Image shot, Seam seam});

/// Whether the first steps are to be shown: never seen, and nothing kept in
/// either world. Someone who already has a library knows their way.
Future<bool> firstStepsDue(ProviderContainer c) async {
  try {
    final prefs = c.read(prefsRepositoryProvider);
    if (await prefs.watch(_seenKey).first == 'yes') return false;
    // Asked to the phone itself: what a screen under another one last heard
    // may be from before their library came down.
    final games = await c.read(gameRepositoryProvider).watchAll().first;
    final movies = await c.read(movieRepositoryProvider).watchAll().first;
    if (games.isNotEmpty || movies.isNotEmpty) {
      await prefs.set(_seenKey, 'yes');
      return false;
    }
    // Signed in, with the cloud not heard yet: empty here may only mean
    // that their library is still on its way. The next launch knows.
    final sync = c.read(syncControllerProvider);
    return sync.user == null || sync.merged || sync.phase == SyncPhase.synced;
  } on Object {
    // Not worth keeping anyone out of their app.
    return false;
  }
}

/// Never two of it.
var _open = false;

/// The first steps over the app, if they're due (no login came first).
Future<void> maybeShowFirstSteps(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (!await firstStepsDue(container) || !context.mounted) return;
  await showFirstSteps(context);
}

/// The first steps, whether they were seen or not (Acerca de opens them).
Future<void> showFirstSteps(BuildContext context) async {
  if (_open) return;
  _open = true;
  await Navigator.of(context, rootNavigator: true).push<void>(_route());
}

/// The first steps in place of the login, which opens onto them as it does
/// onto Inicio; [gate] null (reduced motion) fades one into the other.
void openGateOnFirstSteps(BuildContext context, LoginGate? gate) {
  _open = true;
  Navigator.of(context).pushReplacement<void, void>(_route(gate));
}

Route<void> _route([LoginGate? gate]) => PageRouteBuilder<void>(
  transitionDuration: gate == null ? AppMotion.slow : GatePainter.duration,
  reverseTransitionDuration: AppMotion.slow,
  pageBuilder: (_, _, _) => FirstStepsScreen(gate: gate),
  transitionsBuilder: (_, animation, _, child) =>
      // Behind the gate it's there from the start; the gate uncovers it.
      gate != null && animation.status != AnimationStatus.reverse
      ? child
      : SettledFade(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
);

/// What Constelar is, in four pages: Tsuki and her games, Sunny and its
/// movies, the Usurpadores that come with Seron, and where to begin. One sky
/// under all of them: the line that splits the login in two sweeps over it
/// with the finger, Sunny's dusk on one side and Tsuki's night on the other,
/// and stops halfway on the last page, a world on each side to choose.
class FirstStepsScreen extends ConsumerStatefulWidget {
  const FirstStepsScreen({super.key, this.gate});

  final LoginGate? gate;

  @override
  ConsumerState<FirstStepsScreen> createState() => _FirstStepsScreenState();
}

class _FirstStepsScreenState extends ConsumerState<FirstStepsScreen> {
  static const _pages = 4;

  /// What the page leaves free above (the way out) and below (the dots and
  /// the button).
  static const _above = 52.0, _below = 128.0;

  final _pager = PageController();
  var _page = 0;
  var _leaving = false;
  Animation<double>? _arrival;

  /// The gate, until it's open.
  LoginGate? _gate;

  /// Where the finger is between the pages.
  double get _at => _pager.hasClients && _pager.position.haveDimensions
      ? (_pager.page ?? 0).clamp(0.0, _pages - 1.0)
      : _page.toDouble();

  @override
  void initState() {
    super.initState();
    _gate = widget.gate;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_gate == null || _arrival != null) return;
    _arrival = ModalRoute.of(context)?.animation
      ?..addStatusListener(_onArrival);
  }

  void _onArrival(AnimationStatus status) {
    if (status == AnimationStatus.completed) _dropGate();
  }

  void _dropGate() {
    final gate = _gate;
    if (gate == null || !mounted) return;
    setState(() => _gate = null);
    // Once the frame without it is up: the last one still draws it.
    WidgetsBinding.instance.addPostFrameCallback((_) => gate.shot.dispose());
  }

  @override
  void dispose() {
    _open = false;
    _arrival?.removeStatusListener(_onArrival);
    _gate?.shot.dispose();
    _pager.dispose();
    super.dispose();
  }

  void _go(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pager.jumpToPage(page);
    } else {
      _pager.animateToPage(
        page,
        duration: const Duration(milliseconds: 620),
        curve: AppMotion.move,
      );
    }
  }

  /// Out to the app: to look for the first title of [world], or to Inicio.
  Future<void> _finish([Ambiente? world]) async {
    if (_leaving) return;
    _leaving = true;
    HapticFeedback.lightImpact();
    final router = GoRouter.maybeOf(context);
    final navigator = Navigator.of(context);
    unawaited(ref.read(prefsRepositoryProvider).set(_seenKey, 'yes'));
    if (world != null) {
      // Changed while it's still covered: no wave to show for it.
      unawaited(ref.read(ambienteActionsProvider).switchTo(world, wave: false));
    }
    setState(() {});
    navigator.pop();
    // After the pop: going elsewhere takes away the page this one was
    // opened from (Acerca de), and this one with it.
    if (world != null) router?.go('/buscar');
  }

  void _import() => showGlassSheet<void>(
    context,
    builder: (_) => const SingleChildScrollView(
      child: Column(
        children: [
          SteamCard(gap: AppSpacing.sm),
          ImportCard(),
        ],
      ),
    ),
  );

  /// The line's middle with the pages at [at]: over the top (all Tsuki), past
  /// the bottom (all Sunny), or halfway down the last page.
  static double _lineAt(double at, Size size, EdgeInsets bars) {
    // Far enough for its ends to be out too.
    final out = Seam.slope * size.width / 2 + 60;
    final top = bars.top + _above, bottom = size.height - bars.bottom - _below;
    final stops = [-out, size.height + out, -out, (top + bottom) / 2];
    final from = at.floor().clamp(0, stops.length - 1);
    final to = math.min(from + 1, stops.length - 1);
    return ui.lerpDouble(stops[from], stops[to], at - from)!;
  }

  @override
  Widget build(BuildContext context) {
    final bars = MediaQuery.paddingOf(context);
    final gate = _gate;
    return PopScope(
      canPop: _leaving,
      // Back: the page before; from the first, on to the app.
      onPopInvokedWithResult: (popped, _) {
        if (popped || _leaving) return;
        _page > 0 ? _go(_page - 1) : _finish();
      },
      child: AmbientScope(
        ambiente: Ambiente.tsuki,
        child: Scaffold(
          backgroundColor: AppColors.vacio,
          body: Stack(
            fit: StackFit.expand,
            children: [
              _Skies(pager: _pager, line: (size) => _lineAt(_at, size, bars)),
              Padding(
                padding: EdgeInsets.only(bottom: bars.bottom + _below),
                child: PageView(
                  controller: _pager,
                  // The next page made ahead: its art is there as it comes.
                  allowImplicitScrolling: true,
                  clipBehavior: Clip.none,
                  onPageChanged: (i) {
                    HapticFeedback.selectionClick();
                    setState(() => _page = i);
                  },
                  children: [
                    _tsuki(context),
                    _sunny(context),
                    _usurpadores(context),
                    _begin(context),
                  ],
                ),
              ),
              Positioned(
                top: bars.top + AppSpacing.xs,
                right: AppSpacing.md,
                child: AnimatedOpacity(
                  opacity: _page == _pages - 1 ? 0 : 1,
                  duration: AppMotion.fast,
                  child: IgnorePointer(
                    ignoring: _page == _pages - 1,
                    child: ExcludeSemantics(
                      excluding: _page == _pages - 1,
                      child: _Quiet(
                        label: context.l.firstStepsSkip,
                        onTap: _finish,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: AppSpacing.xl,
                right: AppSpacing.xl,
                bottom: bars.bottom,
                height: _below,
                child: _foot(context),
              ),
              if (gate != null)
                IgnorePointer(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: GatePainter(
                      gate.shot,
                      gate.seam,
                      ReverseAnimation(_arrival ?? kAlwaysCompleteAnimation),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The dots, and the way on.
  Widget _foot(BuildContext context) {
    final l = context.l;
    final last = _page == _pages - 1;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Semantics(
          label: l.firstStepsPage(_page + 1, _pages),
          child: RepaintBoundary(
            child: CustomPaint(
              size: const Size(_pages * _DotsPainter.step, 8),
              painter: _DotsPainter(_pager, () => _at, _pages),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          height: 54,
          child: AnimatedSwitcher(
            transitionBuilder: SettledFade.switching,
            duration: AppMotion.normal,
            switchInCurve: AppMotion.enter,
            switchOutCurve: AppMotion.exit,
            child: last
                ? Center(
                    child: _Quiet(label: l.firstStepsLook, onTap: _finish),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: _Next(
                      label: l.firstStepsNext,
                      ambiente: _page == 1 ? Ambiente.sunny : Ambiente.tsuki,
                      onTap: () => _go(_page + 1),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _tsuki(BuildContext context) {
    final l = context.l;
    return _Page(
      pager: _pager,
      at: () => _at,
      index: 0,
      kicker: l.tsukiEpithet,
      accent: AppColors.seron,
      title: l.firstStepsTsukiTitle,
      body: l.firstStepsTsukiBody,
      marks: [
        (Icons.schedule_rounded, l.firstStepsPerHour(SeronRules.perHour)),
        (Icons.star_rounded, l.firstStepsPerGame(SeronRules.finished)),
      ],
      art: (size) =>
          _Body(size, TsukiMoon(size: size * 0.82, interactive: true)),
    );
  }

  Widget _sunny(BuildContext context) {
    final l = context.l;
    return AmbientScope(
      ambiente: Ambiente.sunny,
      child: _Page(
        pager: _pager,
        at: () => _at,
        index: 1,
        kicker: l.sunnyEpithet,
        accent: SunnyColors.sol,
        title: l.firstStepsSunnyTitle,
        body: l.firstStepsSunnyBody,
        marks: [
          (Icons.schedule_rounded, l.firstStepsPerMinute),
          (Icons.movie_rounded, l.firstStepsPerMovie(SolenRules.seen)),
        ],
        art: (size) =>
            _Body(size, SunnySun(size: size * 0.82, interactive: true)),
      ),
    );
  }

  Widget _usurpadores(BuildContext context) {
    final l = context.l;
    return _Page(
      pager: _pager,
      at: () => _at,
      index: 2,
      kicker: l.firstStepsUsurpadores,
      accent: AppColors.astral,
      title: l.firstStepsUsurpadoresTitle,
      // Akane asks for one finished game and the Seron that game gives.
      body: l.firstStepsUsurpadoresBody(
        loreOf(context, ref).name(UsurpadorCatalog.kael),
      ),
      marks: [
        (
          Icons.lock_open_rounded,
          l.firstStepsToReveal(UsurpadorCatalog.all.length),
        ),
      ],
      art: (size) => _Trio(height: size),
    );
  }

  Widget _begin(BuildContext context) {
    final l = context.l;
    final words = [
      _Title(l.firstStepsBeginTitle),
      const SizedBox(height: AppSpacing.xs),
      Text(
        l.firstStepsBeginBody,
        textAlign: TextAlign.center,
        style: AppFonts.ui(color: AppColors.lunaDim, height: 1.5),
      ),
    ];
    final sunny = _Choice(
      ambiente: Ambiente.sunny,
      title: l.firstStepsSunnyChoice,
      body: l.firstStepsSunnyChoiceBody,
      onTap: () => _finish(Ambiente.sunny),
    );
    final tsuki = _Choice(
      ambiente: Ambiente.tsuki,
      title: l.firstStepsTsukiChoice,
      body: l.firstStepsTsukiChoiceBody,
      onTap: () => _finish(Ambiente.tsuki),
    );
    final bring = _Quiet(
      label: l.firstStepsImport,
      icon: Icons.upload_file_rounded,
      onTap: _import,
    );
    return _Room(
      builder: (context, room) => _wide(room)
          // On its side: one beside the other.
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ...words,
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(child: tsuki),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(child: sunny),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                bring,
              ],
            )
          // A world on each side of the line, which crosses the middle.
          : IntrinsicHeight(
              child: Column(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        const Spacer(),
                        ...words,
                        const Spacer(),
                        const SizedBox(height: AppSpacing.lg),
                        sunny,
                        const SizedBox(height: AppSpacing.xxl),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        const SizedBox(height: AppSpacing.xxl),
                        tsuki,
                        const SizedBox(height: AppSpacing.lg),
                        const Spacer(),
                        bring,
                        const Spacer(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// A phone on its side: more room across than down.
bool _wide(Size room) => room.width > 560 && room.width > room.height * 1.5;

/// The room a page has under the way out: [builder] gets it, and what it
/// makes stands in the middle, or scrolls if it's taller (a small phone,
/// large letters), fading at both ends instead of cut.
class _Room extends StatefulWidget {
  const _Room({required this.builder});
  final Widget Function(BuildContext context, Size room) builder;

  @override
  State<_Room> createState() => _RoomState();
}

class _RoomState extends State<_Room> {
  /// Keeps the page as it is while the fade comes or goes around it.
  final _scroll = GlobalKey();
  var _taller = false;

  bool _onMetrics(ScrollMetricsNotification n) {
    final taller = n.metrics.maxScrollExtent > 1;
    if (taller != _taller) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _taller = taller);
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final top =
        MediaQuery.paddingOf(context).top + _FirstStepsScreenState._above;
    return LayoutBuilder(
      builder: (context, box) {
        final room = Size(box.maxWidth, math.max(0, box.maxHeight - top));
        final page = NotificationListener<ScrollMetricsNotification>(
          key: _scroll,
          onNotification: _onMetrics,
          child: SingleChildScrollView(
            // Nothing to scroll: a sun's light isn't cut at the edge either.
            clipBehavior: _taller ? Clip.hardEdge : Clip.none,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              top,
              AppSpacing.page,
              0,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: room.height,
                  maxWidth: _wide(room) ? 760 : 480,
                ),
                child: widget.builder(context, room),
              ),
            ),
          ),
        );
        if (!_taller) return page;
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => ui.Gradient.linear(
            r.topCenter,
            r.bottomCenter,
            const [
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
            [0, (top / r.height).clamp(0, 0.4), 1 - 28 / r.height, 1],
          ),
          child: page,
        );
      },
    );
  }
}

/// A sun or a moon in [size], its light free to go past it.
class _Body extends StatelessWidget {
  const _Body(this.size, this.body);
  final double size;
  final Widget body;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: OverflowBox(
      maxWidth: size * 2.2,
      maxHeight: size * 2.2,
      child: body,
    ),
  );
}

/// Both skies, each on its side of the line, and the line's light. The one
/// that's all covered isn't drawn.
class _Skies extends StatelessWidget {
  const _Skies({required this.pager, required this.line});

  final PageController pager;
  final double Function(Size size) line;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      return AnimatedBuilder(
        animation: pager,
        builder: (context, _) {
          final seam = Seam(Offset(size.width / 2, line(size)));
          final ends = [seam.at(0, size).dy, seam.at(1, size).dy];
          final onlyTsuki = ends.every((y) => y <= 0);
          final onlySunny = ends.every((y) => y >= size.height);
          Widget side(Ambiente a, {required bool upper, required bool off}) =>
              Offstage(
                offstage: off,
                child: TickerMode(
                  enabled: !off,
                  child: ClipPath(
                    clipper: SeamClipper(seam, upper: upper),
                    child: Starfield(ambiente: a),
                  ),
                ),
              );
          return Stack(
            fit: StackFit.expand,
            children: [
              side(Ambiente.tsuki, upper: false, off: onlySunny),
              side(Ambiente.sunny, upper: true, off: onlyTsuki),
              if (!onlyTsuki && !onlySunny)
                IgnorePointer(child: CustomPaint(painter: _LinePainter(seam))),
            ],
          );
        },
      );
    },
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.seam);
  final Seam seam;

  @override
  void paint(Canvas canvas, Size size) {
    for (final upper in const [true, false]) {
      seam.paintLight(canvas, size, upper: upper, glow: 0.4, line: 0.55);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.seam != seam;
}

/// One page: what it's about ([art], given the room there is), and its words.
class _Page extends StatelessWidget {
  const _Page({
    required this.pager,
    required this.at,
    required this.index,
    required this.kicker,
    required this.accent,
    required this.title,
    required this.body,
    required this.marks,
    required this.art,
  });

  final PageController pager;
  final double Function() at;
  final int index;
  final String kicker;
  final Color accent;
  final String title;
  final String body;
  final List<(IconData, String)> marks;
  final Widget Function(double size) art;

  @override
  Widget build(BuildContext context) => _Room(
    builder: (context, room) {
      final wide = _wide(room);
      final size = wide
          ? room.height * 0.86
          // Less of it on a short phone: the words come first.
          : math.min(
              math.min(room.width, 480) * 0.72,
              room.height * (room.height < 480 ? 0.34 : 0.46),
            );
      // Comes a little behind its words, as something further.
      final picture = AnimatedBuilder(
        animation: pager,
        builder: (context, child) => Transform.translate(
          offset: Offset((index - at()) * room.width * 0.3, 0),
          child: child,
        ),
        child: ExcludeSemantics(
          child: SizedBox(
            height: size,
            child: Center(child: art(size)),
          ),
        ),
      );
      final words = Arrive(
        play: true,
        delay: const Duration(milliseconds: 120),
        duration: AppMotion.slow,
        rise: 0.08,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              kicker.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                weight: FontWeight.w600,
                color: accent,
                letterSpacing: 2.4,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Title(title),
            const SizedBox(height: AppSpacing.sm),
            Text(
              body,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                color: AppColors.lunaDim,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final (icon, words) in marks)
                  _Mark(icon: icon, words: words, color: accent),
              ],
            ),
          ],
        ),
      );
      return wide
          ? Row(
              children: [
                Expanded(flex: 2, child: picture),
                const SizedBox(width: AppSpacing.xl),
                Expanded(flex: 3, child: words),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                picture,
                const SizedBox(height: AppSpacing.lg),
                words,
                const SizedBox(height: AppSpacing.sm),
              ],
            );
    },
  );
}

class _Title extends StatelessWidget {
  const _Title(this.words);
  final String words;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      words,
      textAlign: TextAlign.center,
      style: AppFonts.display(size: AppFontSize.display),
    ),
  );
}

/// What something is worth, on a pill that isn't a button.
class _Mark extends StatelessWidget {
  const _Mark({required this.icon, required this.words, required this.color});
  final IconData icon;
  final String words;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      color: color.withValues(alpha: 0.1),
      border: Border.all(color: color.withValues(alpha: 0.28)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.xs + 2),
          Flexible(child: Text(words, style: AppFonts.ui())),
        ],
      ),
    ),
  );
}

/// Akane, the first to come, between two not known yet.
class _Trio extends StatelessWidget {
  const _Trio({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    final side = height * 0.74;
    Widget unknown(int i, double x) => Positioned(
      left: 0,
      right: 0,
      bottom: height * 0.07,
      child: Center(
        child: Transform.translate(
          offset: Offset(height * x, 0),
          child: UsurpadorFigure(
            usurpador: UsurpadorCatalog.all[i % UsurpadorCatalog.all.length],
            unlocked: false,
            height: side,
          ),
        ),
      ),
    );
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        SizedBox(width: height * 1.2, height: height),
        PedestalLight(color: AppColors.astral, width: height * 0.9),
        unknown(5, -0.34),
        unknown(10, 0.34),
        Floating(
          amplitude: 4,
          child: UsurpadorFigure(
            usurpador: UsurpadorCatalog.kael,
            unlocked: true,
            height: height * 0.96,
          ),
        ),
      ],
    );
  }
}

/// A world to begin in, wearing its own colors.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.ambiente,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final Ambiente ambiente;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sunny = ambiente == Ambiente.sunny;
    final accent = AmbientPalette.forAmbiente(ambiente).accent;
    return AmbientScope(
      ambiente: ambiente,
      child: Semantics(
        button: true,
        child: GlassCard(
          tint: accent,
          glow: 0.4,
          onTap: onTap,
          child: Row(
            children: [
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 64,
                  child: OverflowBox(
                    maxWidth: 150,
                    maxHeight: 150,
                    child: IgnorePointer(
                      child: sunny
                          ? const SunnySun(size: 60, dust: false)
                          : const TsukiMoon(size: 60, dust: false),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppFonts.ui(
                        size: AppFontSize.titleLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(body, style: AppFonts.ui(color: AppColors.lunaDim)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.arrow_forward_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

/// On to the next page, in the light of the world on this one.
class _Next extends StatelessWidget {
  const _Next({
    required this.label,
    required this.ambiente,
    required this.onTap,
  });

  final String label;
  final Ambiente ambiente;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.forAmbiente(ambiente);
    return Semantics(
      button: true,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.normal,
          width: double.infinity,
          height: 54,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              colors: [palette.accent, palette.accentDeep],
            ),
            border: Border.all(color: const Color(0x66FFFFFF)),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(
              size: AppFontSize.title,
              weight: FontWeight.w700,
              color: AppColors.vacio,
            ),
          ),
        ),
      ),
    );
  }
}

/// What can be done instead, said low.
class _Quiet extends StatelessWidget {
  const _Quiet({required this.label, required this.onTap, this.icon});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: AppColors.lunaDim),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.bodyLg,
              weight: FontWeight.w600,
              color: AppColors.lunaDim,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A dot per page; the one shown is longer, and passes on to the next as the
/// finger goes.
class _DotsPainter extends CustomPainter {
  _DotsPainter(PageController pager, this.at, this.count)
    : super(repaint: pager);

  final double Function() at;
  final int count;

  static const step = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final now = at();
    for (var i = 0; i < count; i++) {
      final near = (1 - (i - now).abs()).clamp(0.0, 1.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(step * (i + 0.5), size.height / 2),
            width: 6 + 8 * near,
            height: 6,
          ),
          const Radius.circular(3),
        ),
        Paint()
          ..color = Color.lerp(
            AppColors.luna.withValues(alpha: 0.28),
            AppColors.luna,
            near,
          )!,
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.count != count;
}
