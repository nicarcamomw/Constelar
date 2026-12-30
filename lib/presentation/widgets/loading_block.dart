import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/ambient_palette.dart';
import '../../domain/ambiente/ambiente.dart';
import 'sky/sky_clock.dart';

/// One clock for every loading block on screen: on the sky's own beat
/// ([SkyClock.follow]), and only while some block is in sight. Twenty
/// posters loading cost one, not twenty, and no frame but those the sky
/// draws anyway; a tab built ahead with its blocks waiting costs none.
class _WaitClock extends ChangeNotifier {
  _WaitClock._();
  static final instance = _WaitClock._();

  /// Seconds it has run: it starts well into the lights' wandering, where
  /// they're spread over the screen.
  double t = _from;
  static const _from = 40.0;
  Duration? _last;

  /// One clock for when each block came, so it knows how long it's shown.
  static final since = Stopwatch()..start();

  /// When a block was last seen whole, on [since].
  static int seen = -1 << 40;

  void _tick(Duration frame) {
    final last = _last;
    _last = frame;
    // Away for a while, it carries on from where it was.
    if (last != null && frame > last) {
      t += math.min(0.1, (frame - last).inMicroseconds / 1e6);
    }
    notifyListeners();
  }

  @override
  void addListener(VoidCallback listener) {
    if (!hasListeners) {
      _last = null;
      SkyClock.follow(_tick);
    }
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) SkyClock.unfollow(_tick);
  }
}

/// "Loading": a pane of the ambiente's glass in the shape of what's coming,
/// night blue in Tsuki and dusk gold in Sunny. A few soft lights wander
/// behind all the panes at once, each at its own pace and never the same way
/// twice, like light through water: every pane is a window onto them, and
/// its edge shines where one passes. Where a picture is due, a faint moon
/// (or sun) breathes. Lines of words are the same glass, plain. No letters,
/// no spinner.
///
/// It only shows once the wait is long enough to notice: for its first
/// moment it's nothing, then it comes up softly. What comes quickly (a
/// title from the phone, a poster already on disk) arrives on its own,
/// with nothing flashing before it. One that takes over from others (the
/// covers of a list, after the list's own) is there at once: no gap.
///
/// Nothing is blurred and no layer is made: each pane is a few plain shapes
/// whose gradients are made once for its size, and all share the lights.
class LoadingBlock extends StatefulWidget {
  const LoadingBlock({
    super.key,
    this.width,
    this.height,
    this.radius = 8,
    this.shape = BoxShape.rectangle,
  });

  final double? width;
  final double? height;
  final double radius;
  final BoxShape shape;

  /// Turned off where something needs a still screen (a golden capture).
  static bool animate = true;

  /// How long it stays away, then how long it takes to come up.
  static const wait = Duration(milliseconds: 160);
  static const rise = Duration(milliseconds: 220);

  @override
  State<LoadingBlock> createState() => _LoadingBlockState();
}

class _LoadingBlockState extends State<LoadingBlock> {
  late final int _born;

  /// Where it is on the screen, looked at every second or so.
  var _at = Offset.zero;
  var _looked = -1;

  @override
  void initState() {
    super.initState();
    final now = _WaitClock.since.elapsedMicroseconds;
    _born = now - _WaitClock.seen < 120000
        ? now - (LoadingBlock.wait + LoadingBlock.rise).inMicroseconds
        : now;
  }

  Offset _where(double t) {
    if (t.floor() != _looked) {
      final box = context.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        _looked = t.floor();
        _at = box.localToGlobal(Offset.zero);
      }
    }
    return _at;
  }

  @override
  Widget build(BuildContext context) {
    // Still where animations are off, out of sight (a tab built ahead), and
    // in widget tests (which wait for the screen to settle, forever with an
    // endless light): there it's simply there.
    final still =
        !LoadingBlock.animate ||
        !TickerMode.valuesOf(context).enabled ||
        MediaQuery.maybeDisableAnimationsOf(context) == true;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _GlassPainter(
            palette: AmbientPalette.of(context),
            screen: MediaQuery.maybeSizeOf(context) ?? const Size(400, 800),
            radius: widget.radius,
            circle: widget.shape == BoxShape.circle,
            clock: still ? null : _WaitClock.instance,
            born: _born,
            where: _where,
          ),
        ),
      ),
    );
  }
}

/// The gradients of a pane of one size, made once and shared by every pane
/// like it (a grid's are all the same).
class _Pane {
  _Pane(AmbientPalette p, Size size)
    : fill = ui.Gradient.linear(
        Offset.zero,
        size.bottomRight(Offset.zero),
        [
          Color.lerp(_white, p.accent, 0.5)!.withValues(alpha: 0.19),
          Color.lerp(_white, p.accent, 0.6)!.withValues(alpha: 0.07),
          Color.lerp(_white, p.secondary, 0.7)!.withValues(alpha: 0.13),
        ],
        const [0, 0.55, 1],
      ),
      rim = ui.Gradient.linear(
        Offset.zero,
        size.bottomRight(Offset.zero),
        [
          Color.lerp(_white, p.accent, 0.35)!.withValues(alpha: 0.5),
          p.accent.withValues(alpha: 0.12),
          p.secondary.withValues(alpha: 0.3),
        ],
        const [0, 0.5, 1],
      );

  final Shader fill;
  final Shader rim;

  static const _white = Color(0xFFFFFFFF);
  static final _made = <(Ambiente, Size), _Pane>{};

  static _Pane of(AmbientPalette palette, Size size) {
    final key = (palette.ambiente, size);
    final had = _made.remove(key);
    // The ones used last are kept.
    if (had == null && _made.length > 32) _made.remove(_made.keys.first);
    return _made[key] = had ?? _Pane(palette, size);
  }

  /// The lights, each centered on nothing: moved into place as they're drawn.
  static final _lights = <Ambiente, List<_Light>>{};
  static List<_Light> lights(AmbientPalette p) => _lights[p.ambiente] ??= [
    // Two wide and slow, in the ambiente's colors.
    _Light(p.accent, 0.34, 210, 150, 0.6, pace: const Offset(0.41, 0.29)),
    _Light(p.secondary, 0.36, 190, 130, -0.8, pace: const Offset(-0.33, 0.47)),
    // Two bright and quick, almost white: the glints.
    _Light(
      Color.lerp(_white, p.accent, 0.2)!,
      0.3,
      150,
      62,
      -1.05,
      pace: const Offset(0.83, 0.61),
      rim: 0.95,
    ),
    _Light(
      Color.lerp(_white, p.secondary, 0.25)!,
      0.24,
      120,
      70,
      0.45,
      pace: const Offset(-0.67, -0.91),
      rim: 0.8,
    ),
  ];

  /// The moon and the sun, one across.
  static final moon = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 0.5)),
    Path()..addOval(
      Rect.fromCircle(center: const Offset(0.21, -0.13), radius: 0.41),
    ),
  );
  static final sun = () {
    final path = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: 0.25));
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final ray = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0.34, -0.032, 0.16, 0.064),
            const Radius.circular(0.032),
          ),
        );
      path.addPath(ray, Offset.zero, matrix4: Matrix4.rotationZ(a).storage);
    }
    return path;
  }();
}

/// One of the lights behind the glass: an oval, leaning, that fades out to
/// nothing, wandering over the whole screen.
class _Light {
  _Light(
    Color color,
    double strength,
    double long,
    double short,
    double lean, {
    required this.pace,
    double rim = 0,
  }) : reach = math.max(long, short),
       glow = _oval(color, strength, long, short, lean),
       edge = rim == 0 ? null : _oval(color, rim, long, long * 0.7, lean);

  static Shader _oval(
    Color c,
    double a,
    double long,
    double short,
    double lean,
  ) {
    final shape = Matrix4.rotationZ(lean)
      ..multiply(Matrix4.diagonal3Values(long, short, 1));
    return ui.Gradient.radial(
      Offset.zero,
      1,
      [
        c.withValues(alpha: a),
        c.withValues(alpha: a * 0.72),
        c.withValues(alpha: a * 0.26),
        c.withValues(alpha: 0),
      ],
      const [0, 0.3, 0.66, 1],
      TileMode.clamp,
      shape.storage,
    );
  }

  /// No part of it is further than this from its center.
  final double reach;
  final Shader glow;

  /// Its shine on the panes' edges, for the bright ones.
  final Shader? edge;

  /// How quickly it goes across and down, in radians a second.
  final Offset pace;

  /// Where it is on a screen of [size]: two waves on each axis that never
  /// come round together, so it doesn't repeat itself.
  Offset at(double t, Size size) => Offset(
    size.width *
        (0.5 +
            0.42 * math.sin(t * pace.dx) +
            0.2 * math.sin(t * pace.dx * 1.73 + 1.1)),
    size.height *
        (0.46 +
            0.36 * math.cos(t * pace.dy + pace.dx * 9) +
            0.16 * math.sin(t * pace.dy * 2.21)),
  );
}

class _GlassPainter extends CustomPainter {
  _GlassPainter({
    required this.palette,
    required this.screen,
    required this.radius,
    required this.circle,
    required this.born,
    required this.where,
    this.clock,
  }) : super(repaint: clock);

  final AmbientPalette palette;
  final Size screen;
  final double radius;
  final bool circle;
  final _WaitClock? clock;

  /// When its block came, on [_WaitClock.since].
  final int born;

  /// Where it is on the screen, at a time of the clock.
  final Offset Function(double t) where;

  /// Thinner than this it's a line of words: no edge of its own.
  static const _line = 34.0;

  /// How much of it shows yet (0..1): nothing for a moment, then rising.
  double get _shown {
    if (clock == null) return 1;
    final now = _WaitClock.since.elapsedMicroseconds;
    final age = now - born;
    final wait = LoadingBlock.wait.inMicroseconds;
    if (age <= wait) return 0;
    final k = (age - wait) / LoadingBlock.rise.inMicroseconds;
    if (k < 1) return k;
    _WaitClock.seen = now;
    return 1;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final shown = _shown;
    if (shown == 0) return;
    // How strong all of it shows: with a gradient, only this alpha counts.
    final veil = Color.fromRGBO(255, 255, 255, shown);
    final least = size.shortestSide;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(circle ? least / 2 : radius),
    );
    final glass = least >= _line;
    final pane = glass ? _Pane.of(palette, size) : null;
    canvas.drawRRect(
      rrect,
      pane == null
          ? (Paint()
              ..color = Color.lerp(
                veil,
                palette.accent,
                0.35,
              )!.withValues(alpha: 0.13 * shown))
          : (Paint()
              ..shader = pane.fill
              ..color = veil),
    );

    // Square to its edges it's cut by whoever holds it: an edge of its own
    // would show broken at the corners.
    final edge = pane != null && (circle || radius > 0)
        ? rrect.deflate(0.6)
        : null;
    if (edge != null) {
      canvas.drawRRect(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..shader = pane!.rim
          ..color = veil,
      );
    }

    // Still, the lights are where they'd be as it starts.
    final t = clock?.t ?? _WaitClock._from;
    final at = where(t);
    for (final light in _Pane.lights(palette)) {
      final c = light.at(t, screen) - at;
      // Only those that reach this one.
      final near = Offset(
        c.dx.clamp(0, size.width).toDouble(),
        c.dy.clamp(0, size.height).toDouble(),
      );
      if ((near - c).distanceSquared >= light.reach * light.reach) continue;
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..drawRRect(
          rrect.shift(-c),
          Paint()
            ..shader = light.glow
            ..color = veil,
        );
      if (edge != null && light.edge != null) {
        canvas.drawRRect(
          edge.shift(-c),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3
            ..shader = light.edge
            ..color = veil,
        );
      }
      canvas.restore();
    }
    if (pane == null) return;

    final shape = size.width / size.height;
    if (circle || least < 72 || shape < 0.4 || shape > 2.2) return;
    final breath = clock == null ? 0.5 : 0.5 - 0.5 * math.cos(clock!.t * 2.4);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale((least * 0.24).clamp(20.0, 38.0))
      ..drawPath(
        palette.ambiente == Ambiente.tsuki ? _Pane.moon : _Pane.sun,
        Paint()
          ..color = Color.lerp(
            veil,
            palette.accent,
            0.55,
          )!.withValues(alpha: (0.12 + 0.18 * breath) * shown),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.palette != palette ||
      old.screen != screen ||
      old.radius != radius ||
      old.circle != circle ||
      old.clock != clock ||
      old.born != born;
}

/// A row of a list still on its way: a cover and two lines of words.
class RowSkeleton extends StatelessWidget {
  const RowSkeleton({super.key, this.height = 84});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Row(
      children: [
        LoadingBlock(width: height * 0.72, height: height, radius: 10),
        const SizedBox(width: 16),
        const Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(
                widthFactor: 0.75,
                child: LoadingBlock(height: 16),
              ),
              SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: 0.45,
                child: LoadingBlock(height: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Lines of words still on their way, the last one shorter.
class TextSkeleton extends StatelessWidget {
  const TextSkeleton({super.key, this.lines = 3, this.lineHeight = 13});

  final int lines;
  final double lineHeight;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < lines; i++)
        Padding(
          padding: EdgeInsets.only(bottom: i == lines - 1 ? 0 : 9),
          child: FractionallySizedBox(
            widthFactor: i == lines - 1 && lines > 1 ? 0.6 : 1,
            child: LoadingBlock(height: lineHeight),
          ),
        ),
    ],
  );
}

/// A row of covers on its way (DLC, similar, recommended): a title line
/// and a few covers with a line of name under each.
class CoverRowSkeleton extends StatelessWidget {
  const CoverRowSkeleton({
    super.key,
    this.tileWidth = 104,
    this.aspect = 2 / 3,
    this.count = 4,
  });

  final double tileWidth;

  /// Width over height of a cover.
  final double aspect;
  final int count;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const LoadingBlock(width: 140, height: 12),
      const SizedBox(height: 12),
      SizedBox(
        height: tileWidth / aspect + 24,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: double.infinity,
            child: Row(
              children: [
                for (var i = 0; i < count; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LoadingBlock(
                          width: tileWidth,
                          height: tileWidth / aspect,
                          radius: 10,
                        ),
                        const SizedBox(height: 8),
                        LoadingBlock(width: tileWidth * 0.7, height: 11),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

/// What a ficha learns from the internet, on its way: the trailers and
/// pictures, then the summary.
class SummarySkeleton extends StatelessWidget {
  const SummarySkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LoadingBlock(height: 180, radius: 16),
      SizedBox(height: 24),
      LoadingBlock(width: 110, height: 12),
      SizedBox(height: 12),
      TextSkeleton(lines: 4),
    ],
  );
}

/// A whole ficha on its way: the cover with its title lines beside it,
/// the status chips, then what it's about.
class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({
    super.key,
    this.coverWidth = 118,
    this.coverAspect = 2 / 3,
    this.top = 72,
  });

  final double coverWidth;
  final double coverAspect;

  /// Room left above it, under the safe area (the page's back button).
  final double top;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).top;
    // A short screen (a phone on its side) cuts it, as it will the ficha.
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      primary: false,
      padding: EdgeInsets.fromLTRB(20, safe + top, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LoadingBlock(
                width: coverWidth,
                height: coverWidth / coverAspect,
                radius: 12,
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LoadingBlock(height: 24),
                    SizedBox(height: 10),
                    FractionallySizedBox(
                      widthFactor: 0.6,
                      child: LoadingBlock(height: 14),
                    ),
                    SizedBox(height: 8),
                    FractionallySizedBox(
                      widthFactor: 0.8,
                      child: LoadingBlock(height: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              LoadingBlock(width: 92, height: 36, radius: 18),
              LoadingBlock(width: 92, height: 36, radius: 18),
              LoadingBlock(width: 92, height: 36, radius: 18),
            ],
          ),
          const SizedBox(height: 24),
          const SummarySkeleton(),
        ],
      ),
    );
  }
}
