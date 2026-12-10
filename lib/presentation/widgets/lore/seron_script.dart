import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';

/// The writing of the Seron: the letters the sparks are written in, and
/// the true name of those Asobi calls Usurpadores. Never a mouth's
/// language, so nothing here can be read: each sign is drawn stroke by
/// stroke on a thread of light that runs through its middle, its strokes
/// ending in small stars, like a constellation that learned to write.
///
/// The signs share one small vocabulary (spines, eyes, hooks, crescents,
/// forks, waves, and the marks above and below the thread), so a line of
/// them looks like a real writing, never like scribbles, and like none
/// from Asobi.
abstract final class SeronScript {
  /// The true name, in signs: three words, each on its own thread.
  static const trueName = <List<_Sign>>[
    [_Sign.hook, _Sign.crescent, _Sign.eye],
    [_Sign.gate, _Sign.spiral, _Sign.fork, _Sign.wave],
    [_Sign.eye, _Sign.hook],
  ];
}

/// One sign of the writing.
enum _Sign { hook, eye, fork, crescent, wave, gate, spiral }

/// What a sign carries off the thread (its "accents").
extension on _Sign {
  bool get ringed => this == _Sign.crescent || this == _Sign.wave;
  bool get ticked => this == _Sign.gate || this == _Sign.fork;
}

/// The true name of the Usurpadores, written in the Seron's own letters:
/// [height] tall, in [color] with a little of its light around it.
class SeronName extends StatelessWidget {
  const SeronName({super.key, this.height = 40, this.color = AppColors.seron});

  final double height;
  final Color color;

  /// How wide each sign and each gap between words is, in heights.
  static const _sign = 0.62;
  static const _gap = 0.34;

  static double widthFor(double height) {
    const words = SeronScript.trueName;
    final signs = words.fold(0, (n, w) => n + w.length);
    return height * (signs * _sign + (words.length - 1) * _gap);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l.seronTrueName,
    excludeSemantics: true,
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size(widthFor(height), height),
        painter: _SeronNamePainter(color),
      ),
    ),
  );
}

class _SeronNamePainter extends CustomPainter {
  _SeronNamePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = h * 0.06;
    Paint pen(double width, double alpha, {double blur = 0}) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: alpha)
      ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;

    final strokes = Path();
    final threads = Path();
    final stars = <Offset>[];
    final dots = <Offset>[];
    var x = 0.0;
    for (final word in SeronScript.trueName) {
      final from = x;
      for (final s in word) {
        _draw(s, strokes, stars, dots, Offset(x, 0), h);
        x += h * SeronName._sign;
      }
      // The thread of light the word is strung on, through its middle,
      // a little past its first and last sign.
      threads
        ..moveTo(from - h * 0.02, h * 0.5)
        ..lineTo(x + h * 0.02, h * 0.5);
      x += h * SeronName._gap;
    }
    canvas
      ..drawPath(threads, pen(w * 0.45, 0.45))
      ..drawPath(strokes, pen(w * 2.6, 0.28, blur: w * 1.6))
      ..drawPath(strokes, pen(w, 1));
    final star = pen(w * 0.8, 1);
    final fill = Paint()..color = color;
    final core = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.85);
    for (final s in stars) {
      canvas
        ..drawCircle(
          s,
          w * 1.3,
          Paint()..color = const Color(0xFF000000).withValues(alpha: 0.35),
        )
        ..drawCircle(s, w * 1.3, star)
        ..drawCircle(s, w * 0.45, core);
    }
    for (final d in dots) {
      canvas.drawCircle(d, w * 0.85, fill);
    }
  }

  /// [s] into [p] (strokes), [stars] (where strokes end in a star) and
  /// [dots], its box at [o], [h] tall.
  void _draw(
    _Sign s,
    Path p,
    List<Offset> stars,
    List<Offset> dots,
    Offset o,
    double h,
  ) {
    Offset at(double x, double y) => o + Offset(x * h, y * h);
    void line(double x1, double y1, double x2, double y2) => p
      ..moveTo(at(x1, y1).dx, at(x1, y1).dy)
      ..lineTo(at(x2, y2).dx, at(x2, y2).dy);
    void arc(double cx, double cy, double r, double start, double sweep) =>
        p.addArc(
          Rect.fromCircle(center: at(cx, cy), radius: r * h),
          start,
          sweep,
        );
    const pi = math.pi;
    const mid = 0.31;
    switch (s) {
      case _Sign.hook:
        // A spine with its top curled over, a star at its foot.
        line(mid, 0.3, mid, 0.84);
        arc(mid + 0.12, 0.3, 0.12, pi, pi);
        stars.add(at(mid, 0.84));
      case _Sign.eye:
        // An eye on the thread, a short spine through it above and below.
        arc(mid, 0.5, 0.15, 0, 2 * pi);
        line(mid, 0.14, mid, 0.35);
        line(mid, 0.65, mid, 0.8);
        dots.add(at(mid, 0.5));
        stars.add(at(mid, 0.14));
      case _Sign.fork:
        // Three rays from a point on the thread.
        line(mid, 0.5, mid - 0.17, 0.16);
        line(mid, 0.5, mid + 0.17, 0.16);
        line(mid, 0.5, mid, 0.84);
        stars.add(at(mid - 0.17, 0.16));
        stars.add(at(mid + 0.17, 0.16));
      case _Sign.crescent:
        // A crescent open to the left, a dot inside it.
        arc(mid, 0.5, 0.22, -pi * 0.72, pi * 1.44);
        dots.add(at(mid - 0.04, 0.5));
      case _Sign.wave:
        // Crossing the thread twice, ending in stars.
        arc(mid - 0.09, 0.5, 0.09, pi, pi);
        arc(mid + 0.09, 0.5, 0.09, pi, -pi);
        stars.add(at(mid - 0.18, 0.5));
        stars.add(at(mid + 0.18, 0.5));
      case _Sign.gate:
        // Two arcs turned away from each other, a dot between.
        arc(mid - 0.2, 0.5, 0.2, -pi * 0.38, pi * 0.76);
        arc(mid + 0.2, 0.5, 0.2, pi * 0.62, pi * 0.76);
        dots.add(at(mid, 0.5));
      case _Sign.spiral:
        // Winding in to a star, from a stroke that drops off the thread.
        arc(mid, 0.5, 0.2, -pi / 2, pi * 1.6);
        arc(mid, 0.5, 0.09, pi * 1.1, pi * 1.3);
        line(mid, 0.3, mid, 0.14);
        stars.add(at(mid, 0.14));
    }
    // Off the thread: a ring above, a tick below.
    if (s.ringed) arc(mid, 0.08, 0.045, 0, 2 * pi);
    if (s.ticked) line(mid - 0.05, 0.9, mid + 0.05, 0.98);
  }

  @override
  bool shouldRepaint(_SeronNamePainter old) => old.color != color;
}
