import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A short line (or an icon) that, when it changes, turns over letter by
/// letter: the old letters lift away, one after another from the start,
/// and the new ones rise into their place, lit warm as they land and
/// cooling to the line's own color. The icon turns as it swaps.
///
/// Drawn in one pass: each line is taken as a picture once, cut at its
/// letters, and every frame of the change is one atlas draw of them, from
/// buffers reused frame after frame. At rest it's the plain text.
class MorphLabel extends StatefulWidget {
  const MorphLabel.text(
    String this.text, {
    super.key,
    required this.style,
    this.glow = const Color(0xFFFFB547),
    this.delay = 0,
  }) : icon = null,
       iconSize = 0,
       iconColor = null;

  const MorphLabel.icon(
    IconData this.icon, {
    super.key,
    required this.iconSize,
    required Color this.iconColor,
    this.glow = const Color(0xFFFFB547),
    this.delay = 0,
  }) : text = null,
       style = null;

  final String? text;
  final TextStyle? style;
  final IconData? icon;
  final double iconSize;
  final Color? iconColor;

  /// The light the new letters land in, before they cool.
  final Color glow;

  /// Its share of the change spent waiting (0 to 1): a line after the
  /// icon starts a little later, as if passed along.
  final double delay;

  static const duration = Duration(milliseconds: 620);

  @override
  State<MorphLabel> createState() => _MorphLabelState();
}

class _MorphLabelState extends State<MorphLabel>
    with SingleTickerProviderStateMixin {
  late final _change = AnimationController(
    vsync: this,
    duration: MorphLabel.duration,
  )..addStatusListener(_settled);

  /// The phone's text size, for a line of words (an icon keeps its own).
  /// Held short of the largest ones: it stands in one line, in a field.
  TextScaler _scaler = TextScaler.noScaling;
  late TextPainter _now = _paint(widget);
  _Turn? _turn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    if (scaler == _scaler) return;
    final before = _now;
    _scaler = scaler;
    _now = _paint(widget);
    before.dispose();
  }

  /// [w]'s line, in [color] instead of its own (white: to be cut into
  /// letters, each then given its color).
  TextPainter _paint(MorphLabel w, {Color? color}) {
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
      textScaler: icon == null ? _scaler : TextScaler.noScaling,
      maxLines: 1,
    )..layout();
  }

  static Color _colorOf(MorphLabel w) =>
      w.iconColor ?? w.style?.color ?? const Color(0xFFFFFFFF);

  bool _same(MorphLabel a, MorphLabel b) =>
      a.text == b.text &&
      a.icon == b.icon &&
      a.style == b.style &&
      a.iconColor == b.iconColor &&
      a.iconSize == b.iconSize;

  @override
  void didUpdateWidget(MorphLabel old) {
    super.didUpdateWidget(old);
    if (_same(old, widget)) return;
    final before = _now;
    _now = _paint(widget);
    before.dispose();
    _turn?.dispose();
    _turn = null;
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled;
    if (still) {
      _change.value = 1;
      return;
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    const white = Color(0xFFFFFFFF);
    final from = _paint(old, color: white), to = _paint(widget, color: white);
    final icon = widget.icon != null;
    _turn = _Turn(
      _Letters(from, _colorOf(old), dpr, leaving: true, whole: icon),
      _Letters(to, _colorOf(widget), dpr, leaving: false, whole: icon),
      widget.glow,
      widget.delay,
    );
    from.dispose();
    to.dispose();
    _change.forward(from: 0);
  }

  void _settled(AnimationStatus s) {
    if (s != AnimationStatus.completed) return;
    setState(() {
      _turn?.dispose();
      _turn = null;
    });
  }

  @override
  void dispose() {
    _change.dispose();
    _turn?.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.text,
    child: CustomPaint(
      size: _now.size,
      painter: _MorphPainter(_now, _turn, _change),
    ),
  );
}

/// The old line going and the new one coming.
class _Turn {
  _Turn(this._gone, this._come, this._glow, this._delay);

  final _Letters _gone;
  final _Letters _come;
  final Color _glow;
  final double _delay;

  void paint(Canvas canvas, double t) {
    final at = ((t - _delay) / (1 - _delay)).clamp(0.0, 1.0);
    _gone.paint(canvas, at, _glow);
    _come.paint(canvas, at, _glow);
  }

  void dispose() {
    _gone.dispose();
    _come.dispose();
  }
}

/// A line as a picture, cut at its letters (or kept whole: an icon), and
/// where each letter is at a moment of the change.
class _Letters {
  _Letters(
    TextPainter line,
    this.color,
    this.dpr, {
    required this.leaving,
    required bool whole,
  }) : _height = line.height,
       _whole = whole {
    final w = (line.width * dpr).ceil().clamp(1, 4096);
    final h = (line.height * dpr).ceil().clamp(1, 4096);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(dpr);
    line.paint(canvas, Offset.zero);
    final picture = recorder.endRecording();
    image = picture.toImageSync(w, h);
    picture.dispose();

    // Each letter's column, the line's full height (accents and tails
    // in); spaces left out, they've nothing to move.
    final cells = <(double, double)>[];
    if (whole) {
      cells.add((0, line.width));
    } else {
      final text = line.text!.toPlainText();
      for (var i = 0; i < text.length; i++) {
        final unit = text.codeUnitAt(i);
        // The second half of a pair travels with the first.
        if (unit >= 0xDC00 && unit <= 0xDFFF) continue;
        final end = unit >= 0xD800 && unit <= 0xDBFF ? i + 2 : i + 1;
        if (text.substring(i, math.min(end, text.length)).trim().isEmpty) {
          continue;
        }
        final boxes = line.getBoxesForSelection(
          TextSelection(baseOffset: i, extentOffset: end),
        );
        if (boxes.isEmpty) continue;
        final left = boxes.map((b) => b.left).reduce(math.min);
        final right = boxes.map((b) => b.right).reduce(math.max);
        if (right > left) cells.add((left, right));
      }
      if (cells.isEmpty) cells.add((0, line.width));
    }
    n = cells.length;
    rects = Float32List(n * 4);
    transforms = Float32List(n * 4);
    colors = Int32List(n);
    _cx = Float32List(n);
    _half = Float32List(n);
    _start = Float32List(n);
    final across = line.width <= 0 ? 1.0 : line.width;
    for (var i = 0; i < n; i++) {
      // A pixel of slack each side: a letter's edge isn't cut off.
      final (l, r) = cells[i];
      final x0 = ((l * dpr).floorToDouble() - 1).clamp(0.0, w.toDouble());
      final x1 = ((r * dpr).ceilToDouble() + 1).clamp(0.0, w.toDouble());
      rects
        ..[i * 4] = x0
        ..[i * 4 + 1] = 0
        ..[i * 4 + 2] = x1
        ..[i * 4 + 3] = h.toDouble();
      _cx[i] = (x0 + x1) / 2 / dpr;
      _half[i] = (x1 - x0) / 2;
      // By where it stands on the line, so short letters and wide ones
      // keep one even pace.
      final along = whole ? 0.0 : (l + r) / 2 / across;
      _start[i] = leaving ? along * 0.30 : 0.18 + along * 0.34;
    }
    _halfHeight = h / 2;
  }

  /// The line's own color (it's drawn white, each letter tinted).
  final Color color;
  final double dpr;
  final bool leaving;
  final bool _whole;
  final double _height;
  late final ui.Image image;
  late final int n;
  late final Float32List rects;
  late final Float32List transforms;
  late final Int32List colors;
  late final Float32List _cx, _half, _start;
  late final double _halfHeight;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  /// How long one letter takes, as a share of the change.
  double get _span => leaving ? 0.24 : 0.48;

  static double _outCubic(double p) => 1 - math.pow(1 - p, 3).toDouble();

  /// Past its place a hair, and back: a landing, not a stop.
  static double _outBack(double p) {
    const c1 = 1.4, c3 = c1 + 1;
    final q = p - 1;
    return 1 + c3 * q * q * q + c1 * q * q;
  }

  void paint(Canvas canvas, double t, Color glow) {
    var any = false;
    final inv = 1 / dpr;
    final cy = _height / 2;
    for (var i = 0; i < n; i++) {
      final p = ((t - _start[i]) / _span).clamp(0.0, 1.0);
      final double dy, alpha, scale, angle, warm;
      if (leaving) {
        // Lifts and thins away, quicker as it goes.
        final e = p * p;
        dy = -_height * 0.55 * e;
        alpha = math.pow(1 - p, 1.5).toDouble();
        scale = 1 - 0.12 * e;
        angle = _whole ? -0.6 * e : 0;
        warm = math.min(1, p * 1.8) * 0.6;
      } else {
        // Rises from below into its place, landing just past it.
        final q = _outBack(p);
        dy = _height * 0.6 * (1 - q);
        alpha = math.min(1, p * 2.4);
        scale = 0.86 + 0.14 * _outCubic(p);
        angle = _whole ? 0.6 * (1 - q) : 0;
        // Lit as it lands, cooling to the line's color.
        warm = math.pow(1 - p, 1.6).toDouble();
      }
      if (alpha <= 0.003) {
        // Unseen, but left where it is and barely there.
        colors[i] = 0;
        transforms
          ..[i * 4] = 1e-3
          ..[i * 4 + 1] = 0
          ..[i * 4 + 2] = _cx[i]
          ..[i * 4 + 3] = cy;
        continue;
      }
      any = true;
      final s = scale * inv;
      final cos = math.cos(angle) * s, sin = math.sin(angle) * s;
      final x = _cx[i], y = cy + dy;
      // RSTransform about the letter's own center.
      transforms
        ..[i * 4] = cos
        ..[i * 4 + 1] = sin
        ..[i * 4 + 2] = x - cos * _half[i] + sin * _halfHeight
        ..[i * 4 + 3] = y - sin * _half[i] - cos * _halfHeight;
      // Brighter than the line while lit: a faint hint glows as it lands.
      final a = (alpha * (color.a + (1 - color.a) * warm) * 255).round().clamp(
        0,
        255,
      );
      final r = ((color.r + (glow.r - color.r) * warm) * 255).round();
      final g = ((color.g + (glow.g - color.g) * warm) * 255).round();
      final b = ((color.b + (glow.b - color.b) * warm) * 255).round();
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

class _MorphPainter extends CustomPainter {
  _MorphPainter(this.now, this.turn, this.t) : super(repaint: t);

  final TextPainter now;
  final _Turn? turn;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = turn;
    if (s == null) {
      now.paint(canvas, Offset.zero);
    } else {
      s.paint(canvas, t.value);
    }
  }

  @override
  bool shouldRepaint(_MorphPainter old) => old.now != now || old.turn != turn;
}
