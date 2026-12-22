import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A cover or poster flying between a list and its ficha flies as the
/// list's own copy, scaled: that picture is already decoded and on screen,
/// while the ficha's sharper one may still be loading (a flight drawn
/// from it would carry an empty frame halfway, then pop in). It lands as
/// the ficha's, the same shape at the same size.
///
/// Flown back, as the ficha closes, the cover it lands on shines a moment
/// ([LandingGlow]): the eye finds its place in the list again.
Widget flyFromBelow(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromContext,
  BuildContext toContext,
) {
  final below = direction == HeroFlightDirection.push
      ? fromContext.widget
      : toContext.widget;
  if (direction == HeroFlightDirection.pop) {
    final tag = (below as Hero).tag;
    late final AnimationStatusListener landed;
    landed = (status) {
      if (status == AnimationStatus.forward) {
        // Turned back toward the ficha: it isn't closing after all.
        animation.removeStatusListener(landed);
      } else if (status == AnimationStatus.dismissed) {
        animation.removeStatusListener(landed);
        LandingGlow.land(tag);
      }
    };
    animation.addStatusListener(landed);
  }
  return FittedBox(fit: BoxFit.fill, child: (below as Hero).child);
}

/// A cover a ficha's cover can fly back to, by its hero's [tag]: when it
/// lands there it shines a moment in [color], a soft light around it and
/// a thin rim drawn in and let go.
///
/// Idle, it is a paint with nothing to paint: a list of hundreds pays
/// nothing for it.
class LandingGlow extends StatefulWidget {
  const LandingGlow({
    super.key,
    required this.tag,
    required this.color,
    required this.round,
    required this.child,
  });

  /// The tag of the [Hero] it wraps.
  final Object tag;
  final Color color;

  /// Its corners, as a share of its width.
  final double round;
  final Widget child;

  static const duration = Duration(milliseconds: 1100);

  /// The last cover landed on.
  static final _landed = ValueNotifier<Object?>(null);

  /// Lights the cover with [tag] (the next frame's, once its hero shows).
  static void land(Object tag) {
    _landed.value = null;
    _landed.value = tag;
  }

  @override
  State<LandingGlow> createState() => _LandingGlowState();
}

class _LandingGlowState extends State<LandingGlow>
    with SingleTickerProviderStateMixin {
  AnimationController? _shine;

  @override
  void initState() {
    super.initState();
    LandingGlow._landed.addListener(_heard);
  }

  void _heard() {
    if (LandingGlow._landed.value != widget.tag || !mounted) return;
    final shine = _shine ??= AnimationController(
      vsync: this,
      duration: LandingGlow.duration,
    )..addStatusListener(_done);
    setState(() {});
    shine.forward(from: 0);
  }

  void _done(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) setState(() {});
  }

  @override
  void dispose() {
    LandingGlow._landed.removeListener(_heard);
    _shine?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shine = _shine;
    final on = shine != null && shine.isAnimating;
    return CustomPaint(
      painter: on
          ? _Shine(shine, widget.color, widget.round, halo: true)
          : null,
      foregroundPainter: on
          ? _Shine(shine, widget.color, widget.round, halo: false)
          : null,
      child: widget.child,
    );
  }
}

/// The light behind ([halo]) or the rim over it.
class _Shine extends CustomPainter {
  _Shine(this.t, this.color, this.round, {required this.halo})
    : super(repaint: t);

  final Animation<double> t;
  final Color color;
  final double round;
  final bool halo;

  @override
  void paint(Canvas canvas, Size size) {
    // Quick in, slow out: it lands, then lets go.
    final v = t.value;
    final e = v < 0.18
        ? Curves.easeOut.transform(v / 0.18)
        : 1 - Curves.easeInOut.transform(((v - 0.18) / 0.82).clamp(0, 1));
    if (e <= 0) return;
    final r = Radius.circular(size.width * round);
    final box = RRect.fromRectAndRadius(Offset.zero & size, r);
    if (halo) {
      final blur = math.max(size.width * 0.16, 10.0);
      canvas.drawRRect(
        box.inflate(size.width * 0.02 * e),
        Paint()
          ..color = color.withValues(alpha: 0.55 * e)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      );
    } else {
      canvas.drawRRect(
        box.deflate(0.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color.withValues(alpha: 0.85 * e),
      );
    }
  }

  @override
  bool shouldRepaint(_Shine old) =>
      old.t != t || old.color != color || old.round != round;
}

/// Heroes inside it fly only while its page stands settled on screen:
/// to and from a page opened over it, never as the page itself comes or
/// goes.
///
/// For a row of covers on a ficha (what it recommends) that a list under it
/// shows too: flown as the ficha closed, each of them would leave its row
/// for the list's copy and land there shining, covers nobody opened; as
/// the ficha opened they flew out of the list into the row.
class SettledFlights extends StatefulWidget {
  const SettledFlights({super.key, required this.child});

  final Widget child;

  @override
  State<SettledFlights> createState() => _SettledFlightsState();
}

class _SettledFlightsState extends State<SettledFlights> {
  Animation<double>? _route;

  /// The page's first frame, laid out out of sight (as if already there)
  /// so the heroes coming in know where they land.
  bool _measuring = false;

  bool get _settled =>
      !_measuring &&
      (_route == null || _route!.status == AnimationStatus.completed);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final page = ModalRoute.of(context);
    _measuring = page?.offstage ?? false;
    final route = page?.animation;
    if (identical(route, _route)) return;
    _route?.removeStatusListener(_moved);
    _route = route?..addStatusListener(_moved);
  }

  // Heroes are gathered after the frame a page starts coming or going: the
  // build of that frame already has them out.
  void _moved(AnimationStatus _) => setState(() {});

  @override
  void dispose() {
    _route?.removeStatusListener(_moved);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      HeroMode(enabled: _settled, child: widget.child);
}
