import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class _Side {
  _Side(TextPainter line, this.color, this.dpr, {required this.leaving})
    : width = line.width,
      height = line.height {
    final w = (line.width * dpr).ceil().clamp(1, 4096);
    final h = (line.height * dpr).ceil().clamp(1, 4096);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(dpr);
    line.paint(canvas, Offset.zero);
    final picture = recorder.endRecording();
    image = picture.toImageSync(w, h);
    picture.dispose();
    _cut(w, h);
  }

  /// A picture already taken ([image], [dpr] pixels a point), [width] by
  /// [height] points, in its own colors.
  _Side.picture(
    this.image,
    this.width,
    this.height,
    this.dpr, {
    required this.leaving,
  }) : color = const Color(0xFFFFFFFF) {
    _cut(image.width, image.height);
  }

  void _cut(int w, int h) {
    // Specks about two points wide, in image pixels.
    final cell = (2.6 * dpr).roundToDouble().clamp(2.0, 14.0);
    final cols = (w / cell).ceil();
    final rows = (h / cell).ceil();
    n = cols * rows;
    rects = Float32List(n * 4);
    transforms = Float32List(n * 4);
    colors = Int32List(n);
    _x = Float32List(n);
    _y = Float32List(n);
    _start = Float32List(n);
    _dx = Float32List(n);
    _dy = Float32List(n);
    _spin = Float32List(n);
    final random = math.Random(w * 31 + h);
    _half = cell / 2;
    var i = 0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final x = c * cell, y = r * cell;
        rects
          ..[i * 4] = x
          ..[i * 4 + 1] = y
          ..[i * 4 + 2] = math.min(x + cell, w.toDouble())
          ..[i * 4 + 3] = math.min(y + cell, h.toDouble());
        // Centers, in points.
        _x[i] = (x + _half) / dpr;
        _y[i] = (y + _half) / dpr;
        final across = cols == 1 ? 0.0 : c / (cols - 1);
        final jitter = random.nextDouble();
        if (leaving) {
          // Goes from left to right, a little ragged; drifts up and on,
          // as in a warm wind.
          _start[i] = across * 0.36 + jitter * 0.08;
          _dx[i] = 10 + random.nextDouble() * 34;
          _dy[i] = -(8 + random.nextDouble() * 28);
        } else {
          // Gathers behind the wind, each place just as the old line has
          // left it: from a little below and behind.
          _start[i] = 0.32 + across * 0.36 + jitter * 0.04;
          _dx[i] = -(6 + random.nextDouble() * 22);
          _dy[i] = 6 + random.nextDouble() * 16;
        }
        _spin[i] = (random.nextDouble() - 0.5) * 1.6;
        i++;
      }
    }
  }

  /// The line's own color (it's drawn white, each speck tinted).
  final Color color;
  final double dpr;
  final bool leaving;
  final double width;
  final double height;
  late final ui.Image image;
  late final int n;
  late final Float32List rects;
  late final Float32List transforms;
  late final Int32List colors;
  late final Float32List _x, _y, _start, _dx, _dy, _spin;
  late final double _half;

  static final _paint = Paint()..filterQuality = FilterQuality.low;

  /// How long one speck takes, as a share of the change: a speck gathers
  /// a little quicker than one comes apart, so the last is in at the end.
  double get _span => leaving ? 0.3 : 0.28;

  void paint(Canvas canvas, double t, Color dust) {
    var any = false;
    final inv = 1 / dpr;
    for (var i = 0; i < n; i++) {
      final p = ((t - _start[i]) / _span).clamp(0.0, 1.0);
      // Leaving: whole until its turn, then away. Coming: unseen until its
      // turn, then in.
      final double away, alpha, scale, warm;
      if (leaving) {
        away = p * p;
        alpha = math.pow(1 - p, 1.4).toDouble();
        scale = 1 - 0.55 * p;
        warm = math.min(1, p * 2.2);
      } else {
        final q = 1 - math.pow(1 - p, 3).toDouble();
        away = 1 - q;
        alpha = q;
        scale = 0.45 + 0.55 * q;
        warm = 1 - q;
      }
      if (alpha <= 0.003) {
        // Unseen, but left where it is and barely there: a speck sent far
        // away, or squashed to nothing, can drop the whole draw.
        colors[i] = 0;
        transforms
          ..[i * 4] = 1e-3
          ..[i * 4 + 1] = 0
          ..[i * 4 + 2] = _x[i]
          ..[i * 4 + 3] = _y[i];
        continue;
      }
      any = true;
      final angle = _spin[i] * away;
      final s = scale * inv;
      final cos = math.cos(angle) * s, sin = math.sin(angle) * s;
      final cx = _x[i] + _dx[i] * away;
      final cy = _y[i] + _dy[i] * away;
      // RSTransform about the speck's own center.
      transforms
        ..[i * 4] = cos
        ..[i * 4 + 1] = sin
        ..[i * 4 + 2] = cx - cos * _half + sin * _half
        ..[i * 4 + 3] = cy - sin * _half - cos * _half;
      // The speck is white: its color is the line's, glowing toward the
      // embers' as it comes loose (or as it lands), brighter than the
      // line ever is.
      final a = (alpha * color.a * 255 + warm * alpha * (1 - color.a) * 255)
          .round()
          .clamp(0, 255);
      final r = ((color.r + (dust.r - color.r) * warm) * 255).round();
      final g = ((color.g + (dust.g - color.g) * warm) * 255).round();
      final b = ((color.b + (dust.b - color.b) * warm) * 255).round();
      colors[i] = a << 24 | r << 16 | g << 8 | b;
    }
    if (!any) return;
    canvas.drawRawAtlas(
      image,
      transforms,
      rects,
      colors,
      BlendMode.modulate,
      null,
      _paint,
    );
  }

  void dispose() => image.dispose();
}

/// [child] as it is, until [away]: then it comes apart into dust, as the
/// search field's words do, where it stands (nothing laid out moves), and
/// [onGone] is called once the last speck is gone. With animations off it
/// is gone at once.
class DustAway extends StatefulWidget {
  const DustAway({
    super.key,
    required this.away,
    required this.child,
    this.onGone,
    this.dust = const Color(0xFFFFB547),
    this.duration = const Duration(milliseconds: 700),
  });

  final bool away;
  final Widget child;
  final VoidCallback? onGone;
  final Color dust;
  final Duration duration;

  @override
  State<DustAway> createState() => _DustAwayState();
}

class _DustAwayState extends State<DustAway>
    with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final _t = AnimationController(vsync: this, duration: widget.duration)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _gone();
    });
  _Side? _side;
  var _done = false;

  @override
  void initState() {
    super.initState();
    if (widget.away) WidgetsBinding.instance.addPostFrameCallback((_) => _go());
  }

  @override
  void didUpdateWidget(DustAway old) {
    super.didUpdateWidget(old);
    if (widget.away && !old.away) _go();
  }

  void _go() {
    if (!mounted || _side != null || _done) return;
    final box = _boundary.currentContext?.findRenderObject();
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled;
    if (still || box is! RenderRepaintBoundary || !box.hasSize) {
      return _gone();
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    try {
      final image = box.toImageSync(pixelRatio: dpr);
      setState(() {
        _side = _Side.picture(
          image,
          box.size.width,
          box.size.height,
          dpr,
          leaving: true,
        );
      });
      _t.forward(from: 0);
    } on Object {
      _gone();
    }
  }

  void _gone() {
    if (_done) return;
    _done = true;
    widget.onGone?.call();
  }

  @override
  void dispose() {
    _t.dispose();
    _side?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final side = _side;
    final body = RepaintBoundary(key: _boundary, child: widget.child);
    if (side == null && !_done) return body;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Its place kept, unseen and untouchable, while the dust goes.
        IgnorePointer(child: Opacity(opacity: 0, child: body)),
        if (side != null)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _AwayPainter(side, _t, widget.dust)),
            ),
          ),
      ],
    );
  }
}

class _AwayPainter extends CustomPainter {
  _AwayPainter(this.side, this.t, this.dust) : super(repaint: t);

  final _Side side;
  final Animation<double> t;
  final Color dust;

  @override
  void paint(Canvas canvas, Size size) =>
      // Its whole span within the change: the last speck out at the end.
      side.paint(canvas, t.value / 0.74, dust);

  @override
  bool shouldRepaint(_AwayPainter old) => old.side != side;
}
