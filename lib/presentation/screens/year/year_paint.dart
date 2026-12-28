import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/stats/year_review.dart';
import '../../widgets/sky/glow_batch.dart';

/// The light of one chapter of the year: its sky from top to bottom and
/// the two glows in it.
class YearTint {
  const YearTint(this.top, this.bottom, this.glow, this.glow2);

  final Color top, bottom, glow, glow2;

  static const intro = YearTint(
    AppColors.vacio,
    Color(0xFF0C0A1C),
    AppColors.astral,
    SunnyColors.sol,
  );
  static const tsuki = YearTint(
    AppColors.abismo,
    AppColors.vacio,
    AppColors.seron,
    AppColors.astral,
  );
  static const sunny = YearTint(
    SunnyColors.penumbra,
    SunnyColors.ocaso,
    SunnyColors.sol,
    SunnyColors.alba,
  );
  static const both = YearTint(
    Color(0xFF110D26),
    AppColors.vacio,
    AppColors.astral,
    AppColors.seron,
  );
}

/// Where the pages are, 0..n-1, smoothly while a finger moves them.
double pageOf(PageController pages) =>
    pages.hasClients && pages.position.haveDimensions
    ? pages.page ?? 0
    : pages.initialPage.toDouble();

/// The sky behind the year: each chapter's light, flowing into the next as
/// the pages move (Tsuki's blue into Sunny's gold), and a field of stars
/// drifting a little slower than the pages. Painted again only while the
/// pages move; the stars are one picture, made once.
class YearBackdrop extends CustomPainter {
  YearBackdrop(this.pages, this.tints) : super(repaint: pages);

  final PageController pages;
  final List<YearTint> tints;

  static ui.Picture? _stars;
  static Size? _starsFor;
  static final _sky = Paint();
  static final _glow = Paint();

  static ui.Picture _starsOf(Size size) {
    if (_starsFor == size && _stars != null) return _stars!;
    _stars?.dispose();
    final rnd = math.Random(11);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();
    final count = (size.width * size.height / 3200).round().clamp(60, 260);
    for (var i = 0; i < count; i++) {
      final r = 0.35 + math.pow(rnd.nextDouble(), 3) * 1.25;
      paint.color = AppColors.luna.withValues(
        alpha: 0.18 + rnd.nextDouble() * 0.6,
      );
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        r,
        paint,
      );
    }
    _starsFor = size;
    return _stars = recorder.endRecording();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final page = pageOf(pages).clamp(0.0, (tints.length - 1).toDouble());
    final i = page.floor();
    final f = page - i;
    final a = tints[i], b = tints[math.min(i + 1, tints.length - 1)];
    final rect = Offset.zero & size;
    _sky.shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
      Color.lerp(a.top, b.top, f)!,
      Color.lerp(a.bottom, b.bottom, f)!,
    ]);
    canvas.drawRect(rect, _sky);
    void glow(Offset at, double radius, Color color, double alpha) {
      if (alpha <= 0.004) return;
      _glow.shader = ui.Gradient.radial(at, radius, [
        color.withValues(alpha: alpha),
        color.withValues(alpha: 0),
      ]);
      canvas.drawCircle(at, radius, _glow);
    }

    // The glows drift across and back as the pages go by. One chapter's
    // light fades as the next one's comes (not mixed: blue and gold mixed
    // would pass through grey).
    final drift = (1 - math.cos(page * math.pi)) / 2;
    final top = Offset(size.width * (0.15 + 0.2 * drift), size.height * 0.16);
    final low = Offset(size.width * (0.95 - 0.25 * drift), size.height * 0.88);
    glow(top, size.width * 0.95, a.glow, 0.3 * (1 - f));
    glow(top, size.width * 0.95, b.glow, 0.3 * f);
    glow(low, size.width * 0.8, a.glow2, 0.16 * (1 - f));
    glow(low, size.width * 0.8, b.glow2, 0.16 * f);
    // Stars, a little slower than the pages: depth. As they slide off to
    // the left, the same field comes in after them.
    final stars = _starsOf(size);
    final off = page * size.width * 0.12 % size.width;
    canvas
      ..save()
      ..translate(-off, 0)
      ..drawPicture(stars)
      ..translate(size.width, 0)
      ..drawPicture(stars)
      ..restore();
  }

  @override
  bool shouldRepaint(YearBackdrop old) =>
      old.pages != pages || old.tints != tints;
}

/// How far along the chapters are: one segment each, filling as the pages
/// move.
class YearProgress extends CustomPainter {
  YearProgress(this.pages, this.count) : super(repaint: pages);

  final PageController pages;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    if (count < 2) return;
    final page = pageOf(pages);
    const gap = 4.0;
    final w = (size.width - gap * (count - 1)) / count;
    final track = Paint()..color = const Color(0x2EFFFFFF);
    final fill = Paint()..color = const Color(0xE6FFFFFF);
    final r = Radius.circular(size.height / 2);
    for (var i = 0; i < count; i++) {
      final x = i * (w + gap);
      final full = (page + 1 - i).clamp(0.0, 1.0);
      canvas.drawRRect(RRect.fromLTRBR(x, 0, x + w, size.height, r), track);
      if (full > 0) {
        canvas.drawRRect(
          RRect.fromLTRBR(x, 0, x + w * full, size.height, r),
          fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(YearProgress old) =>
      old.pages != pages || old.count != count;
}

/// The whole year as a ring of days, January at the top, going round as a
/// clock does: the days with light lit in [color], the rest faint dust. As
/// [t] runs a comet goes round once, lighting them as it passes.
class YearRing extends CustomPainter {
  YearRing({
    required this.t,
    required this.active,
    required this.length,
    required this.color,
    this.small = false,
  }) : super(repaint: t);

  final Animation<double> t;
  final Set<int> active;
  final int length;
  final Color color;

  /// Drawn small (a card's mark): finer dust, smaller lights.
  final bool small;

  /// How many days behind the comet a light has settled.
  static const _settle = 24;

  late final _lit = GlowBatch(active.length);
  late final _cores = GlowBatch(active.length, sprite: () => CoreSprite.image);
  late final _days = active.toList()..sort();
  static final _comet = GlowBatch(1);

  ui.Picture? _dust;
  Size? _dustFor;

  Offset _at(Offset c, double r, int day) {
    final a = -math.pi / 2 + 2 * math.pi * day / length;
    return c + Offset(math.cos(a), math.sin(a)) * r;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final k = small ? 0.45 : 1.0;
    final r = size.shortestSide / 2 - 10 * k;
    // The year's days, faint: one picture for the size.
    if (_dustFor != size) {
      _dust?.dispose();
      final recorder = ui.PictureRecorder();
      final dc = Canvas(recorder);
      final paint = Paint()..color = const Color(0x29E4ECFF);
      for (var d = 0; d < length; d++) {
        dc.drawCircle(_at(c, r, d), 1.1 * k, paint);
      }
      _dust = recorder.endRecording();
      _dustFor = size;
    }
    canvas.drawPicture(_dust!);
    final v = Curves.easeInOutCubic.transform(t.value);
    // On past December: its last lights settle as the others did.
    final sweep = v * (length + _settle);
    final rgb = rgbOf(color);
    for (var i = 0; i < _days.length; i++) {
      final d = _days[i];
      final p = _at(c, r, d);
      // Lit as the comet passes, with a flash that settles.
      final since = sweep - d;
      final on = since <= 0 ? 0.0 : math.min(1.0, since / 6);
      final flash = since <= 0 ? 0.0 : math.max(0.0, 1 - since / _settle);
      _lit.set(
        i,
        p.dx,
        p.dy,
        (5.5 + 6 * flash) * k,
        rgb,
        0.55 * on + 0.3 * flash,
      );
      _cores.set(i, p.dx, p.dy, 1.6 * k, 0xFFFFFF, on);
    }
    _lit.draw(canvas);
    _cores.draw(canvas);
    if (sweep > 0 && sweep < length) {
      final p = _at(c, r, sweep.floor());
      _comet
        ..set(0, p.dx, p.dy, 16, rgb, 0.9 * math.sin(sweep / length * math.pi))
        ..draw(canvas);
    }
  }

  @override
  bool shouldRepaint(YearRing old) =>
      old.t != t ||
      old.active != active ||
      old.length != length ||
      old.color != color ||
      old.small != small;
}

/// Twelve bars, one a month, growing in turn as [t] runs; the [peak]
/// month in full light, its letter under it.
class MonthBars extends CustomPainter {
  MonthBars({
    required this.t,
    required this.values,
    required this.color,
    required this.locale,
  }) : super(repaint: t);

  final Animation<double> t;
  final List<int> values;
  final Color color;
  final String locale;

  late final _letters = [
    for (var m = 1; m <= 12; m++)
      TextPainter(
        text: TextSpan(
          text: DateFormat('LLLLL', locale).format(DateTime(2000, m)),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0x99E4ECFF),
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout(),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final most = values.fold(0, math.max);
    if (most == 0) return;
    const letters = 16.0;
    final h = size.height - letters;
    final w = size.width / 12;
    final bar = w * 0.56;
    final dim = Paint()..color = color.withValues(alpha: 0.32);
    final lit = Paint()
      ..shader = ui.Gradient.linear(Offset(0, h), Offset.zero, [
        color.withValues(alpha: 0.75),
        color,
      ]);
    var peak = 0;
    for (var i = 1; i < 12; i++) {
      if (values[i] > values[peak]) peak = i;
    }
    for (var i = 0; i < 12; i++) {
      final grow = Curves.easeOutBack.transform(
        ((t.value * 1.6 - i * 0.05)).clamp(0.0, 1.0),
      );
      final x = w * i + (w - bar) / 2;
      final top = h - math.max(3.0, h * values[i] / most) * grow;
      canvas.drawRRect(
        RRect.fromLTRBR(x, top, x + bar, h, Radius.circular(bar / 2)),
        i == peak ? lit : dim,
      );
      final l = _letters[i];
      l.paint(canvas, Offset(w * i + (w - l.width) / 2, h + 4));
    }
  }

  @override
  bool shouldRepaint(MonthBars old) =>
      old.t != t ||
      old.values != values ||
      old.color != color ||
      old.locale != locale;
}

/// The year's sky: a dial of the year (January at the top, round as a
/// clock), Tsuki's stars on its inner orbit and Sunny's on the outer one,
/// each on its day, joined in the order they lit. As [t] runs the line
/// draws itself from January on and each star lights as it's reached.
///
/// Built once: positions and letters are worked out as it's made; a frame
/// of the drawing is one path and two atlas calls, and once drawn it rests.
class YearSky extends CustomPainter {
  YearSky({
    required this.t,
    required this.stars,
    required this.length,
    required this.locale,
  }) : super(repaint: t);

  final Animation<double> t;
  final List<YearStar> stars;
  final int length;
  final String locale;

  /// Where each star is, in radii from the middle.
  late final List<Offset> _places = [for (final s in stars) _place(s)];

  late final _glows = GlowBatch(stars.length);
  late final _cores = GlowBatch(stars.length, sprite: () => CoreSprite.image);

  late final _letters = [
    for (var m = 1; m <= 12; m++)
      TextPainter(
        text: TextSpan(
          text: DateFormat('LLLLL', locale).format(DateTime(2000, m)),
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: Color(0x80E4ECFF),
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout(),
  ];

  /// A steady number from a title (FNV-1a), the same on every phone.
  static int _hash(String s) {
    var h = 0x811C9DC5;
    for (final c in s.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  Offset _place(YearStar s) {
    final a = -math.pi / 2 + 2 * math.pi * (s.day + 0.5) / length;
    final h = _hash('${s.title}:${s.day}');
    final jitter = ((h & 0xFFFF) / 0xFFFF - 0.5) * 0.14;
    final r = (s.sunny ? 0.8 : 0.56) + jitter;
    return Offset(math.cos(a), math.sin(a)) * r;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 14;
    final v = t.value;

    // The orbits and the months.
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas
      ..drawCircle(
        c,
        radius * 0.56,
        orbit..color = AppColors.seron.withValues(alpha: 0.14),
      )
      ..drawCircle(
        c,
        radius * 0.8,
        orbit..color = SunnyColors.sol.withValues(alpha: 0.14),
      )
      ..drawCircle(c, radius, orbit..color = const Color(0x1FE4ECFF));
    final tick = Paint()
      ..color = const Color(0x40E4ECFF)
      ..strokeWidth = 1;
    for (var m = 0; m < 12; m++) {
      final day = DateTime.utc(
        2001,
        m + 1,
      ).difference(DateTime.utc(2001)).inDays;
      final a = -math.pi / 2 + 2 * math.pi * day / 365;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (radius - 5), c + dir * radius, tick);
      final l = _letters[m];
      final mid = -math.pi / 2 + 2 * math.pi * (day + 15) / 365;
      final at = c + Offset(math.cos(mid), math.sin(mid)) * (radius + 9);
      l.paint(canvas, at - Offset(l.width / 2, l.height / 2));
    }
    if (stars.isEmpty) return;

    // How far along the line is: star k is reached at k. Two past the last
    // one, for its flash to settle too.
    final reach = Curves.easeInOutCubic.transform(v) * (stars.length + 1);
    final last = reach.floor();
    if (stars.length > 1 && reach > 0) {
      final path = Path()
        ..moveTo(c.dx + _places[0].dx * radius, c.dy + _places[0].dy * radius);
      for (var k = 1; k <= last && k < stars.length; k++) {
        final p = c + _places[k] * radius;
        path.lineTo(p.dx, p.dy);
      }
      if (last + 1 < stars.length) {
        final a = c + _places[last] * radius;
        final b = c + _places[last + 1] * radius;
        final p = Offset.lerp(a, b, reach - last)!;
        path.lineTo(p.dx, p.dy);
      }
      // Fainter the more there are: the stars, not the web, should show.
      final alpha = (0.34 - stars.length / 900).clamp(0.12, 0.34);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..strokeJoin = StrokeJoin.round
          ..blendMode = BlendMode.plus
          ..color = AppColors.luna.withValues(alpha: alpha),
      );
    }
    for (var k = 0; k < stars.length; k++) {
      final s = stars[k];
      final p = c + _places[k] * radius;
      final since = stars.length == 1 ? v * 4 : reach - k + 1;
      final on = since.clamp(0.0, 1.0);
      final flash = since <= 0 ? 0.0 : math.max(0.0, 1 - since / 3);
      final bright = 0.6 + 0.1 * (s.rating ?? 2);
      _glows.set(
        k,
        p.dx,
        p.dy,
        6 + (s.rating ?? 2) * 1.6 + 8 * flash,
        rgbOf(s.sunny ? SunnyColors.sol : AppColors.seron),
        on * bright * 0.6 + 0.3 * flash,
      );
      _cores.set(k, p.dx, p.dy, 1.4 + (s.rating ?? 2) * 0.3, 0xFFFFFF, on);
    }
    _glows.draw(canvas);
    _cores.draw(canvas);
  }

  @override
  bool shouldRepaint(YearSky old) =>
      old.t != t ||
      old.stars != stars ||
      old.length != length ||
      old.locale != locale;
}
