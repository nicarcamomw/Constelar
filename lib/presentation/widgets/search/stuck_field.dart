import 'dart:math' as math;
import 'dart:ui' show clampDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';

/// Buscar's field, that doesn't go with the page: it goes up with it till
/// just under the status bar and stays there, over the results, a veil of
/// the night coming in behind it.
class StuckField extends StatelessWidget {
  const StuckField({super.key, required this.child});

  final Widget child;

  /// The page under the field in [key]'s place back to its first results,
  /// if it was further down.
  static void bringUp(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) return;
    final sliver = context.findRenderObject();
    if (sliver is! _RenderStuck || sliver.geometry == null) return;
    final position = Scrollable.of(context).position;
    final to = math.max(0.0, math.min(sliver.from, position.maxScrollExtent));
    if (position.pixels <= to + 1) return;
    if (MediaQuery.disableAnimationsOf(context)) return position.jumpTo(to);
    // From far down, only the last stretch is seen: not every poster passed.
    if (position.pixels > to + 500) position.jumpTo(to + 500);
    position.animateTo(
      to,
      duration: AppMotion.normal,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => _Stuck(
    inset: MediaQuery.paddingOf(context).top + AppSpacing.sm,
    veil: AmbientPalette.of(context).background,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: child,
    ),
  );
}

class _Stuck extends SingleChildRenderObjectWidget {
  const _Stuck({required this.inset, required this.veil, super.child});

  final double inset;
  final Color veil;

  @override
  _RenderStuck createRenderObject(BuildContext context) =>
      _RenderStuck(inset, veil);

  @override
  void updateRenderObject(BuildContext context, _RenderStuck object) => object
    ..inset = inset
    ..veil = veil;
}

/// As a pinned header, but staying [inset] under the top of the screen (one
/// stays at its very edge), and painting its own veil as it sticks: scrolling
/// builds nothing.
class _RenderStuck extends RenderSliverSingleBoxAdapter {
  _RenderStuck(this._inset, this._veil);

  double _inset;
  set inset(double v) {
    if (v == _inset) return;
    _inset = v;
    markNeedsLayout();
  }

  Color _veil;
  set veil(Color v) {
    if (v == _veil) return;
    _veil = v;
    markNeedsPaint();
  }

  /// How far the page is scrolled when it begins to stay.
  double get from => constraints.precedingScrollExtent - _inset;

  /// How far down from its own place it's held.
  double _past = 0;

  @override
  void performLayout() {
    final c = constraints;
    child!.layout(c.asBoxConstraints(), parentUsesSize: true);
    final height = child!.size.height;
    // Where the page alone would have it, 0 once it's gone past the top.
    final y = c.viewportMainAxisExtent - c.remainingPaintExtent;
    _past = math.max(0, _inset - y);
    geometry = SliverGeometry(
      scrollExtent: height,
      paintOrigin: _past,
      paintExtent: math.min(height, c.remainingPaintExtent),
      layoutExtent: clampDouble(
        height - c.scrollOffset,
        0,
        math.min(height, c.remainingPaintExtent),
      ),
      maxPaintExtent: height,
      maxScrollObstructionExtent: _inset + height,
      cacheExtent: calculateCacheOffset(c, from: 0, to: height),
      hasVisualOverflow: true,
    );
    (child!.parentData! as SliverPhysicalParentData).paintOffset = Offset.zero;
  }

  @override
  double childMainAxisPosition(RenderBox child) => 0;

  /// Typed in while it's held here, it's in sight already: the page stays
  /// where it is, instead of going back to the field's own place.
  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {
    if (_past > 0) return;
    super.showOnScreen(
      descendant: descendant,
      rect: rect,
      duration: duration,
      curve: curve,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!geometry!.visible) return;
    final seen = (_past / 20).clamp(0.0, 1.0);
    if (seen > 0) {
      final height = child!.size.height;
      final area = Rect.fromLTWH(
        offset.dx,
        offset.dy - _inset,
        constraints.crossAxisExtent,
        _inset + height + AppSpacing.xl,
      );
      context.canvas.drawRect(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _veil.withValues(alpha: 0.98 * seen),
              _veil.withValues(alpha: 0.97 * seen),
              _veil.withValues(alpha: 0),
            ],
            stops: [0, (_inset + height) / area.height, 1],
          ).createShader(area),
      );
    }
    context.paintChild(child!, offset);
  }
}
