import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../navigation/hands_off.dart';
import '../perf/lab.dart';
import 'sky/sky_parallax.dart';

/// Holds [child] as a picture while it stays as it is.
///
/// The sky behind the app moves on every frame, and the phone's renderer
/// keeps nothing from one frame to the next: every card was drawn again
/// from scratch each time (its glass, its words, its covers), though none
/// of it had changed. Here a card that has stayed still a moment is drawn
/// once into a picture of its own, and from then on only that picture is
/// laid down: one copy instead of all its work.
///
/// Anything that changes inside (a press, a fade, new words) draws it live
/// again at once; once it's been still a while, a fresh picture is taken.
/// The picture is copied pixel for pixel, never resampled, so it is exactly
/// what drawing it live would have shown.
class Still extends SingleChildRenderObjectWidget {
  const Still({super.key, this.margin = 3, super.child});

  /// How far past its box what it draws may reach (a soft light around a
  /// cover inside it): kept in the picture too.
  final double margin;

  /// Off in tests that look at what's drawn, call by call.
  static bool enabled = true;

  /// The page's own comings and goings: while its page comes, goes or is
  /// drawn back by a finger (shrinking into a card), it's drawn live: a
  /// picture grown or shrunk would lose its sharpness. The page under a new
  /// one stays as it is, held.
  static List<Animation<double>> _moves(BuildContext context) => [
    ?ModalRoute.of(context)?.animation,
  ];

  @override
  RenderStill createRenderObject(BuildContext context) =>
      RenderStill(MediaQuery.devicePixelRatioOf(context), margin)
        ..moves = _moves(context);

  @override
  void updateRenderObject(BuildContext context, RenderStill renderObject) {
    renderObject
      ..dpr = MediaQuery.devicePixelRatioOf(context)
      ..margin = margin
      ..moves = _moves(context);
  }
}

class RenderStill extends RenderProxyBox {
  RenderStill(this._dpr, this._margin);

  double _dpr;
  set dpr(double value) {
    if (value == _dpr) return;
    _dpr = value;
    markNeedsPaint();
  }

  double _margin;
  set margin(double value) {
    if (value == _margin) return;
    _margin = value;
    markNeedsPaint();
  }

  List<Animation<double>> _moves = const [];
  set moves(List<Animation<double>> value) {
    if (_sameMoves(value)) return;
    if (attached) {
      for (final m in _moves) {
        m.removeStatusListener(_moved);
      }
      for (final m in value) {
        m.addStatusListener(_moved);
      }
    }
    _moves = value;
  }

  bool _sameMoves(List<Animation<double>> value) {
    if (value.length != _moves.length) return false;
    for (var i = 0; i < value.length; i++) {
      if (!identical(value[i], _moves[i])) return false;
    }
    return true;
  }

  bool get _moving => _moves.any((m) => m.isAnimating);

  void _moved(AnimationStatus status) {
    // Its page starts to move: live, until it has settled again.
    if (status.isAnimating && _parts != null) markNeedsPaint();
  }

  /// How long it must stay unchanged before its picture is taken: past a
  /// fade or a press settling, not in the middle of one.
  static const quiet = Duration(milliseconds: 450);

  /// Its pictures and what stays live between them, while it holds them;
  /// and where in them the box sits.
  List<_Part>? _parts;
  Rect _bounds = Rect.zero;

  /// Still long enough for a picture.
  bool _ripe = false;

  /// Drawn since it last changed. One waiting out of sight (the other
  /// world's cards, built ahead) isn't: its wait begins once it's drawn.
  /// Ready beforehand, all of them took their pictures on the first frames
  /// of the switch that showed them, one a frame, each drawing the whole
  /// page over again right as the sky opened.
  bool _drawn = false;

  /// Can't be held as a picture: something inside paints by itself
  /// (its own layer) or looks at what's behind it.
  bool _deep = false;

  /// Changes so far, and how many there were when the wait began: one
  /// timer for a whole run of changes, not one per frame of a fade.
  int _changes = 0;
  int _waitedFrom = 0;
  Timer? _timer;

  /// Pictures taken this frame: one a frame at most, so a page full of
  /// cards doesn't take all its pictures in the one frame it opens.
  static Duration? _frame;

  /// Taking its own picture: the paint that does it is no change.
  bool _taking = false;

  /// The picture held now (for tests).
  @visibleForTesting
  bool get holding => _parts != null;

  @override
  void markNeedsPaint() {
    if (!_taking) _changed();
    super.markNeedsPaint();
  }

  void _changed() {
    _drop();
    _ripe = false;
    _drawn = false;
    _deep = false;
    _changes++;
    if (attached && _timer == null) _wait();
  }

  void _wait() {
    _waitedFrom = _changes;
    _timer = Timer(quiet, _check);
  }

  void _check() {
    _timer = null;
    if (!attached) return;
    // Changed again while waiting, or its page still moving, or the worlds
    // trading places: wait again.
    if (_changes != _waitedFrom ||
        _moving ||
        BigMoves.on ||
        (SkyParallax.moving && !SkyParallax.scrolling)) {
      return _wait();
    }
    // Not in sight: once it's drawn.
    if (!_drawn) return;
    if (!Still.enabled || Lab.oldWay) return;
    _ripe = true;
    super.markNeedsPaint();
  }

  void _drop() {
    if (_parts case final parts?) _dispose(parts);
    _parts = null;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    for (final m in _moves) {
      m.addStatusListener(_moved);
    }
    _changed();
  }

  @override
  void detach() {
    for (final m in _moves) {
      m.removeStatusListener(_moved);
    }
    _timer?.cancel();
    _timer = null;
    _drop();
    _ripe = false;
    super.detach();
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (!_drawn && !_taking) {
      _drawn = true;
      if (_timer == null && !_ripe) _wait();
    }
    // Ready since before it was in sight (drawn once under the launch
    // screen), and in sight now because its tab slides in or its world
    // opens: live until that's over, then its picture.
    if (_ripe && _parts == null && BigMoves.on) {
      _ripe = false;
      if (_timer == null) _wait();
    }
    if (!_ripe ||
        _deep ||
        !Still.enabled ||
        Lab.oldWay ||
        _moving ||
        !_plain(context)) {
      return super.paint(context, offset);
    }
    final parts = _parts ?? _take(child);
    if (parts == null) return super.paint(context, offset);
    for (final part in parts) {
      switch (part) {
        case _Shot(:final image):
          final w = image.width.toDouble(), h = image.height.toDouble();
          context.canvas.drawImageRect(
            image,
            Rect.fromLTWH(0, 0, w, h),
            Rect.fromLTWH(
              offset.dx + _bounds.left,
              offset.dy + _bounds.top,
              w / _dpr,
              h / _dpr,
            ),
            // Pixel for pixel: at the screen's own scale each pixel of the
            // picture lands on one of the screen's, so nothing is softened.
            _copy,
          );
        case _Hole(:final box, :final at):
          // What paints by itself stays itself, in its place in the order.
          context.paintChild(box, offset + at);
      }
    }
  }

  static final _copy = Paint()..filterQuality = FilterQuality.none;

  /// Drawn at its own size, only moved: a picture copies exactly. Grown or
  /// shrunk (a card sinking under a finger), it's drawn live instead.
  bool _plain(PaintingContext context) {
    bool near(double a, double b) => (a - b).abs() < 1e-3;
    bool flat(Matrix4 m, double scale) =>
        near(m[0], scale) &&
        near(m[5], scale) &&
        near(m[1], 0) &&
        near(m[4], 0) &&
        near(m[3], 0) &&
        near(m[7], 0) &&
        near(m[15], 1);
    // On this canvas, and through every layer up to the screen (a card
    // sinking under a finger with something live inside sinks as a layer).
    if (!flat(Matrix4.fromFloat64List(context.canvas.getTransform()), 1)) {
      return false;
    }
    final m = getTransformTo(null);
    return flat(m, 1) || flat(m, _dpr);
  }

  List<_Part>? _take(RenderBox child) {
    if (size.isEmpty) return null;
    final box = (Offset.zero & size).inflate(_margin);
    // Its corner put on a corner of the screen's own pixels: the picture
    // then holds the very pixels drawing it live puts there, not ones a
    // fraction of a pixel off.
    final at = localToGlobal(Offset.zero);
    double snap(double v, double g) =>
        (((v + g) * _dpr).floorToDouble()) / _dpr - g;
    final bounds = Rect.fromLTRB(
      snap(box.left, at.dx),
      snap(box.top, at.dy),
      box.right,
      box.bottom,
    );
    // Too large to be worth holding (a whole page), or a picture this big
    // would weigh more than it saves.
    // Nor taller than a phone's renderer can hold in one.
    if (bounds.width * bounds.height * _dpr * _dpr > 5e6 ||
        bounds.longestSide * _dpr > 4096) {
      _deep = true;
      return null;
    }
    final own = _ownLayers(child);
    if (own == null) {
      _deep = true;
      return null;
    }
    final frame = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    if (_frame == frame) {
      // Another took its picture this frame: this one's, the next.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (attached && _ripe && _parts == null) super.markNeedsPaint();
      });
      return null;
    }
    _frame = frame;
    final layer = OffsetLayer();
    final parts = <_Part>[];
    _taking = true;
    try {
      // ignore: invalid_use_of_protected_member
      final recorder = PaintingContext(layer, bounds);
      recorder.paintChild(child, Offset.zero);
      // ignore: invalid_use_of_protected_member
      recorder.stopRecordingIfNeeded();
      if (!layer.supportsRasterization()) {
        _deep = true;
        return null;
      }
      // What paints by itself (a ticking clock, a row that scrolls, a fade)
      // keeps its own layer, live; everything between is held, in runs, so
      // the order things are drawn in is kept.
      final layers = <Layer>[];
      for (Layer? l = layer.firstChild; l != null; l = l.nextSibling) {
        layers.add(l);
      }
      final holes = {for (final r in own) r.layer: r};
      if (!holes.keys.every(layers.contains)) {
        // Inside a clip or a fade of its own: can't be lifted out.
        _deep = true;
        return null;
      }
      var run = <Layer>[];
      void close() {
        if (run.isEmpty) return;
        final shot = OffsetLayer();
        for (final l in run) {
          // Held while moved: let go of by the one, it would be gone.
          final hold = LayerHandle<Layer>(l);
          l.remove();
          shot.append(l);
          hold.layer = null;
        }
        parts.add(_Shot(shot.toImageSync(bounds, pixelRatio: _dpr)));
        shot.dispose();
        run = [];
      }

      for (final l in layers) {
        final box = holes[l];
        if (box == null) {
          run.add(l);
          continue;
        }
        close();
        l.remove();
        parts.add(_Hole(box, (l as OffsetLayer).offset));
      }
      close();
      if (parts.whereType<_Shot>().length > 3) {
        _deep = true;
        _dispose(parts);
        return null;
      }
      _bounds = bounds;
      return _parts = parts;
    } finally {
      _taking = false;
      layer.dispose();
    }
  }

  static void _dispose(List<_Part> parts) {
    for (final p in parts) {
      if (p is _Shot) p.image.dispose();
    }
  }

  /// What inside paints by itself, on a layer of its own: repainting, it
  /// doesn't tell this, so it's kept live, out of the picture. Null if
  /// something inside shows what's behind it: a picture would hold nothing
  /// there.
  static List<RenderObject>? _ownLayers(RenderObject root) {
    final found = <RenderObject>[];
    var behind = false;
    void visit(RenderObject r) {
      if (behind) return;
      if (r is RenderBackdropFilter) {
        behind = true;
        return;
      }
      if (r.isRepaintBoundary) {
        found.add(r);
        return;
      }
      r.visitChildren(visit);
    }

    visit(root);
    if (behind || found.length > 8) return null;
    return found;
  }
}

sealed class _Part {}

class _Shot extends _Part {
  _Shot(this.image);
  final ui.Image image;
}

class _Hole extends _Part {
  _Hole(this.box, this.at);
  final RenderObject box;
  final Offset at;
}
