import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/ambiente_providers.dart';
import '../../state/estrenos_providers.dart';
import '../../state/library_providers.dart';
import '../glass/glass.dart';
import 'ambiente_peek_card.dart';

/// Tsuki | Sunny: a pill of glass with a thumb of light that slides to the
/// ambiente the app is in, tinted with that half's own light (the moon's
/// blue, the sun's gold). Its two glyphs are drawn, not borrowed: a crescent
/// with a star, and a sun whose rays turn a little when it's chosen.
///
/// A touch anywhere on it changes the ambiente, and the new sky opens from
/// there. Dragged, the thumb follows the finger and the other sky opens as
/// far as it has gone: let go past the middle and it changes, short of it
/// and the sky closes again. As the thumb crosses, the moon passes over the
/// sun. A small star on the other half says something waits there, and each
/// glyph is a touch brighter in its own hours (the moon at night, the sun
/// by day).
///
/// Held, it shows what waits on the other side without going there: a card
/// below the pill and a glimpse of that sky at the finger. Let go and both
/// go away; slide while holding and it changes as a drag does.
class AmbienteSwitch extends ConsumerStatefulWidget {
  const AmbienteSwitch({super.key});

  @override
  ConsumerState<AmbienteSwitch> createState() => _AmbienteSwitchState();
}

class _AmbienteSwitchState extends ConsumerState<AmbienteSwitch>
    with SingleTickerProviderStateMixin {
  /// Where the finger took the thumb from, and how far toward the other
  /// half it has gone (0..1). Kept at 1 after a drag let go past the middle
  /// until the ambiente has changed, so the thumb never turns back.
  Ambiente? _from;
  Offset? _origin;
  var _drag = 0.0;
  var _held = false;

  /// Past the middle: one click as it crosses, each way.
  var _past = false;

  /// Held still: the card of the other side is up, and the other sky shows
  /// a little ([_glimpse]) even before the finger moves.
  var _peeking = false;
  late final _glimpse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addListener(_showPeek);
  static const _glimpseReach = 0.14;

  /// The card, in the root overlay, hung under the pill by [_link]. Its
  /// opacity follows [_cardShown]: 1 held still, less as the finger goes
  /// over, 0 to leave.
  final _link = LayerLink();
  OverlayEntry? _card;
  final _cardShown = ValueNotifier<double>(0);

  void _switch(Ambiente to, Offset? from) {
    // A new sky still opening: this touch waits for it.
    if (ambienteOpening.value) return;
    HapticFeedback.selectionClick();
    ref.read(ambienteActionsProvider).switchTo(to, from: from);
  }

  void _start(DragStartDetails d) {
    if (ambienteOpening.value || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    setState(() {
      _from = ref.read(ambienteProvider);
      _origin = d.globalPosition;
      _drag = 0;
      _held = true;
      _past = false;
    });
  }

  void _update(DragUpdateDetails d) => _scrub(d.globalPosition);

  void _scrub(Offset at) {
    final from = _from, origin = _origin;
    if (from == null || origin == null || !_held) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    // The thumb travels half the pill.
    final travel = box.size.width / 2 - 5;
    final dx = at.dx - origin.dx;
    final p = ((from == Ambiente.tsuki ? dx : -dx) / travel).clamp(0.0, 1.0);
    if ((p > 0.5) != _past) {
      _past = p > 0.5;
      HapticFeedback.selectionClick();
    }
    setState(() => _drag = p);
    // The card makes way for the sky as the finger goes over.
    if (_peeking) _cardShown.value = (1 - p * 2).clamp(0.0, 1.0);
    _showPeek();
  }

  /// The other sky, open as far as the finger has gone (or the glimpse).
  void _showPeek() {
    final from = _from, origin = _origin;
    if (from == null || origin == null || !_held) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    final glimpse = _peeking ? _glimpse.value * _glimpseReach : 0.0;
    ambientePeek.value = (
      to: from.other,
      origin: origin,
      progress: _drag > glimpse ? _drag : glimpse,
    );
  }

  void _end(DragEndDetails d) => _release(d.velocity.pixelsPerSecond.dx);

  void _holdStart(LongPressStartDetails d) {
    if (ambienteOpening.value) return;
    HapticFeedback.lightImpact();
    setState(() {
      _from = ref.read(ambienteProvider);
      _origin = d.globalPosition;
      _drag = 0;
      _held = true;
      _past = false;
      _peeking = true;
    });
    _openCard();
    if (MediaQuery.disableAnimationsOf(context)) return;
    _glimpse.forward(from: 0);
  }

  void _holdEnd() {
    if (!_peeking) return;
    _peeking = false;
    _glimpse.stop();
    _closeCard();
    _release(0);
  }

  void _release(double vx) {
    final from = _from;
    if (from == null || !_held) return;
    final v = vx * (from == Ambiente.tsuki ? 1 : -1);
    // Past the middle, or flung toward the other side.
    if (_drag > 0.5 || (v > 650 && _drag > 0.08)) {
      setState(() {
        _held = false;
        _drag = 1;
      });
      ref.read(ambienteActionsProvider).switchTo(from.other, from: _origin);
    } else {
      _cancel();
    }
  }

  void _cancel() {
    if (_peeking) {
      _peeking = false;
      _glimpse.stop();
      _closeCard();
    }
    ambientePeek.value = null;
    if (!mounted) return;
    setState(() {
      _from = null;
      _held = false;
      _drag = 0;
    });
  }

  void _openCard() {
    _cardShown.value = 1;
    if (_card != null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final screen = MediaQuery.sizeOf(context).width;
    // A little wider than the pill, never past the page's margins.
    final width = (box.size.width + 40)
        .clamp(0.0, screen - 2 * AppSpacing.page)
        .toDouble();
    final other = ref.read(ambienteProvider).other;
    _card = OverlayEntry(
      builder: (context) => Positioned(
        left: 0,
        top: 0,
        width: width,
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomCenter,
          followerAnchor: Alignment.topCenter,
          offset: const Offset(0, 10),
          child: IgnorePointer(
            child: _PeekFrame(
              shown: _cardShown,
              onHidden: _removeCard,
              // Its own text style: the overlay has no page under it.
              child: Material(
                type: MaterialType.transparency,
                child: AmbientScope(
                  ambiente: other,
                  child: AmbientePeekCard(ambiente: other),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_card!);
  }

  void _closeCard() {
    if (_card == null) return;
    // Reduced motion: gone at once, nothing to fade.
    if (MediaQuery.disableAnimationsOf(context)) {
      _removeCard();
    } else {
      _cardShown.value = 0;
    }
  }

  /// Faded out: only now leaves the overlay (unless held again meanwhile).
  void _removeCard() {
    if (_peeking && _cardShown.value > 0) return;
    _card?.remove();
    _card?.dispose();
    _card = null;
  }

  @override
  void dispose() {
    if (_held) ambientePeek.value = null;
    _peeking = false;
    _removeCard();
    _glimpse.dispose();
    _cardShown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(ambienteProvider);
    final l = context.l;
    // The change a drag let go into has come: the thumb is where it is.
    if (_from != null && !_held && current != _from) {
      _from = null;
      _drag = 0;
    }
    final start = _from ?? current;
    final tsuki = start == Ambiente.tsuki;
    final news = ref.watch(otherAmbienteNewsProvider);
    // Its hours: the moon's from 20 to 5, the sun's the rest.
    ref.watch(hourTurnProvider);
    final hour = ref.read(clockProvider)().hour;
    final night = hour >= 20 || hour < 5;
    final light = Color.lerp(
      tsuki ? AppColors.seron : SunnyColors.sol,
      tsuki ? SunnyColors.sol : AppColors.seron,
      _drag,
    )!;
    final x = tsuki ? -1 + 2 * _drag : 1 - 2 * _drag;
    Widget half(Ambiente a) => Expanded(
      child: _Half(
        ambiente: a,
        label: a == Ambiente.tsuki ? l.ambienteTsuki : l.ambienteSunny,
        hint: a == Ambiente.tsuki ? l.ambienteTsukiHint : l.ambienteSunnyHint,
        light: a == Ambiente.tsuki ? AppColors.seron : SunnyColors.sol,
        selected: a == current,
        news: news && a != current,
        inHours: (a == Ambiente.tsuki) == night,
        onSwitch: _switch,
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      // The rim around the halves answers too: the whole pill is the button.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The halves say what they do; a drag is for the finger.
        excludeFromSemantics: true,
        onTapUp: (d) => _switch(current.other, d.globalPosition),
        onHorizontalDragStart: _start,
        onHorizontalDragUpdate: _update,
        onHorizontalDragEnd: _end,
        onHorizontalDragCancel: () {
          if (_held && !_peeking) _cancel();
        },
        onLongPressStart: _holdStart,
        onLongPressMoveUpdate: (d) => _scrub(d.globalPosition),
        onLongPressEnd: (_) => _holdEnd(),
        onLongPressCancel: () {
          if (_peeking) _cancel();
        },
        child: CompositedTransformTarget(
          link: _link,
          child: GlassCard(
            radius: AppRadius.pill,
            padding: const EdgeInsets.all(5),
            child: SizedBox(
              height: 44,
              child: Stack(
                children: [
                  // No overshoot: the thumb never leaves the pill. Under the
                  // finger it follows at once.
                  AnimatedAlign(
                    duration: _held ? Duration.zero : AppMotion.slow,
                    curve: AppMotion.move,
                    alignment: Alignment(x, 0),
                    child: FractionallySizedBox(
                      widthFactor: 0.5,
                      heightFactor: 1,
                      child: TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: light),
                        duration: _held ? Duration.zero : AppMotion.slow,
                        curve: AppMotion.move,
                        builder: (context, c, _) => _Thumb(light: c ?? light),
                      ),
                    ),
                  ),
                  // Fills the pill: the words sit in its middle, not its top.
                  Positioned.fill(
                    child: Row(
                      children: [half(Ambiente.tsuki), half(Ambiente.sunny)],
                    ),
                  ),
                  // The moon over the sun, where the thumb crosses.
                  Center(child: _Eclipse(ambiente: current)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The peek card's coming and going: it rises a little and fades in,
/// follows [shown] as the finger goes over, and calls [onHidden] once
/// faded out. With reduced motion it is simply there.
class _PeekFrame extends StatelessWidget {
  const _PeekFrame({
    required this.shown,
    required this.onHidden,
    required this.child,
  });

  final ValueListenable<double> shown;
  final VoidCallback onHidden;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ValueListenableBuilder<double>(
      valueListenable: shown,
      // Built once: only its opacity and place change.
      child: RepaintBoundary(child: child),
      builder: (context, v, child) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: v),
        duration: still ? Duration.zero : const Duration(milliseconds: 170),
        curve: Curves.easeOutCubic,
        onEnd: () {
          if (v == 0) onHidden();
        },
        child: child,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, -8 * (1 - t)),
            child: Transform.scale(
              scale: 0.96 + 0.04 * t,
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The lit half: a soft pane of the chosen light, brighter at the top, with
/// a fine rim.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.light});
  final Color light;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [light.withValues(alpha: 0.28), light.withValues(alpha: 0.1)],
      ),
      // No shadow under it: the pane is see-through, and a glow beneath
      // showed inside as a bar.
      border: Border.all(color: light.withValues(alpha: 0.55), width: 1),
    ),
  );
}

class _Half extends StatelessWidget {
  const _Half({
    required this.ambiente,
    required this.label,
    required this.hint,
    required this.light,
    required this.selected,
    required this.news,
    required this.inHours,
    required this.onSwitch,
  });

  final Ambiente ambiente;
  final String label;
  final String hint;

  /// Each half keeps its own light: the moon blue, the sun gold.
  final Color light;
  final bool selected;

  /// Something waits there (only ever on the other half).
  final bool news;

  /// Its own hours: the moon's night, the sun's day.
  final bool inHours;
  final void Function(Ambiente to, Offset? from) onSwitch;

  @override
  Widget build(BuildContext context) {
    // Barely brighter in its own hours, unlit: felt more than seen.
    final idle = inHours
        ? Color.lerp(AppColors.lunaFaint, light, 0.2)!
        : AppColors.lunaFaint;
    final tint = selected ? light : idle;
    void go() {
      final box = context.findRenderObject() as RenderBox?;
      final from = box?.localToGlobal(box.size.center(Offset.zero));
      onSwitch(selected ? ambiente.other : ambiente, from);
    }

    return Semantics(
      button: true,
      selected: selected,
      label: [label, hint, if (news) context.l.ambienteNews].join(', '),
      // To a screen reader the lit half is where it is, not a way back.
      onTap: selected ? null : go,
      excludeSemantics: true,
      // A plain touch: the thumb sliding over is its answer, with no
      // pressed light drawn inside the pill.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: go,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // A quarter turn of the rays (or a tilt of the moon) as it lights.
            AnimatedRotation(
              turns: selected
                  ? 0
                  : (ambiente == Ambiente.sunny ? -0.125 : 0.06),
              duration: AppMotion.slow,
              curve: AppMotion.move,
              child: AnimatedScale(
                scale: selected ? 1.08 : 0.92,
                duration: AppMotion.normal,
                curve: AppMotion.move,
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: tint),
                  duration: AppMotion.normal,
                  builder: (context, c, _) => CustomPaint(
                    size: const Size.square(20),
                    painter: ambiente == Ambiente.tsuki
                        ? _MoonGlyph(c ?? tint, glow: selected)
                        : _SunGlyph(c ?? tint, glow: selected),
                    // Something waits there: a small star by its glyph.
                    foregroundPainter: news ? _NewsStar(light) : null,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.luna : AppColors.lunaFaint,
                  letterSpacing: 0.4,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small star of [color] at a glyph's upper corner, with a faint halo.
class _NewsStar extends CustomPainter {
  const _NewsStar(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final at = Offset(size.width + 1, -1);
    canvas.drawCircle(
      at,
      4,
      Paint()
        ..color = color.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    _MoonGlyph._star(canvas, at, 3.6, color);
  }

  @override
  bool shouldRepaint(_NewsStar old) => old.color != color;
}

/// As the ambiente changes, the moon crosses the sun in the pill's middle,
/// where the thumb passes: covers it, a ring of light flares around them,
/// and goes on. Only at a change, never with reduced motion, and nothing
/// at all the rest of the time.
class _Eclipse extends StatefulWidget {
  const _Eclipse({required this.ambiente});
  final Ambiente ambiente;

  @override
  State<_Eclipse> createState() => _EclipseState();
}

class _EclipseState extends State<_Eclipse>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );

  @override
  void didUpdateWidget(_Eclipse old) {
    super.didUpdateWidget(old);
    if (old.ambiente != widget.ambiente &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: const Size(44, 30),
        painter: _EclipsePainter(
          _c,
          // The moon goes the way the thumb does.
          toSunny: widget.ambiente == Ambiente.sunny,
        ),
      ),
    ),
  );
}

class _EclipsePainter extends CustomPainter {
  _EclipsePainter(this.t, {required this.toSunny}) : super(repaint: t);
  final Animation<double> t;
  final bool toSunny;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v <= 0 || v >= 1) return;
    final c = size.center(Offset.zero);
    const r = 5.6;
    // Mostly there around the meeting, barely at the ends.
    final shown = math.pow(math.sin(v * math.pi), 1.6).toDouble();
    // Eased across: slow at the meeting, quick at the ends.
    final along = Curves.easeInOutSine.transform(v) * 2 - 1;
    final moon = c + Offset((toSunny ? along : -along) * 13, 0);
    // How well they meet: 1 at totality.
    final meet = (1 - (moon - c).distance / (2 * r)).clamp(0.0, 1.0);
    canvas.drawCircle(
      c,
      r * (1.6 + 0.9 * meet),
      Paint()
        ..color = SunnyColors.sol.withValues(alpha: 0.35 * shown)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()..color = SunnyColors.sol.withValues(alpha: shown),
    );
    // The corona at totality.
    if (meet > 0) {
      canvas.drawCircle(
        c,
        r + 1.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: 0.85 * meet * shown),
      );
    }
    canvas.drawCircle(
      moon,
      r + 0.4,
      Paint()..color = AppColors.abismo.withValues(alpha: shown),
    );
    canvas.drawCircle(
      moon,
      r + 0.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = AppColors.seron.withValues(alpha: 0.7 * shown),
    );
  }

  @override
  bool shouldRepaint(_EclipsePainter old) =>
      old.t != t || old.toSunny != toSunny;
}

/// A crescent moon with a small four-point star beside it.
class _MoonGlyph extends CustomPainter {
  const _MoonGlyph(this.color, {required this.glow});
  final Color color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(s * 0.44, s * 0.54);
    final r = s * 0.4;
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()..addOval(
        Rect.fromCircle(
          center: c + Offset(r * 0.62, -r * 0.38),
          radius: r * 0.86,
        ),
      ),
    );
    if (glow) {
      canvas.drawPath(
        crescent,
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawPath(crescent, Paint()..color = color);
    _star(canvas, Offset(s * 0.8, s * 0.2), s * 0.13, color);
  }

  static void _star(Canvas canvas, Offset at, double r, Color color) {
    final k = r * 0.28;
    final path = Path()
      ..moveTo(at.dx, at.dy - r)
      ..quadraticBezierTo(at.dx + k, at.dy - k, at.dx + r, at.dy)
      ..quadraticBezierTo(at.dx + k, at.dy + k, at.dx, at.dy + r)
      ..quadraticBezierTo(at.dx - k, at.dy + k, at.dx - r, at.dy)
      ..quadraticBezierTo(at.dx - k, at.dy - k, at.dx, at.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MoonGlyph old) => old.color != color || old.glow != glow;
}

/// A round sun with eight short, rounded rays.
class _SunGlyph extends CustomPainter {
  const _SunGlyph(this.color, {required this.glow});
  final Color color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final disc = s * 0.24;
    if (glow) {
      canvas.drawCircle(
        c,
        disc * 1.5,
        Paint()
          ..color = color.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawCircle(c, disc, Paint()..color = color);
    final ray = Paint()
      ..color = color
      ..strokeWidth = s * 0.1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = math.pi / 4 * i;
      final d = Offset(math.cos(a), math.sin(a));
      // The diagonal rays a touch shorter: it reads rounder.
      final reach = i.isEven ? 0.47 : 0.42;
      canvas.drawLine(c + d * s * 0.36, c + d * s * reach, ray);
    }
  }

  @override
  bool shouldRepaint(_SunGlyph old) => old.color != color || old.glow != glow;
}
