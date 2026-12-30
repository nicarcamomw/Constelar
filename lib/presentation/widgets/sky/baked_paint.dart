import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Paints [painter] once into an image of the screen's pixels and from then
/// on only draws that image. For what never moves behind everything (the
/// sky's gradient, glows, faint stars, aurora): the GPU redraws the whole
/// screen on every frame, and one picture costs it far less than a dozen
/// gradients and blurs over the full screen. Painted again only when the
/// size changes or [painter] says it should repaint.
class BakedPaint extends StatefulWidget {
  const BakedPaint({
    super.key,
    required this.painter,
    this.maxScale = 2,
    this.bleed = 0,
    this.cacheKey,
    this.tint,
    this.screen = false,
    this.opacity = 1,
    this.stretch = false,
    this.turning,
  });

  /// Painted anew (the hour's light on a sky), the picture there fades into
  /// the new one over this long, instead of jumping. Only while it's seen,
  /// and never with reduced motion.
  final Duration? turning;

  /// Drawn stretched to whatever size its box takes once it has a picture:
  /// for something soft (a glow, a shadow) whose box changes size from
  /// frame to frame, which would otherwise be painted again on each one.
  /// Its [cacheKey] says which sizes are close enough to share a picture.
  final bool stretch;

  /// Drawn this faint: the picture laid with less alpha, not through an
  /// opacity layer (each of those is a pass of its own on every frame, the
  /// dearest thing for a GPU on OpenGL ES).
  final double opacity;

  /// Baked at the whole screen's size and cut to the box: for a sky behind
  /// a page that shrinks while the keyboard opens. Baked at the box's size
  /// it would be painted again on every frame of the keyboard sliding in.
  final bool screen;

  final CustomPainter painter;

  /// Drawn in this color: a picture baked in white serves every color.
  final Color? tint;

  /// Shares the picture with every [BakedPaint] of the same key, and keeps
  /// it after they're gone: a sky that comes back (switching Tsuki and
  /// Sunny) is drawn at once instead of painted again.
  final Object? cacheKey;

  /// How far, in logical pixels, the painter's glows reach past its box:
  /// kept in the picture instead of cut at the edge.
  final double bleed;

  /// At most this many pixels per logical pixel: soft skies don't need
  /// the screen's full density.
  final double maxScale;

  @override
  State<BakedPaint> createState() => _BakedPaintState();

  static final _shared = <Object, _Bake>{};

  /// The shared pictures kept at most: the least recently used go. Not
  /// disposed when they go (one may still be on screen this frame): the
  /// image is freed once nothing holds it.
  static const _keep = 72;

  static _Bake _sharedFor(Object key) {
    final bake = _shared.remove(key) ?? _Bake();
    _shared[key] = bake; // the most recent last
    while (_shared.length > _keep) {
      _shared.remove(_shared.keys.first);
    }
    return bake;
  }

  /// Paints [painter] for [cacheKey] now, at a quiet moment, so the first
  /// [BakedPaint] of that key only draws it.
  static void prewarm({
    required Object cacheKey,
    required CustomPainter painter,
    required Size size,
    required double devicePixelRatio,
    double maxScale = 2,
    double bleed = 0,
  }) {
    _sharedFor(cacheKey)
        .imageFor(painter, size, math.min(devicePixelRatio, maxScale), bleed);
  }
}

/// Lays [painter]'s picture on [canvas] over [rect], made once for [cacheKey]
/// (reaching past its box by [bleed]) and stretched to fit: what a
/// [BakedPaint] of that key does, for a painter's own use. Made at the size
/// [full] (none: [rect]'s own).
void layBaked(
  Canvas canvas,
  Rect rect, {
  required Object cacheKey,
  required CustomPainter painter,
  required double scale,
  required double bleed,
  required Color tint,
  Size? full,
}) {
  final image = BakedPaint._sharedFor(cacheKey)
      .imageFor(painter, full ?? rect.size, scale, bleed, stretch: true);
  if (image == null) return;
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    rect.inflate(bleed),
    Paint()
      ..filterQuality = FilterQuality.low
      ..colorFilter = ColorFilter.mode(tint, BlendMode.modulate),
  );
}

class _BakedPaintState extends State<BakedPaint>
    with SingleTickerProviderStateMixin {
  final _own = _Bake();

  /// The picture on its way out ([BakedPaint.turning]), laid over the new
  /// one less and less. Null the rest of the time.
  _Leaving? _leaving;
  AnimationController? _turn;

  void _gone() {
    _leaving?.image.dispose();
    _leaving = null;
  }

  @override
  void didUpdateWidget(BakedPaint old) {
    super.didUpdateWidget(old);
    final turning = widget.turning;
    final image = _bake.image;
    if (turning == null ||
        image == null ||
        // On its way already: on to the newest from there.
        _leaving != null ||
        old.cacheKey != widget.cacheKey ||
        identical(old.painter, widget.painter) ||
        !widget.painter.shouldRepaint(old.painter) ||
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      return;
    }
    // Its own hold on it: the shared one lets go as the new one is made.
    _leaving = _Leaving(
      image.clone(),
      (Offset.zero & _bake.size!).inflate(_bake.bleed!),
    );
    final turn = _turn ??= AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status.isCompleted && mounted) setState(_gone);
      });
    turn
      ..duration = turning
      ..forward(from: 0);
  }

  _Bake get _bake =>
      widget.cacheKey == null ? _own : BakedPaint._sharedFor(widget.cacheKey!);

  @override
  void dispose() {
    _turn?.dispose();
    _gone();
    _own.dispose();
    super.dispose();
  }

  var _warming = false;

  /// Out of sight (a tab built ahead of time) nothing is painted, so the
  /// picture would be made on the first frame it's shown, in the middle
  /// of the tab's arrival. Made now instead, once it's laid out, at a
  /// quiet moment.
  void _warmWhileHidden(double scale) {
    bool seen() => TickerMode.getValuesNotifier(context).value.enabled;
    if (_warming || seen()) return;
    _warming = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _warming = false;
      if (!mounted || seen()) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final size = widget.screen
          ? Size(
              math.max(box.size.width, MediaQuery.sizeOf(context).width),
              math.max(box.size.height, MediaQuery.sizeOf(context).height),
            )
          : box.size;
      _bake.imageFor(
        widget.painter,
        size,
        scale,
        widget.bleed,
        stretch: widget.stretch,
        cover: widget.screen,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scale = math.min(
      MediaQuery.devicePixelRatioOf(context),
      widget.maxScale,
    );
    _warmWhileHidden(scale);
    return CustomPaint(
      painter: _BakedPainter(
        widget.painter,
        scale,
        widget.bleed,
        _bake,
        widget.tint,
        widget.screen ? MediaQuery.sizeOf(context) : null,
        widget.opacity,
        widget.stretch,
        _leaving,
        _leaving == null ? null : _turn,
      ),
    );
  }
}

/// A picture fading out, and where it lies.
class _Leaving {
  _Leaving(this.image, this.rect);
  final ui.Image image;
  final Rect rect;
}

class _Bake {
  ui.Image? image;
  Size? size;
  double? scale;
  CustomPainter? source;

  double? bleed;

  ui.Image? imageFor(
    CustomPainter painter,
    Size s,
    double k,
    double b, {
    bool stretch = false,
    bool cover = false,
  }) {
    if (s.isEmpty) return null;
    final fresh =
        image != null &&
        (stretch || s == size || (cover && covers(s))) &&
        k == scale &&
        b == bleed &&
        (identical(painter, source) || !painter.shouldRepaint(source!));
    if (fresh) return image;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(k)
      ..translate(b, b);
    painter.paint(canvas, s);
    final picture = recorder.endRecording();
    final next = picture.toImageSync(
      ((s.width + 2 * b) * k).ceil(),
      ((s.height + 2 * b) * k).ceil(),
    );
    picture.dispose();
    image?.dispose();
    image = next;
    size = s;
    scale = k;
    bleed = b;
    source = painter;
    return next;
  }

  /// Whether the picture is at least [s] in both directions: a sky baked
  /// for a page that reaches past the screen (Inicio's, with depth) serves
  /// a page the screen's size, cut to it, instead of being painted again
  /// for it, and again for the first one on the way back.
  bool covers(Size s) {
    final at = size;
    return at != null && at.width >= s.width && at.height >= s.height;
  }

  void dispose() {
    image?.dispose();
    image = null;
  }
}

class _BakedPainter extends CustomPainter {
  _BakedPainter(
    this.source,
    this.scale,
    this.bleed,
    this.bake,
    this.tint,
    this.screen,
    this.opacity,
    this.stretch,
    this.leaving,
    this.turn,
  ) : super(repaint: turn);

  final _Leaving? leaving;
  final Animation<double>? turn;

  final double opacity;
  final bool stretch;

  /// Bake at least this big (the screen), then cut to the box.
  final Size? screen;

  final CustomPainter source;
  final double scale;
  final double bleed;
  final _Bake bake;
  final Color? tint;

  static final _paint = Paint()..filterQuality = FilterQuality.low;
  static final _tinted = Paint()..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    final whole = screen;
    final bakeSize = whole == null
        ? size
        : Size(
            math.max(size.width, whole.width),
            math.max(size.height, whole.height),
          );
    final image = bake.imageFor(
      source,
      bakeSize,
      scale,
      bleed,
      stretch: stretch,
      cover: whole != null,
    );
    if (image == null || opacity <= 0) return;
    if (whole != null) canvas.clipRect(Offset.zero & size);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      bake.size == bakeSize || (whole != null && bake.covers(bakeSize))
          ? Rect.fromLTWH(
              -bleed,
              -bleed,
              image.width / scale,
              image.height / scale,
            )
          // Baked at a size near this one: stretched over it.
          : (Offset.zero & bakeSize).inflate(bleed),
      tint == null
          ? (_paint..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0)))
          : (_tinted
              ..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0))
              ..colorFilter = ColorFilter.mode(tint!, BlendMode.modulate)),
    );
    final out = leaving, t = turn?.value ?? 1;
    if (out == null || t >= 1) return;
    canvas.drawImageRect(
      out.image,
      Offset.zero & Size(out.image.width * 1.0, out.image.height * 1.0),
      out.rect,
      _paint
        ..color = Color.fromRGBO(
          0,
          0,
          0,
          (opacity * (1 - Curves.easeInOut.transform(t))).clamp(0.0, 1.0),
        ),
    );
  }

  @override
  bool shouldRepaint(_BakedPainter old) =>
      old.scale != scale ||
      old.bleed != bleed ||
      old.bake != bake ||
      old.tint != tint ||
      old.opacity != opacity ||
      old.screen != screen ||
      old.stretch != stretch ||
      old.leaving != leaving ||
      (!identical(old.source, source) && source.shouldRepaint(old.source));
}
