import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';
import '../widgets/settled_fade.dart';

/// How a page of a tab comes over another one (Perfil over Inicio, Ajustes
/// over Perfil, a whole shelf over Biblioteca), and how it gives way to the
/// next: both share the tab's sky, with nothing of their own behind them,
/// so the two have to move as one. The one coming slides in from the right
/// as it shows; the one under it leaves a little to the left as it goes.
/// Back, the same the other way round.
///
/// Every page of a tab wears both halves: one that only came, and never
/// gave way, stayed whole under the next one and vanished at once when that
/// one had landed (Perfil under Ajustes).
///
/// Only layers move: the pages are drawn once, no letter made again.
class TabPageMotion extends StatefulWidget {
  const TabPageMotion({
    super.key,
    required this.animation,
    required this.secondary,
    required this.child,
  });

  /// Its own coming (and going).
  final Animation<double> animation;

  /// The coming (and going) of the page over it.
  final Animation<double> secondary;
  final Widget child;

  static const duration = Duration(milliseconds: 360);
  static const reverseDuration = Duration(milliseconds: 320);

  /// Off at once and landing softly, as the tabs' own slide.
  static const move = Cubic(0.3, 0, 0, 1);

  /// The one that comes shows a moment after the other begins to go, and
  /// they cross while both move: never a sky with neither, and never both
  /// whole over each other.
  static const comes = Interval(0.2, 0.75, curve: Curves.easeOut);
  static const goes = Interval(0, 0.45, curve: Curves.easeOut);

  /// How far each travels, in page widths.
  static const _in = Offset(0.1, 0);
  static const _out = Offset(-0.05, 0);

  @override
  State<TabPageMotion> createState() => _TabPageMotionState();
}

class _TabPageMotionState extends State<TabPageMotion> {
  late CurvedAnimation _shown, _placed, _covered, _aside;

  @override
  void initState() {
    super.initState();
    _make();
  }

  /// Leaving is coming told backward in time, not the same curves run in
  /// reverse (those would start slow and stop dead): hence the flips.
  void _make() {
    _shown = CurvedAnimation(
      parent: widget.animation,
      curve: TabPageMotion.comes,
      reverseCurve: TabPageMotion.goes.flipped,
    );
    _placed = CurvedAnimation(
      parent: widget.animation,
      curve: TabPageMotion.move,
      reverseCurve: TabPageMotion.move.flipped,
    );
    _covered = CurvedAnimation(
      parent: widget.secondary,
      curve: TabPageMotion.goes,
      reverseCurve: TabPageMotion.comes.flipped,
    );
    _aside = CurvedAnimation(
      parent: widget.secondary,
      curve: TabPageMotion.move,
      reverseCurve: TabPageMotion.move.flipped,
    );
  }

  void _drop() {
    _shown.dispose();
    _placed.dispose();
    _covered.dispose();
    _aside.dispose();
  }

  @override
  void didUpdateWidget(TabPageMotion old) {
    super.didUpdateWidget(old);
    if (old.animation == widget.animation &&
        old.secondary == widget.secondary) {
      return;
    }
    _drop();
    _make();
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  static final _whole = Tween(begin: 1.0, end: 0.0);
  static final _coming = Tween(begin: TabPageMotion._in, end: Offset.zero);
  static final _leaving = Tween(begin: Offset.zero, end: TabPageMotion._out);

  @override
  Widget build(BuildContext context) {
    // With the phone's animations off: only the fade.
    final still = MediaQuery.disableAnimationsOf(context);
    const rest = AlwaysStoppedAnimation(Offset.zero);
    return SettledFade(
      opacity: _whole.animate(_covered),
      child: SettledFade(
        opacity: _shown,
        child: SlideTransition(
          position: still ? rest : _leaving.animate(_aside),
          child: SlideTransition(
            position: still ? rest : _coming.animate(_placed),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// How a page comes over the whole screen: it fades in while it rises a
/// little, like something surfacing; it leaves the same way, quicker. Only
/// the page that moves is drawn apart; the one below stays.
///
/// No scale: text drawn at a new size has its letters made again, and a
/// page growing 3 % made every letter on it again on each frame (15 to 25
/// ms a frame on a phone on OpenGL ES, the opening of every page stuttered).
class SurfaceMotion extends StatefulWidget {
  const SurfaceMotion({
    super.key,
    required this.animation,
    this.from,
    required this.child,
  });

  final Animation<double> animation;

  /// For a sky, which is hardly any text: rather than rising, it closes in
  /// from this many times its size.
  final double? from;
  final Widget child;

  @override
  State<SurfaceMotion> createState() => _SurfaceMotionState();
}

class _SurfaceMotionState extends State<SurfaceMotion> {
  late var _curved = _make();

  CurvedAnimation _make() => CurvedAnimation(
    parent: widget.animation,
    curve: AppMotion.enter,
    reverseCurve: AppMotion.enter.flipped,
  );

  @override
  void didUpdateWidget(SurfaceMotion old) {
    super.didUpdateWidget(old);
    if (old.animation == widget.animation) return;
    _curved.dispose();
    _curved = _make();
  }

  @override
  void dispose() {
    _curved.dispose();
    super.dispose();
  }

  static final _rise = Tween(begin: const Offset(0, 0.03), end: Offset.zero);

  @override
  Widget build(BuildContext context) {
    // With the phone's animations off: only the fade.
    final still = MediaQuery.disableAnimationsOf(context);
    return SettledFade(
      opacity: _curved,
      child: switch (widget.from) {
        final from? => ScaleTransition(
          scale: still
              ? kAlwaysCompleteAnimation
              : Tween(begin: from, end: 1.0).animate(_curved),
          child: widget.child,
        ),
        null => SlideTransition(
          position: still
              ? const AlwaysStoppedAnimation(Offset.zero)
              : _rise.animate(_curved),
          child: widget.child,
        ),
      },
    );
  }
}
