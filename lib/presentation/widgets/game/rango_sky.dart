import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/rango.dart';
import '../../../l10n/l10n.dart';
import 'camino_sky.dart' show caminoMoves, paintCaminoLanding, paintCaminoStar;

/// How it's been going, as a constellation: each change a star, the higher
/// the better it went. When another is told, the light goes on to it.
class RangoSky extends StatefulWidget {
  const RangoSky({
    super.key,
    required this.rango,
    required this.color,
    this.height = 150,
    this.most = 12,
  });

  final Rango rango;
  final Color color;
  final double height;

  /// Only the last ones: they'd be too close.
  final int most;

  @override
  State<RangoSky> createState() => _RangoSkyState();
}

class _RangoSkyState extends State<RangoSky>
    with SingleTickerProviderStateMixin {
  // The sheet it was told in leaves first.
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
    value: 1,
  );

  /// How it was before the last change, while it goes on to the new one.
  Rango? _from;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s.isCompleted && mounted) setState(() => _from = null);
    });
  }

  @override
  void didUpdateWidget(RangoSky old) {
    super.didUpdateWidget(old);
    final was = old.rango, now = widget.rango;
    if (was == now) return;
    final on =
        now.kind == was.kind &&
        now.scale == was.scale &&
        now.marks.length >= was.marks.length &&
        !now.here.sameAs(was.here);
    if (on && caminoMoves(context)) {
      _from = was;
      _c.forward(from: 0);
    } else {
      _from = null;
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return ExcludeSemantics(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: _RangoPainter(
            rango: widget.rango,
            from: _from,
            t: _c,
            color: widget.color,
            most: widget.most,
            l: context.l,
            scaler: scaler,
          ),
        ),
      ),
    );
  }
}

/// Where everything goes: the lines of the ranks (or the places) with
/// their names, and each star.
class _Chart {
  _Chart(
    Rango rango, {
    required int most,
    required Size size,
    required AppLocalizations l,
    required double Function(String) wide,
  }) : first = math.max(0, rango.marks.length - most) {
    final marks = rango.marks.sublist(first);
    final heights = [for (final m in marks) rango.height(m)];
    final seasons = rango.kind == RangoKind.temporada;
    final double low, high;
    if (seasons) {
      (low, high) = (0, 1);
      final middle = (rango.teams + 1) ~/ 2;
      for (final n in {1, if (rango.teams > 4) middle, rango.teams}) {
        rows.add((formatPlace(n), 1 - (n - 1) / (rango.teams - 1)));
      }
    } else {
      final names = rango.scale.names;
      var from = heights.reduce(math.min).floor();
      var to = heights.reduce(math.max).floor() + 1;
      // Never fewer than three lines, if it has that many ranks.
      if (to - from < 2 && from > 0) from--;
      if (to - from < 2) to++;
      // The highest rank has nothing over it, unless it has levels.
      final top = names.length - 1;
      if (to > top && heights.every((h) => h <= top)) {
        to = math.max(top, from + 1);
      }
      (low, high) = (from.toDouble(), to.toDouble());
      final step = ((to - from) / 4).ceil();
      for (var i = math.min(to, top); i >= from; i -= step) {
        rows.add((l.tierName(names[i]), i.toDouble()));
      }
    }
    label = rows
        .map((r) => wide(r.$1))
        .fold(0.0, math.max)
        .clamp(0, size.width * 0.32);
    left = label + 12;
    top = 24;
    bottom = size.height - (seasons ? 32 : 14);
    double y(double h) => top + (bottom - top) * (high - h) / (high - low);
    lines = [for (final r in rows) y(r.$2)];

    final room = size.width - left;
    if (seasons) {
      final each = room / marks.length;
      final whole = [for (final m in marks) l.rangoSeason(m.season)];
      names.addAll(
        whole.every((n) => wide(n) + 4 <= each)
            ? whole
            : [for (final m in marks) '${m.season}'],
      );
      stars = [
        for (final (i, h) in heights.indexed)
          Offset(left + each * (i + 0.5), y(h)),
      ];
    } else {
      final ends = size.width - 26, starts = left + 10;
      stars = [
        for (final (i, h) in heights.indexed)
          Offset(
            marks.length == 1
                ? (starts + ends) / 2
                : starts + (ends - starts) * i / (marks.length - 1),
            y(h),
          ),
      ];
    }
  }

  /// The number of the first star shown.
  final int first;
  final rows = <(String, double)>[];
  late final List<double> lines;
  final names = <String>[];
  late final double label, left, top, bottom;
  late final List<Offset> stars;
}

class _RangoPainter extends CustomPainter {
  _RangoPainter({
    required this.rango,
    required this.from,
    required this.t,
    required this.color,
    required this.most,
    required this.l,
    required this.scaler,
  }) : super(repaint: t);

  final Rango rango;
  final Rango? from;
  final Animation<double> t;
  final Color color;
  final int most;
  final AppLocalizations l;
  final TextScaler scaler;

  // Measured once for each size, not on every frame of the light.
  Size? _size;
  late _Chart _now;
  _Chart? _was;
  final _texts = <(String, Color, FontWeight), TextPainter>{};

  TextPainter _text(
    String s, [
    Color ink = AppColors.lunaFaint,
    FontWeight weight = FontWeight.w500,
  ]) => _texts.putIfAbsent(
    (s, ink, weight),
    () => TextPainter(
      text: TextSpan(
        text: s,
        style: AppFonts.ui(size: 11, weight: weight, color: ink),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: _size == null ? double.infinity : _size!.width * 0.45),
  );

  _Chart _chart(Rango r, Size size) =>
      _Chart(r, most: most, size: size, l: l, wide: (s) => _text(s).width);

  @override
  void paint(Canvas canvas, Size size) {
    if (_size != size) {
      _texts.clear();
      _size = size;
      _now = _chart(rango, size);
      _was = from == null ? null : _chart(from!, size);
    }
    final now = _now, was = _was;
    double part(double a, double b) =>
        ((t.value - a) / (b - a)).clamp(0.0, 1.0);
    final grows = was != null && rango.marks.length > from!.marks.length;
    // The ones there make room; the light goes; it lands.
    final moved = Curves.easeInOutCubic.transform(part(0.14, 0.38));
    final flown = !grows
        ? 1.0
        : Curves.easeInOutCubic.transform(part(0.32, 0.56));
    final landed = was == null ? 1.0 : part(grows ? 0.56 : 0.38, 1);

    final dot = Paint()..color = AppColors.luna.withValues(alpha: 0.28);
    for (final (i, y) in now.lines.indexed) {
      final said = _text(now.rows[i].$1)
        ..layout(maxWidth: math.max(1, now.label));
      said.paint(canvas, Offset(0, y - said.height / 2));
      for (var x = now.left; x < size.width; x += 7) {
        canvas.drawCircle(Offset(x, y), 0.7, dot);
      }
    }

    final count = now.stars.length;
    final stars = [
      for (final (i, to) in now.stars.indexed)
        switch (was) {
          null => to,
          final w when i + now.first >= w.first + w.stars.length => to,
          final w => Offset.lerp(
            w.stars[math.max(0, i + now.first - w.first)],
            to,
            moved,
          )!,
        },
    ];
    // Many stars: smaller, so they don't touch.
    final scale = count < 2
        ? 1.0
        : ((now.stars.last.dx - now.stars.first.dx) / (count - 1) / 18).clamp(
            0.35,
            1.0,
          );

    final glow = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..strokeWidth = 5 * scale
      ..strokeCap = StrokeCap.round;
    final line = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..strokeWidth = math.max(1, 1.5 * scale)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < count - 1; i++) {
      final a = stars[i], b = stars[i + 1];
      final whole = b - a, far = whole.distance;
      if (far < 16 * scale) continue;
      final gap = whole / far * 7 * scale;
      final start = a + gap;
      var end = b - gap;
      if (i == count - 2 && flown < 1) {
        if (flown == 0) continue;
        end = Offset.lerp(start, end, flown)!;
      }
      canvas
        ..drawLine(start, end, glow)
        ..drawLine(start, end, line);
    }

    final best = rango.best - now.first;
    for (final (i, star) in stars.indexed) {
      final here = i == count - 1;
      if (here && flown < 1) continue;
      paintCaminoStar(
        canvas,
        star,
        (here ? 6.4 : 3.4) * scale,
        color,
        glow: here ? 1 : 0.5,
      );
      if (i == best && !here) {
        final said = _text(l.rangoYourBest, AppColors.luna, FontWeight.w600);
        said.paint(
          canvas,
          Offset(
            (star.dx - said.width / 2).clamp(
              now.left,
              math.max(now.left, size.width - said.width),
            ),
            math.max(0, star.dy - 10 - said.height),
          ),
        );
      }
    }
    for (final (i, name) in now.names.indexed) {
      final here = i == count - 1;
      if (here && flown < 1) continue;
      final said = _text(name, here ? AppColors.luna : AppColors.lunaDim);
      said.paint(
        canvas,
        Offset(now.stars[i].dx - said.width / 2, size.height - said.height),
      );
    }
    if (landed > 0 && landed < 1) {
      paintCaminoLanding(
        canvas,
        stars.last,
        landed,
        color,
        scale,
        rango.marks.length,
      );
    }
  }

  @override
  bool shouldRepaint(_RangoPainter old) =>
      old.rango != rango ||
      old.from != from ||
      old.color != color ||
      old.most != most ||
      old.scaler != scaler ||
      old.l != l;
}
