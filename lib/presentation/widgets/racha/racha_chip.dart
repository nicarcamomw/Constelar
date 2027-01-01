import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/racha.dart';
import '../../../domain/logic/seron.dart' show SeronSource;
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/movie_providers.dart' show movieActionsProvider;
import '../../state/seron_providers.dart';
import '../../state/sky_providers.dart' show prefsRepositoryProvider;
import '../glass/glass.dart';
import '../glass/glass_controls.dart';
import '../glow_decoration.dart';
import '../pressable.dart';
import '../sky/sky_clock.dart';
import '../still_raster.dart';
import '../settled_fade.dart';

/// From this hour, a streak whose today doesn't count yet starts to waver.
const _lateHour = 20;

String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

/// The streak, as an ember in a pill of glass: lit when today already
/// counts, dim while it waits, wavering late at night when today still
/// doesn't count. A thin ring around the ember fills toward the next
/// milestone. Hidden until the first streak.
class RachaChip extends ConsumerWidget {
  const RachaChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(rachaProvider);
    if (r.length == 0 && r.best == 0) return const SizedBox.shrink();
    // Read again at each hour turn: at 20 h a streak still waiting starts
    // to waver.
    ref.watch(hourTurnProvider);
    final now = ref.read(clockProvider)();
    final atRisk = !r.today && r.length > 0 && now.hour >= _lateHour;
    final today = _dayKey(ref.watch(todayProvider));
    final seen = ref.watch(rachaLitSeenProvider);
    return _Chip(
      racha: r,
      atRisk: atRisk,
      // Only once it's known: a chip that hasn't read it yet stays as it is.
      ignite: r.today && seen.hasValue && seen.value != today,
      onIgnited: () =>
          ref.read(prefsRepositoryProvider).set(rachaLitSeenKey, today),
    );
  }
}

class _Chip extends StatefulWidget {
  const _Chip({
    required this.racha,
    required this.atRisk,
    required this.ignite,
    required this.onIgnited,
  });
  final Racha racha;
  final bool atRisk;

  /// Today counts and the chip hasn't been seen catching fire yet.
  final bool ignite;
  final VoidCallback onIgnited;

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> with TickerProviderStateMixin {
  // Only alive while the streak is at risk: a lit or idle chip asks for no
  // frames at all. On the sky's shared beat, not a ticker of its own: one
  // asks for a frame on every vsync, and each frame draws the whole screen.
  SkyClock? _clock;
  Animation<double>? _fade;

  // The flame catching: once a day, only while it plays.
  AnimationController? _ignite;
  Timer? _beat;
  Timer? _wait;
  var _started = false;

  /// Past the spark: from here on the chip looks lit and counts today.
  var _caught = false;

  /// Where in the catch the pill lights up and the number rises.
  static const _spark = 0.28;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // On screen again (TickerMode): the catch waits until it can be seen.
    _maybeIgnite();
  }

  @override
  void didUpdateWidget(_Chip old) {
    super.didUpdateWidget(old);
    if (old.atRisk != widget.atRisk) _sync();
    if (widget.ignite != old.ignite) {
      if (!widget.ignite) {
        _beat?.cancel();
        _stopWaiting();
        _started = false;
        _caught = false;
      }
      _maybeIgnite();
    }
  }

  void _maybeIgnite() {
    if (!widget.ignite || _started) return;
    // Only where it can be seen. Off screen (another tab, a page over it)
    // or under a route of Inicio's own, the next change of either calls
    // here again: nothing to do until then.
    if (!TickerMode.valuesOf(context).enabled ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      _stopWaiting();
      return;
    }
    // A sheet on the root navigator tells Inicio nothing: looked at again
    // in a moment, only while it's there.
    if (Navigator.maybeOf(context, rootNavigator: true)?.canPop() ?? false) {
      _wait ??= Timer.periodic(const Duration(milliseconds: 400), (_) {
        if (mounted && widget.ignite && !_started) {
          _maybeIgnite();
        } else {
          _stopWaiting();
        }
      });
      return;
    }
    _stopWaiting();
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _caught = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onIgnited();
      });
      return;
    }
    final c = _ignite ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..addListener(_onIgniteTick);
    // A beat after it shows, so the eye is there for it.
    _beat?.cancel();
    _beat = Timer(const Duration(milliseconds: 380), () {
      if (!mounted || !widget.ignite) return;
      HapticFeedback.lightImpact();
      setState(() {});
      c.forward(from: 0).whenComplete(() {
        if (!mounted) return;
        setState(() {});
        widget.onIgnited();
      });
    });
  }

  void _stopWaiting() {
    _wait?.cancel();
    _wait = null;
  }

  void _onIgniteTick() {
    if (!_caught && _ignite!.value >= _spark) setState(() => _caught = true);
  }

  void _sync() {
    if (widget.atRisk) {
      final clock = _clock ??= SkyClock(this);
      _fade ??= SkyBreath(clock, period: 3.6, low: 0.35);
    } else {
      _clock?.dispose();
      _clock = null;
      _fade = null;
    }
  }

  @override
  void dispose() {
    _clock?.dispose();
    _beat?.cancel();
    _wait?.cancel();
    _ignite?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.racha;
    final ember = AmbientPalette.of(context).accent;
    // Until it catches, the chip still shows the day before it.
    final waiting = widget.ignite && !_caught;
    final lit = r.today && !waiting;
    final count = waiting ? math.max(0, r.length - 1) : r.length;
    // Waiting for today: a banked ember, warm but low, not a grey that
    // reads as switched off.
    final idle = Color.lerp(AppColors.lunaFaint, ember, 0.45)!;
    final c = lit ? ember : idle;
    Widget flame = Icon(
      Icons.local_fire_department_rounded,
      size: 15,
      color: widget.atRisk ? ember : c,
    );
    final ignite = _ignite;
    if (ignite != null && ignite.isAnimating) {
      flame = ScaleTransition(
        scale: ignite.drive(
          TweenSequence([
            TweenSequenceItem(
              tween: Tween(
                begin: 1.0,
                end: 0.55,
              ).chain(CurveTween(curve: Curves.easeIn)),
              weight: _spark * 100,
            ),
            TweenSequenceItem(
              tween: Tween(
                begin: 0.55,
                end: 1.35,
              ).chain(CurveTween(curve: Curves.easeOutCubic)),
              weight: 22,
            ),
            TweenSequenceItem(
              tween: Tween(
                begin: 1.35,
                end: 1.0,
              ).chain(CurveTween(curve: Curves.elasticOut)),
              weight: 100 - _spark * 100 - 22,
            ),
          ]),
        ),
        child: flame,
      );
    }
    final fade = _fade;
    if (_clock case final clock?) {
      clock.still = MediaQuery.disableAnimationsOf(context);
      clock.attach(context);
    }
    if (widget.atRisk && fade != null) {
      // The waver in the flame's own color: no opacity layer, a pass of its
      // own on every frame.
      final still = flame;
      flame = AnimatedBuilder(
        animation: fade,
        builder: (context, _) => Icon(
          Icons.local_fire_department_rounded,
          size: 15,
          color: ember.withValues(alpha: fade.value),
        ),
      );
      if (ignite != null && ignite.isAnimating) flame = still;
    }
    // A milestone reached today: what it paid rises off the chip.
    final paid = ignite != null && ignite.isAnimating
        ? Racha.milestones[r.length]
        : null;
    return Semantics(
      button: true,
      label: widget.atRisk
          ? context.l.rachaAtRisk(r.length)
          : context.l.streakActive(count),
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Its own layer: the waver and the catch repaint the chip alone,
          // not the header and the sky behind it.
          RepaintBoundary(
            child: Pressable(
              radius: AppRadius.pill,
              onTap: () => showRachaSheet(context, still: r.today),
              child: AnimatedContainer(
                duration: AppMotion.normal,
                curve: AppMotion.move,
                height: 36,
                padding: const EdgeInsets.only(left: 6, right: AppSpacing.md),
                decoration: GlowDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      c.withValues(alpha: lit ? 0.24 : 0.09),
                      c.withValues(alpha: lit ? 0.06 : 0.03),
                    ],
                  ),
                  border: Border.all(
                    color: (widget.atRisk ? ember : c).withValues(
                      alpha: lit ? 0.55 : (widget.atRisk ? 0.4 : 0.25),
                    ),
                  ),
                  // Outer only: under a see-through fill a plain shadow shows
                  // through as a second pill.
                  boxShadow: [
                    BoxShadow(
                      color: ember.withValues(alpha: lit ? 0.3 : 0),
                      blurRadius: 12,
                      blurStyle: BlurStyle.outer,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 24,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // The ring's glow is a blur: taken once into a
                          // picture, not drawn again on every frame.
                          StillRaster(
                            bleed: 8,
                            child: CustomPaint(
                              painter: _RingPainter(
                                progress: r.toNext,
                                color: lit ? ember : idle,
                                stroke: 2,
                                glow: lit,
                              ),
                            ),
                          ),
                          CustomPaint(
                            foregroundPainter:
                                ignite != null && ignite.isAnimating
                                ? _CatchPainter(
                                    ignite,
                                    color: ember,
                                    from: _spark,
                                  )
                                : null,
                            child: Center(child: flame),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _Count(
                      count,
                      color: lit
                          ? AppColors.luna
                          : Color.lerp(AppColors.lunaDim, ember, 0.3)!,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (paid != null && ignite != null)
            Positioned(
              right: AppSpacing.sm,
              bottom: 26,
              child: IgnorePointer(
                child: _Paid(paid, t: ignite, from: _spark),
              ),
            ),
        ],
      ),
    );
  }
}

/// A milestone's pay, rising off the chip and fading as the catch ends.
class _Paid extends StatelessWidget {
  const _Paid(this.seron, {required this.t, required this.from});
  final int seron;
  final Animation<double> t;
  final double from;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: t,
    builder: (context, child) {
      final p = ((t.value - from) / (1 - from)).clamp(0.0, 1.0);
      final rise = Curves.easeOutCubic.transform(p);
      final opacity = p < 0.2 ? p / 0.2 : 1 - Curves.easeIn.transform(p);
      return Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, -16 * rise), child: child),
      );
    },
    child: Text(
      '+${formatSeron(seron)}',
      style: AppFonts.ui(
        size: AppFontSize.caption,
        weight: FontWeight.w700,
        color: AmbientPalette.of(context).accent,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    ),
  );
}

/// The number, rising in when it grows.
class _Count extends StatelessWidget {
  const _Count(this.n, {required this.color});
  final int n;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.normal,
    switchInCurve: AppMotion.enter,
    switchOutCurve: AppMotion.exit,
    transitionBuilder: (child, a) => SettledFade(
      opacity: a,
      child: SlideTransition(
        position: a.drive(
          Tween(begin: const Offset(0, 0.45), end: Offset.zero),
        ),
        child: child,
      ),
    ),
    child: Text(
      '$n',
      key: ValueKey(n),
      style: AppFonts.ui(
        size: AppFontSize.bodyLg,
        weight: FontWeight.w700,
        color: color,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    ),
  );
}

/// A ring filling clockwise from the top: a faint track, the arc over it.
class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.stroke,
    this.glow = false,
  });
  final double progress;
  final Color color;
  final double stroke;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color.withValues(alpha: 0.18),
    );
    if (progress <= 0) return;
    final sweep = 2 * math.pi * progress;
    // Its colors start at the back of its round end, not at its middle: that
    // half was past the last of them, a bright dot where the ring begins.
    final back = progress < 1 ? stroke / rect.width * 1.2 : 0.0;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.min(sweep + back, 2 * math.pi),
        colors: [color.withValues(alpha: 0.55), color],
        transform: GradientRotation(-math.pi / 2 - back),
      ).createShader(rect);
    if (glow) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 2.5
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.22)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 1.5),
      );
    }
    canvas.drawArc(rect, -math.pi / 2, sweep, false, arc);
    // Whole, it ends over its own start, round as ever.
    if (progress >= 1) {
      canvas.drawCircle(rect.topCenter, stroke / 2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.stroke != stroke ||
      old.glow != glow;
}

/// The flame catching: a ring of light opening from the ember and a few
/// sparks flying off it, drawn past the chip's edge. From [from] on.
class _CatchPainter extends CustomPainter {
  _CatchPainter(this.t, {required this.color, required this.from})
    : super(repaint: t);
  final Animation<double> t;
  final Color color;
  final double from;

  static const _sparks = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final p = ((t.value - from) / (1 - from)).clamp(0.0, 1.0);
    if (p <= 0) return;
    final c = size.center(Offset.zero);
    final r0 = size.shortestSide / 2;
    final out = Curves.easeOutCubic.transform(p);
    final fade = 1 - Curves.easeIn.transform(p);
    // The soft flash, gone by half way.
    final flash = (1 - p * 2).clamp(0.0, 1.0);
    if (flash > 0) {
      canvas.drawCircle(
        c,
        r0 * (1 + out * 0.6),
        Paint()
          ..color = color.withValues(alpha: 0.35 * flash)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawCircle(
      c,
      r0 + out * 11,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * fade + 0.3
        ..color = color.withValues(alpha: 0.75 * fade),
    );
    final spark = Paint()..color = color.withValues(alpha: fade);
    for (var i = 0; i < _sparks; i++) {
      // Up more than down, like a flame.
      final a = -math.pi / 2 + (i - (_sparks - 1) / 2) * (math.pi / 5.5);
      final d = r0 + 2 + out * (9 + (i.isEven ? 4 : 0));
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * d,
        1.6 * fade + 0.4,
        spark,
      );
    }
  }

  @override
  bool shouldRepaint(_CatchPainter old) =>
      old.t != t || old.color != color || old.from != from;
}

/// [still] while today already counts: then nothing in it changes the page
/// under it. Before, a tap in it can light today, and the chip below.
Future<void> showRachaSheet(BuildContext context, {bool still = true}) =>
    showGlassSheet(context, still: still, builder: (_) => const RachaSheet());

/// What the chip opens: the ember with its ring, what lit today (or what
/// could), the week, the milestones and the best streak. Nothing in it
/// moves on its own: no blurred glyphs, no clocks, so it slides in on the
/// first frame.
class RachaSheet extends ConsumerWidget {
  const RachaSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ember = AmbientPalette.of(context).accent;
    final r = ref.watch(rachaProvider);
    final sparks = ref.watch(rachaSparksProvider);
    final kindling = ref.watch(rachaKindlingProvider);
    final now = ref.read(clockProvider)();
    final atRisk = !r.today && r.length > 0 && now.hour >= _lateHour;
    final l = context.l;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        children: [
          _Ember(racha: r, ember: ember),
          const SizedBox(height: AppSpacing.md),
          AnimatedSwitcher(
            transitionBuilder: SettledFade.switching,
            duration: AppMotion.normal,
            child: Text(
              l.rachaDaysInARow(r.length),
              key: ValueKey(r.length),
              style: AppFonts.display(size: AppFontSize.headline),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          AnimatedSwitcher(
            transitionBuilder: SettledFade.switching,
            duration: AppMotion.normal,
            child: Text(
              r.today
                  ? l.rachaTodayCounts
                  : r.length == 0
                  ? l.rachaRelight
                  : l.rachaUntilMidnight,
              key: ValueKey(r.today),
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                color: r.today || atRisk ? ember : AppColors.lunaDim,
                weight: FontWeight.w600,
              ),
            ),
          ),
          // Today: what lit it, or what could. Lit from here, one gives way
          // to the other without a jump.
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              transitionBuilder: SettledFade.switching,
              duration: AppMotion.normal,
              switchInCurve: AppMotion.enter,
              switchOutCurve: AppMotion.exit,
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              child: r.today && sparks.isNotEmpty
                  ? _TodaySection(
                      key: const ValueKey('lit'),
                      label: l.rachaSparksTitle,
                      child: _Sparks(sparks),
                    )
                  : !r.today && kindling.hasAny
                  ? _TodaySection(
                      key: const ValueKey('kindling'),
                      label: l.rachaKindleTitle,
                      child: _Kindling(kindling),
                    )
                  : const SizedBox(
                      key: ValueKey('none'),
                      width: double.infinity,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(l.rachaWeek),
          GlassCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: _Week(racha: r, now: now, ember: ember),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              l.rachaLore,
              textAlign: TextAlign.center,
              style: AppFonts.ui(color: AppColors.lunaFaint, height: 1.55),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(l.rachaMilestones),
          GlassCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: _Milestones(racha: r, ember: ember),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 16,
                color: AppColors.lunaDim,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                l.rachaBest(r.best),
                style: AppFonts.ui(
                  color: AppColors.lunaDim,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The big ember: a soft halo (a gradient, not a blur), the ring toward the
/// next milestone and the flame.
class _Ember extends StatelessWidget {
  const _Ember({required this.racha, required this.ember});
  final Racha racha;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    // Lit while the sheet is open, it warms up; opened lit, it simply is.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: racha.today ? 1 : 0),
      duration: AppMotion.slow,
      curve: AppMotion.move,
      builder: (context, lit, _) {
        final c = Color.lerp(AppColors.lunaFaint, ember, lit)!;
        return SizedBox.square(
          dimension: 116,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  ember.withValues(alpha: 0.12 + 0.26 * lit),
                  ember.withValues(alpha: 0.03 + 0.07 * lit),
                  ember.withValues(alpha: 0),
                ],
                stops: const [0, 0.55, 1],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: CustomPaint(
                painter: _RingPainter(
                  progress: racha.toNext,
                  color: c,
                  stroke: 4,
                  glow: lit > 0.5,
                ),
                child: Center(
                  child: Transform.scale(
                    // A small swell as it catches.
                    scale:
                        1 +
                        0.12 * math.sin(math.pi * lit) * (racha.today ? 1 : 0),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      size: 46,
                      color: c,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A titled card in the sheet's today place.
class _TodaySection extends StatelessWidget {
  const _TodaySection({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(label),
        GlassCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: child,
        ),
      ],
    ),
  );
}

/// What could still light today, with the step that does it: an hour in
/// the world crossed most lately, an episode of the series being watched.
class _Kindling extends ConsumerStatefulWidget {
  const _Kindling(this.kindling);
  final RachaKindling kindling;

  @override
  ConsumerState<_Kindling> createState() => _KindlingState();
}

class _KindlingState extends ConsumerState<_Kindling> {
  // One step is enough: a second tap before the day lights adds nothing.
  var _done = false;

  void _step(Future<void> Function() step) {
    if (_done) return;
    HapticFeedback.mediumImpact();
    setState(() => _done = true);
    step().catchError((Object _) {
      if (mounted) setState(() => _done = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final (:world, :series) = widget.kindling;
    return Column(
      children: [
        if (world case final g?)
          _KindleRow(
            title: g.title,
            detail: formatHours(g.hours),
            sunny: false,
            action: l.rachaKindleHour,
            tooltip: l.addOneHour,
            enabled: !_done,
            onTap: () => _step(
              () => ref
                  .read(libraryActionsProvider)
                  .edit(g.id, (g) => g.copyWith(hours: g.hours + 1)),
            ),
          ),
        if (series case final m?)
          _KindleRow(
            title: m.title,
            detail: m.episodes == null
                ? l.movieEpisodesSeenOpen(m.episodesSeen)
                : l.movieEpisodesSeen(m.episodesSeen, m.episodes!),
            sunny: true,
            action: l.movieEpisodeNext,
            tooltip: l.movieEpisodeNext,
            enabled: !_done,
            onTap: () => _step(
              () => ref.read(movieActionsProvider).stepEpisodes(m.id, 1),
            ),
          ),
      ],
    );
  }
}

class _KindleRow extends StatelessWidget {
  const _KindleRow({
    required this.title,
    required this.detail,
    required this.sunny,
    required this.action,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });
  final String title, detail, action, tooltip;
  final bool sunny, enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final world = sunny ? AmbientPalette.sunny : AmbientPalette.tsuki;
    final ember = AmbientPalette.of(context).accent;
    // Taller than that with big letters.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          _WorldMark(sunny: sunny, color: world.accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.body,
                    weight: FontWeight.w600,
                    color: AppColors.luna,
                  ),
                ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Semantics(
            button: true,
            enabled: enabled,
            label: '$tooltip, $title',
            excludeSemantics: true,
            child: Pressable(
              radius: AppRadius.pill,
              onTap: enabled ? onTap : null,
              child: AnimatedOpacity(
                duration: AppMotion.fast,
                opacity: enabled ? 1 : 0.45,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    color: ember.withValues(alpha: 0.16),
                    border: Border.all(color: ember.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 15,
                        color: ember,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        action,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          weight: FontWeight.w700,
                          color: ember,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Which world a row is in: the moon for Tsuki, the sun for Sunny.
class _WorldMark extends StatelessWidget {
  const _WorldMark({required this.sunny, required this.color});
  final bool sunny;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: 0.14),
    ),
    child: Icon(
      sunny ? Icons.wb_sunny_rounded : Icons.nightlight_round,
      size: 16,
      color: color,
    ),
  );
}

/// What lit today: a row per work, the world it's in, what was done.
class _Sparks extends StatelessWidget {
  const _Sparks(this.sparks);
  final List<RachaSpark> sparks;

  /// More than this and the rest is a count.
  static const _shown = 4;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final rest = sparks.length - _shown;
    return Column(
      children: [
        for (final s in sparks.take(_shown)) _SparkRow(s),
        if (rest > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              l.rachaSparksMore(rest),
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
                weight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}

class _SparkRow extends StatelessWidget {
  const _SparkRow(this.spark);
  final RachaSpark spark;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final world = spark.sunny ? AmbientPalette.sunny : AmbientPalette.tsuki;
    final what = [
      for (final s in spark.what)
        switch (s) {
          SeronSource.horas when spark.hours > 0 => l.rachaSparkHours(
            formatHours(spark.hours),
          ),
          SeronSource.estrella => l.rachaSparkStar,
          SeronSource.completo => l.rachaSparkFull,
          SeronSource.solenVista => l.rachaSparkSeen,
          SeronSource.solenRevista => l.rachaSparkAgain,
          SeronSource.solenEpisodios => l.rachaSparkEpisodes,
          _ => null,
        },
    ].nonNulls.join(' · ');
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          _WorldMark(sunny: spark.sunny, color: world.accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              spark.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: AppFontSize.body,
                weight: FontWeight.w600,
                color: AppColors.luna,
              ),
            ),
          ),
          if (what.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              what,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                weight: FontWeight.w600,
                color: world.accent,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ],
      ),
    );
  }
}

/// The last seven days, oldest on the left: an ember on each day with
/// progress, joined to its neighbors while the run holds; today ringed.
class _Week extends StatelessWidget {
  const _Week({required this.racha, required this.now, required this.ember});
  final Racha racha;
  final DateTime now;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final narrow = DateFormat('EEEEE', locale);
    final full = DateFormat('EEEE', locale);
    final l = context.l;
    const n = Racha.week;
    return Row(
      children: [
        for (var col = 0; col < n; col++)
          () {
            final ago = n - 1 - col;
            final day = DateTime(now.year, now.month, now.day - ago);
            final on = racha.activeAgo(ago);
            final name = full.format(day);
            return Expanded(
              child: Semantics(
                label: on ? l.rachaDayLit(name) : l.rachaDayDark(name),
                excludeSemantics: true,
                child: _Day(
                  label: narrow.format(day).toUpperCase(),
                  on: on,
                  today: ago == 0,
                  linkLeft: on && col > 0 && racha.activeAgo(ago + 1),
                  linkRight: on && ago > 0 && racha.activeAgo(ago - 1),
                  ember: ember,
                ),
              ),
            );
          }(),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.label,
    required this.on,
    required this.today,
    required this.linkLeft,
    required this.linkRight,
    required this.ember,
  });
  final String label;
  final bool on, today, linkLeft, linkRight;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    const dot = 30.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            weight: today ? FontWeight.w700 : FontWeight.w500,
            color: today ? ember : AppColors.lunaFaint,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: dot,
          child: CustomPaint(
            painter: _LinkPainter(
              left: linkLeft,
              right: linkRight,
              color: ember.withValues(alpha: 0.28),
              thickness: dot * 0.42,
            ),
            child: Center(
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: on
                      ? RadialGradient(
                          colors: [
                            ember.withValues(alpha: 0.55),
                            ember.withValues(alpha: 0.22),
                          ],
                        )
                      : null,
                  border: on
                      ? null
                      : Border.all(
                          color: today
                              ? ember.withValues(alpha: 0.7)
                              : AppColors.lunaFaint.withValues(alpha: 0.35),
                          width: today ? 1.5 : 1,
                        ),
                ),
                child: on
                    ? const Icon(
                        Icons.local_fire_department_rounded,
                        size: 17,
                        color: AppColors.luna,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The band joining two lit days, drawn half on each side of a cell.
class _LinkPainter extends CustomPainter {
  const _LinkPainter({
    required this.left,
    required this.right,
    required this.color,
    required this.thickness,
  });
  final bool left, right;
  final Color color;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    if (!left && !right) return;
    final paint = Paint()..color = color;
    final mid = size.width / 2;
    final top = (size.height - thickness) / 2;
    if (left) {
      canvas.drawRect(Rect.fromLTWH(0, top, mid, thickness), paint);
    }
    if (right) {
      canvas.drawRect(
        Rect.fromLTWH(mid, top, size.width - mid, thickness),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_LinkPainter old) =>
      old.left != left ||
      old.right != right ||
      old.color != color ||
      old.thickness != thickness;
}

/// The milestones as a path: a line from the first to the last, lit as far
/// as the streak goes; each node an ember once reached, the next one
/// ringed with how far along it is.
class _Milestones extends StatelessWidget {
  const _Milestones({required this.racha, required this.ember});
  final Racha racha;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    final marks = Racha.milestones.entries.toList();
    final next = racha.nextMilestone;
    return Column(
      children: [
        for (var i = 0; i < marks.length; i++)
          _Mark(
            days: marks[i].key,
            seron: marks[i].value,
            reached: racha.length >= marks[i].key,
            next: marks[i].key == next,
            progress: marks[i].key == next ? racha.toNext : 0,
            left: marks[i].key - racha.length,
            first: i == 0,
            last: i == marks.length - 1,
            // The line below a node is lit once the streak has passed it.
            litAbove: racha.length >= marks[i].key,
            litBelow: i + 1 < marks.length && racha.length >= marks[i + 1].key,
            ember: ember,
          ),
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({
    required this.days,
    required this.seron,
    required this.reached,
    required this.next,
    required this.progress,
    required this.left,
    required this.first,
    required this.last,
    required this.litAbove,
    required this.litBelow,
    required this.ember,
  });
  final int days, seron, left;
  final bool reached, next, first, last, litAbove, litBelow;
  final double progress;
  final Color ember;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final c = reached ? ember : (next ? AppColors.luna : AppColors.lunaFaint);
    const node = 22.0;
    final letters = MediaQuery.textScalerOf(context);
    return SizedBox(
      // Its two lines, at any text size.
      height: math.max(
        52,
        (letters.scale(AppFontSize.bodyLg) +
                letters.scale(AppFontSize.caption)) *
            1.5,
      ),
      child: Row(
        children: [
          SizedBox(
            width: node,
            child: CustomPaint(
              painter: _PathPainter(
                above: !first,
                below: !last,
                litAbove: litAbove,
                litBelow: litBelow,
                ember: ember,
                gap: node / 2 + 3,
              ),
              child: Center(
                child: SizedBox.square(
                  dimension: node,
                  child: reached
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ember.withValues(alpha: 0.24),
                          ),
                          child: Icon(
                            Icons.local_fire_department_rounded,
                            size: 14,
                            color: ember,
                          ),
                        )
                      : CustomPaint(
                          painter: _RingPainter(
                            progress: progress,
                            color: next ? ember : AppColors.lunaFaint,
                            stroke: 2,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.rachaMilestoneDays(days),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: next || reached ? FontWeight.w700 : FontWeight.w500,
                    color: c,
                  ),
                ),
                if (next)
                  Text(
                    l.rachaDaysLeft(left),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: ember,
                      weight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              // Each ambiente's own color, as the flame: lit once
              // reached, softer while ahead.
              color: ember.withValues(
                alpha: reached ? 0.18 : (next ? 0.1 : 0.06),
              ),
            ),
            child: Text(
              '+${formatSeron(seron)}',
              style: AppFonts.ui(
                size: AppFontSize.body,
                color: ember.withValues(alpha: reached || next ? 1 : 0.55),
                weight: FontWeight.w700,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }
}

/// The milestone path's line through one row, leaving a gap at the node.
class _PathPainter extends CustomPainter {
  const _PathPainter({
    required this.above,
    required this.below,
    required this.litAbove,
    required this.litBelow,
    required this.ember,
    required this.gap,
  });
  final bool above, below, litAbove, litBelow;
  final Color ember;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final mid = size.height / 2;
    Paint line(bool lit) => Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = lit
          ? ember.withValues(alpha: 0.6)
          : AppColors.lunaFaint.withValues(alpha: 0.18);
    if (above) {
      canvas.drawLine(Offset(x, 0), Offset(x, mid - gap), line(litAbove));
    }
    if (below) {
      canvas.drawLine(
        Offset(x, mid + gap),
        Offset(x, size.height),
        line(litBelow),
      );
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.above != above ||
      old.below != below ||
      old.litAbove != litAbove ||
      old.litBelow != litBelow ||
      old.ember != ember ||
      old.gap != gap;
}
