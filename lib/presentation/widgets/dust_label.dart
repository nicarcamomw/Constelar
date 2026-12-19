import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// A short line (or an icon) that, when it changes, comes apart into warm
/// dust from left to right, and the new one gathers out of dust in its
/// place: the search field's hint and icon as the kind of result changes.
///
/// Drawn in one pass: each line is taken as a picture once, cut into
/// specks, and every frame of the change is one atlas draw of them, from
/// buffers reused frame after frame. At rest it's the plain text.
class DustLabel extends StatefulWidget {
  const DustLabel.text(
    String this.text, {
    super.key,
    required this.style,
    this.dust = const Color(0xFFFFB547),
    this.delay = 0,
  }) : icon = null,
       iconSize = 0,
       iconColor = null;

  const DustLabel.icon(
    IconData this.icon, {
    super.key,
    required this.iconSize,
    required Color this.iconColor,
    this.dust = const Color(0xFFFFB547),
    this.delay = 0,
  }) : text = null,
       style = null;

  final String? text;
  final TextStyle? style;
  final IconData? icon;
  final double iconSize;
  final Color? iconColor;

  /// The embers' color as it comes apart and gathers.
  final Color dust;

  /// Its share of the change spent waiting (0 to 1): a line after the
  /// icon starts a little later, as if the same wind moved on.
  final double delay;

  @override
  State<DustLabel> createState() => _DustLabelState();
}

class _DustLabelState extends State<DustLabel>
    with SingleTickerProviderStateMixin {
  late final _change = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..addStatusListener(_settled);

  late TextPainter _now = _paint(widget);
  _Specks? _specks;

  /// [w]'s line, in [color] instead of its own (white: to be cut into
  /// specks, each then given its color).
  TextPainter _paint(DustLabel w, {Color? color}) {
    final icon = w.icon;
    final span = icon != null
        ? TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              inherit: false,
              fontSize: w.iconSize,
              height: 1,
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              color: color ?? w.iconColor,
            ),
          )
        : TextSpan(
            text: w.text,
            style: color == null ? w.style : w.style?.copyWith(color: color),
          );
    return TextPainter(
      text: span,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
  }

  static Color _colorOf(DustLabel w) =>
      w.iconColor ?? w.style?.color ?? const Color(0xFFFFFFFF);

  bool _same(DustLabel a, DustLabel b) =>
      a.text == b.text &&
      a.icon == b.icon &&
      a.style == b.style &&
      a.iconColor == b.iconColor &&
      a.iconSize == b.iconSize;

  @override
  void didUpdateWidget(DustLabel old) {
    super.didUpdateWidget(old);
    if (_same(old, widget)) return;
    final before = _now;
    _now = _paint(widget);
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    _specks?.dispose();
    _specks = null;
    if (still) {
      before.dispose();
      _change.value = 1;
      return;
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    before.dispose();
    const white = Color(0xFFFFFFFF);
    final from = _paint(old, color: white), to = _paint(widget, color: white);
    _specks = _Specks(
      from,
      _colorOf(old),
      to,
      _colorOf(widget),
      dpr,
      widget.dust,
      widget.delay,
    );
    from.dispose();
    to.dispose();
    _change.forward(from: 0);
  }

  void _settled(AnimationStatus s) {
    if (s != AnimationStatus.completed) return;
    setState(() {
      _specks?.dispose();
      _specks = null;
    });
  }

  @override
  void dispose() {
    _change.dispose();
    _specks?.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.text,
    child: CustomPaint(
      size: _now.size,
      painter: _DustPainter(_now, _specks, _change),
    ),
  );
}

/// The two lines as pictures, cut into specks, and where each speck is.
class _Specks {
  _Specks(
    TextPainter from,
    Color fromColor,
    TextPainter to,
    Color toColor,
    this.dpr,
    Color dust,
    this.delay,
  ) : _gone = _Side(from, fromColor, dpr, leaving: true),
      _come = _Side(to, toColor, dpr, leaving: false),
      _dust = dust;

  final double dpr;
  final double delay;
  final Color _dust;
  final _Side _gone;
  final _Side _come;

  void paint(Canvas canvas, double t) {
    final at = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
    _gone.paint(canvas, at, _dust);
    _come.paint(canvas, at, _dust);
  }

  void dispose() {
    _gone.dispose();
    _come.dispose();
  }
}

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

class _DustPainter extends CustomPainter {
  _DustPainter(this.now, this.specks, this.t) : super(repaint: t);

  final TextPainter now;
  final _Specks? specks;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = specks;
    if (s == null) {
      now.paint(canvas, Offset.zero);
    } else {
      s.paint(canvas, t.value);
    }
  }

  @override
  bool shouldRepaint(_DustPainter old) =>
      old.now != now || old.specks != specks;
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
        !TickerMode.valuesOf(context).enabled;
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
