import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/ambient_palette.dart';
import '../../core/theme/tokens.dart';
import '../navigation/hands_off.dart' show BigMoves;
import 'cover_glow.dart';

/// A bar of light, as far along as [value] (0..1). It grows from nothing
/// once its page is in, and from where it was when [value] changes.
///
/// Growing, nothing is built or laid out again, and only the bar is drawn:
/// on a layer of its own while it moves, so the card around it isn't, and
/// back among the card's things once it's there. Its glow is one picture,
/// the one of its full length, stretched on the way: one for each length
/// made three dozen, and pushed the sky's out of the ones kept.
class GlowProgress extends StatefulWidget {
  const GlowProgress({
    super.key,
    required this.value,
    this.color,
    this.height = 6,
    this.ramp,
  });

  final double value;
  final Color? color;
  final double height;

  /// Colors laid along the whole track, start to end: the fill shows as
  /// much of them as it covers, so it warms as it grows.
  final List<Color>? ramp;

  @override
  State<GlowProgress> createState() => _GlowProgressState();
}

class _GlowProgressState extends State<GlowProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _grow;
  late final Animation<double> _way;
  double _from = 0;
  late double _to = _goal;
  Animation<double>? _arriving;
  var _begun = false;

  double get _goal => widget.value.isNaN ? 0 : widget.value.clamp(0.0, 1.0);

  /// How far along it's drawn now.
  double get _now => _from + (_to - _from) * _way.value;

  @override
  void initState() {
    super.initState();
    _grow = AnimationController(vsync: this, duration: AppMotion.slow);
    _way = CurvedAnimation(parent: _grow, curve: AppMotion.enter);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    // Coming into sight as the page is scrolled: it's there already. It grew
    // again each time it went by.
    if (Scrollable.maybeOf(context)?.position.isScrollingNotifier.value ??
        false) {
      _grow.value = 1;
      return;
    }
    // On its first frame a page coming in says it's there already (it's
    // measured in place, for what flies to it): asked once that's over.
    final page = ModalRoute.of(context)?.animation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Still on its way: grown meanwhile, nobody saw it.
      if (page != null && page.status == AnimationStatus.forward) {
        _arriving = page..addStatusListener(_arrived);
      } else {
        _start();
      }
    });
  }

  void _arrived(AnimationStatus status) {
    if (status == AnimationStatus.forward) return;
    _arriving?.removeStatusListener(_arrived);
    _arriving = null;
    _start();
  }

  void _start() {
    if (!BigMoves.on) {
      _grow.forward(from: 0);
      return;
    }
    unawaited(
      BigMoves.over().then((_) {
        if (mounted && _grow.isDismissed) _grow.forward(from: 0);
      }),
    );
  }

  @override
  void didUpdateWidget(GlowProgress old) {
    super.didUpdateWidget(old);
    if (_goal == _to) return;
    _from = _now;
    _to = _goal;
    // Not begun yet: it will grow to the new one.
    if (_grow.isDismissed) return;
    _grow.forward(from: 0);
  }

  @override
  void dispose() {
    _arriving?.removeStatusListener(_arrived);
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Bar(
    state: this,
    to: _to,
    height: widget.height,
    color: widget.color ?? AmbientPalette.of(context).accent,
    ramp: widget.ramp,
  );
}

class _Bar extends LeafRenderObjectWidget {
  const _Bar({
    required this.state,
    required this.to,
    required this.height,
    required this.color,
    required this.ramp,
  });

  final _GlowProgressState state;
  final double to, height;
  final Color color;
  final List<Color>? ramp;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBar(state).._look = this;

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderBar).look = this;
}

class _RenderBar extends RenderBox {
  _RenderBar(this._state);

  final _GlowProgressState _state;

  late _Bar _look;
  set look(_Bar v) {
    final old = _look;
    _look = v;
    if (old.height != v.height) markNeedsLayout();
    if (old.color != v.color ||
        old.to != v.to ||
        !identical(old.ramp, v.ramp)) {
      markNeedsPaint();
    }
  }

  /// Growing: on a layer of its own, so only it is drawn again.
  bool _apart = false;

  @override
  bool get isRepaintBoundary => _apart;

  void _moved() {
    final growing = _state._grow.isAnimating;
    if (growing != _apart) {
      _apart = growing;
      markNeedsCompositingBitsUpdate();
    }
    markNeedsPaint();
  }

  void _turned(AnimationStatus _) => _moved();

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _state._grow
      ..addListener(_moved)
      ..addStatusListener(_turned);
    _apart = _state._grow.isAnimating;
  }

  @override
  void detach() {
    _state._grow
      ..removeListener(_moved)
      ..removeStatusListener(_turned);
    super.detach();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _look.height;
  @override
  double computeMaxIntrinsicHeight(double width) => _look.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    Size(constraints.hasBoundedWidth ? constraints.maxWidth : 0, _look.height),
  );

  @override
  void performLayout() => size = computeDryLayout(constraints);

  static const _pill = Radius.circular(AppRadius.pill);
  static const _track = Color(0x1AE4ECFF);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) return;
    final canvas = context.canvas;
    final track = offset & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(track, _pill),
      Paint()..color = _track,
    );
    final now = _state._now;
    final fill = offset & Size(size.width * now, size.height);
    if (fill.isEmpty) return;
    final ramp = _look.ramp;
    layGlow(
      canvas,
      fill,
      radius: AppRadius.pill,
      blur: 10,
      color: (ramp == null ? _look.color : _along(ramp, now)).withValues(
        alpha: 0.6,
      ),
      full: Size(size.width * _look.to, size.height),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(fill, _pill),
      Paint()
        ..shader = ramp == null
            ? ui.Gradient.linear(fill.centerLeft, fill.centerRight, [
                _look.color.withValues(alpha: 0.35),
                _look.color,
              ])
            // The ramp spans the track: its end sits past the fill's.
            : LinearGradient(colors: ramp).createShader(track),
    );
  }

  /// The ramp's color at [t] (0 to 1), evenly spaced.
  static Color _along(List<Color> ramp, double t) {
    if (ramp.length == 1) return ramp.first;
    final x = t.clamp(0.0, 1.0) * (ramp.length - 1);
    final k = x.floor().clamp(0, ramp.length - 2);
    return Color.lerp(ramp[k], ramp[k + 1], x - k)!;
  }
}

/// A bar with what it says at its end: the words take up to [most] of the
/// room, however big the letters are, and the bar the rest.
class LabeledProgress extends StatelessWidget {
  const LabeledProgress({
    super.key,
    required this.bar,
    required this.label,
    required this.style,
    this.gap = AppSpacing.md,
    this.most = 0.6,
  });

  final Widget bar;
  final String label;
  final TextStyle style;
  final double gap;
  final double most;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) => Row(
      children: [
        Expanded(child: bar),
        SizedBox(width: gap),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: room.maxWidth * most),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    ),
  );
}
