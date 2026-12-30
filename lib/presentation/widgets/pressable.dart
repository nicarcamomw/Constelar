import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/ambient_palette.dart';

/// How anything you can press answers the finger, the same all over the
/// app:
///
/// - the moment the finger lands (not a beat later, as a tap's own "down"
///   does inside a list) it sinks, the smaller the thing the deeper;
/// - a light blooms out of the very spot that was touched, in the
///   ambiente's color;
/// - let go and it springs back, overshooting a little, like something
///   with a bit of give;
/// - a soft click under the finger when the tap counts.
///
/// A finger that moves on (a scroll starting) lets go at once, without the
/// tap. All of it is two small animations and one painter, repainted only
/// while they run, and apart from what's around: a scroll starts with a
/// finger on some row, and answering it redraws that row, not the card it's
/// in. With reduced motion only the tap and the click remain.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = 16,
    this.color,
    this.onLongPress,
    this.onLongPressAt,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// A long press, with where on the screen it happened.
  final ValueChanged<Offset>? onLongPressAt;

  /// The corner radius of what it wraps, so the light stays inside it.
  final double radius;

  /// The light's color; the ambiente's accent if not given.
  final Color? color;

  /// A soft click when the tap counts.
  final bool haptic;

  @override
  State<Pressable> createState() => PressableState();
}

class PressableState extends State<Pressable> with TickerProviderStateMixin {
  // 0 at rest, 1 pressed; past 0 on the way back is the overshoot.
  late final _press = AnimationController.unbounded(vsync: this);
  late final _bloom = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );

  /// How far it is pressed in: 0 at rest, 1 all the way.
  @visibleForTesting
  double get press => _press.value;

  Offset _at = Offset.zero;
  Offset _start = Offset.zero;
  bool _held = false;

  // Down: quick and firm. Up: a little bouncy.
  static const _sink = SpringDescription(mass: 1, stiffness: 1400, damping: 70);
  static const _rise = SpringDescription(mass: 1, stiffness: 520, damping: 17);

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _spring(SpringDescription s, double to) {
    _press.animateWith(SpringSimulation(s, _press.value, to, _press.velocity));
  }

  void _down(PointerDownEvent e) {
    if (widget.onTap == null &&
        widget.onLongPress == null &&
        widget.onLongPressAt == null) {
      return;
    }
    _held = true;
    _at = _start = e.localPosition;
    if (_still) return;
    _spring(_sink, 1);
    _bloom.forward(from: 0);
  }

  void _letGo() {
    if (!_held) return;
    _held = false;
    // What it opened may have taken it away under the finger (holding Inicio
    // swaps the whole bar to the other world): the release finds it gone.
    if (!mounted || _still) return;
    // Even a quick tap sinks far enough to be seen before it rises.
    if (_press.value < 0.55) _press.value = 0.55;
    _spring(_rise, 0);
  }

  void _move(PointerMoveEvent e) {
    if (_held && (e.localPosition - _start).distance > 14) _letGo();
  }

  void _tap() {
    if (widget.haptic) HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _press.dispose();
    _bloom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AmbientPalette.of(context).accent;
    // Its whole box answers, padding and gaps included.
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: (_) => _letGo(),
      onPointerCancel: (_) => _letGo(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap == null ? null : _tap,
        onLongPress: widget.onLongPress,
        onLongPressStart: widget.onLongPressAt == null
            ? null
            : (d) => widget.onLongPressAt!(d.globalPosition),
        child: _Sink(
          press: _press,
          bloom: _bloom,
          child: CustomPaint(
            foregroundPainter: _Bloom(
              _bloom,
              _press,
              () => _at,
              widget.radius,
              color,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Sinks its child toward its center as [press] goes to 1: about 5 px in
/// from each side, never more than a tenth. Only repaints; nothing is
/// rebuilt or laid out again while it moves.
class _Sink extends SingleChildRenderObjectWidget {
  const _Sink({required this.press, required this.bloom, super.child});

  final AnimationController press, bloom;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSink(press, bloom);
}

class _RenderSink extends RenderProxyBox {
  /// Both are its Pressable's for as long as it lives.
  _RenderSink(this._press, this._bloom);

  final AnimationController _press, _bloom;

  /// Answering the finger: on a layer of its own until it's at rest again.
  /// Only then: one for each thing that can be pressed, always, would
  /// weigh on every frame.
  var _apart = false;

  @override
  bool get isRepaintBoundary => _apart;

  /// Too little to be seen: the spring stops a hair from its rest.
  static const _rest = 0.004;

  void _moved() {
    markNeedsPaint();
    _sync();
  }

  void _status(AnimationStatus _) => _sync();

  void _sync() {
    final apart =
        _press.isAnimating || _bloom.isAnimating || _press.value.abs() > _rest;
    if (apart == _apart) return;
    _apart = apart;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _press
      ..addListener(_moved)
      ..addStatusListener(_status);
    _bloom.addStatusListener(_status);
  }

  @override
  void detach() {
    _press
      ..removeListener(_moved)
      ..removeStatusListener(_status);
    _bloom.removeStatusListener(_status);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final v = _press.value;
    if (v.abs() <= _rest || child == null) return super.paint(context, offset);
    final depth = (10 / math.max(size.shortestSide, 1)).clamp(0.025, 0.1);
    final s = 1 - depth * v;
    final c = size.center(Offset.zero);
    final m = Matrix4.diagonal3Values(s, s, 1)
      ..setTranslationRaw(c.dx * (1 - s), c.dy * (1 - s), 0);
    context.pushTransform(needsCompositing, offset, m, super.paint);
  }
}

/// The light out of the touched spot, and a faint sheen while held.
class _Bloom extends CustomPainter {
  _Bloom(this.bloom, this.press, this.at, this.radius, this.color)
    : super(repaint: Listenable.merge([bloom, press]));

  final Animation<double> bloom;
  final Animation<double> press;
  final Offset Function() at;
  final double radius;
  final Color color;

  static final _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final b = bloom.value;
    final p = press.value.clamp(0.0, 1.0);
    final running = bloom.isAnimating || b > 0 && b < 1;
    if (!running && p == 0) return;
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas
      ..save()
      ..clipRRect(shape);
    if (p > 0) {
      canvas.drawRRect(
        shape,
        _paint
          ..shader = null
          ..color = color.withValues(alpha: 0.07 * p),
      );
    }
    if (running) {
      final o = at();
      final reach = [
        Offset.zero,
        Offset(size.width, 0),
        Offset(0, size.height),
        Offset(size.width, size.height),
      ].map((c) => (c - o).distance).reduce(math.max);
      final grow = Curves.easeOutCubic.transform(b);
      final r = math.max(1.0, reach * (0.25 + 0.85 * grow));
      final fade = math.pow(1 - b, 1.4).toDouble();
      canvas.drawCircle(
        o,
        r,
        _paint
          ..color = const Color(0xFFFFFFFF)
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.30 * fade),
              color.withValues(alpha: 0.14 * fade),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.6, 1],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Bloom old) => old.radius != radius || old.color != color;
}
