import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show PaintingContextCallback;
import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';
import '../widgets/settled_fade.dart';
import '../widgets/whole_pixels.dart';
import 'surface_page.dart';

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
/// Only layers move, and by whole pixels ([WholePixels]): the pages are
/// drawn once, no letter made again.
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
        child: WholePixelSlide(
          position: still ? rest : _leaving.animate(_aside),
          child: WholePixelSlide(
            position: still ? rest : _coming.animate(_placed),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// How a page comes over the whole screen: it fades in while it rises a
/// little, like something surfacing; it leaves the same way, quicker.
///
/// While it moves it's a picture of itself, and so is the page under it
/// ([PageStill]): live, each of the two was drawn whole again on every
/// frame, this one through a layer as big as the screen, and the cover
/// flying between them paid for it.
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
  /// from this many times its size, live.
  final double? from;
  final Widget child;

  @override
  State<SurfaceMotion> createState() => _SurfaceMotionState();
}

class _SurfaceMotionState extends State<SurfaceMotion> {
  late var _curved = _make();
  late var _surfacing = _Surfacing(_curved);

  CurvedAnimation _make() => CurvedAnimation(
    parent: widget.animation,
    curve: AppMotion.enter,
    reverseCurve: AppMotion.enter.flipped,
  );

  void _drop() {
    _surfacing.dispose();
    _curved.dispose();
  }

  @override
  void didUpdateWidget(SurfaceMotion old) {
    super.didUpdateWidget(old);
    if (old.animation == widget.animation) return;
    final before = _surfacing, was = _curved;
    // Its picture's painter is let go of once the new one is in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      before.dispose();
      was.dispose();
    });
    _curved = _make();
    _surfacing = _Surfacing(_curved);
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // With the phone's animations off: only the fade.
    final still = MediaQuery.disableAnimationsOf(context);
    final from = widget.from;
    if (from == null) {
      _surfacing.rises = !still;
      return PageStill(painter: _surfacing, child: widget.child);
    }
    return SettledFade(
      opacity: _curved,
      child: ScaleTransition(
        scale: still
            ? kAlwaysCompleteAnimation
            : Tween(begin: from, end: 1.0).animate(_curved),
        child: widget.child,
      ),
    );
  }
}

/// A page that's a picture of itself while a page over the whole screen
/// comes or goes ([SurfacePage.moving]), be it that one or the one under
/// it, and itself the rest of the time.
class PageStill extends StatefulWidget {
  const PageStill({super.key, this.painter, required this.child});

  /// How it's drawn, picture or not (none: as it is).
  final SnapshotPainter? painter;
  final Widget child;

  @override
  State<PageStill> createState() => _PageStillState();
}

class _PageStillState extends State<PageStill> {
  final _picture = SnapshotController();

  @override
  void initState() {
    super.initState();
    SurfacePage.moving.addListener(_moved);
  }

  void _moved() =>
      _picture.allowSnapshotting = SurfacePage.moving.value != null;

  @override
  void dispose() {
    SurfacePage.moving.removeListener(_moved);
    _picture.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch (widget.painter) {
    // Permissive: with a trailer playing on it, it moves as it is.
    final painter? => SnapshotWidget(
      controller: _picture,
      mode: SnapshotMode.permissive,
      painter: painter,
      child: widget.child,
    ),
    null => SnapshotWidget(
      controller: _picture,
      mode: SnapshotMode.permissive,
      child: widget.child,
    ),
  };
}

/// The fade and the rise of a page, in its picture's own paint: no layer.
class _Surfacing extends SnapshotPainter {
  _Surfacing(this.shown) {
    shown.addListener(notifyListeners);
  }

  final Animation<double> shown;
  bool rises = true;

  /// How far below it starts, in its own heights.
  static const _below = 0.03;

  Offset _from(Offset offset, Size size) => rises
      ? offset + Offset(0, size.height * _below * (1 - shown.value))
      : offset;

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    if (shown.value <= 0) return;
    context.canvas.drawImageRect(
      image,
      Offset.zero & sourceSize,
      _from(offset, size) & size,
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(0, 0, 0, shown.value.clamp(0, 1)),
    );
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) {
    final alpha = ui.Color.getAlphaFromOpacity(shown.value.clamp(0, 1));
    if (alpha == 0) return;
    final at = _from(offset, size);
    if (alpha == 255) return painter(context, at);
    context.pushOpacity(at, alpha, painter);
  }

  @override
  void dispose() {
    shown.removeListener(notifyListeners);
    super.dispose();
  }

  @override
  bool shouldRepaint(_Surfacing old) => old != this;
}
