import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Real glass without a live blur. What a sheet or a dialog floats over
/// holds still while it's open (the sky freezes under it, the page can't
/// be touched), so it's photographed once as the glass opens, blurred
/// once, and that picture is drawn behind the glass, lined up with the
/// screen: the same frosted look, but nothing is blurred again while the
/// sheet rises, is dragged or scrolls inside.
class GlassSnapshot extends InheritedWidget {
  const GlassSnapshot._({
    required this.image,
    required this.scale,
    required this.dim,
    required super.child,
  });

  /// Around everything the glass can float over (the app, under its
  /// navigator's routes): what [capture] photographs.
  static final rootKey = GlobalKey(debugLabel: 'glassRoot');

  /// The screen, blurred, at [scale] pixels per logical pixel.
  final ui.Image image;
  final double scale;

  /// The veil a sheet or dialog lays over the screen, at full strength.
  final Color dim;

  /// How dense the photograph is: a blur this wide needs few pixels.
  static const _scale = 0.5;

  static GlassSnapshot? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassSnapshot>();

  /// Photographs the screen as it is now and blurs it as real glass would
  /// ([blur] as its sigma). Null where it can't (nothing drawn yet, a
  /// debug check): the glass then blurs live, as before.
  static ui.Image? capture({required double blur}) {
    final box = rootKey.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.hasSize) return null;
    try {
      final raw = box.toImageSync(pixelRatio: _scale);
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImage(
        raw,
        Offset.zero,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: blur * _scale,
            sigmaY: blur * _scale,
            tileMode: TileMode.mirror,
          ),
      );
      final picture = recorder.endRecording();
      final blurred = picture.toImageSync(raw.width, raw.height);
      picture.dispose();
      raw.dispose();
      return blurred;
    } on Object {
      return null;
    }
  }

  /// What [builder] builds, over [image] (from [capture]) when there is
  /// one; the picture is let go when the sheet or dialog is.
  static Widget scope({
    required ui.Image? image,
    required Color dim,
    required Widget child,
  }) => image == null ? child : _Scope(image: image, dim: dim, child: child);

  @override
  bool updateShouldNotify(GlassSnapshot old) =>
      old.image != image || old.dim != dim || old.scale != scale;
}

class _Scope extends StatefulWidget {
  const _Scope({required this.image, required this.dim, required this.child});
  final ui.Image image;
  final Color dim;
  final Widget child;

  @override
  State<_Scope> createState() => _ScopeState();
}

class _ScopeState extends State<_Scope> {
  @override
  void dispose() {
    widget.image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassSnapshot._(
    image: widget.image,
    scale: GlassSnapshot._scale,
    dim: widget.dim,
    child: widget.child,
  );
}

/// Draws [snapshot] behind [child], clipped to a rounded rectangle of
/// [radius] and lined up with where it was taken on the screen, with the
/// veil over it as strong as [veil] (the route's own fade) says.
class SnapshotGlass extends SingleChildRenderObjectWidget {
  const SnapshotGlass({
    super.key,
    required this.snapshot,
    required this.radius,
    this.veil,
    super.child,
  });

  final GlassSnapshot snapshot;
  final double radius;
  final Animation<double>? veil;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSnapshotGlass(
    snapshot.image,
    snapshot.scale,
    snapshot.dim,
    radius,
    veil,
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSnapshotGlass)
      ..image = snapshot.image
      ..scale = snapshot.scale
      ..dim = snapshot.dim
      ..radius = radius
      ..veil = veil;
  }
}

class _RenderSnapshotGlass extends RenderProxyBox {
  _RenderSnapshotGlass(
    this._image,
    this._scale,
    this._dim,
    this._radius,
    this._veil,
  );

  ui.Image _image;
  set image(ui.Image v) {
    if (identical(v, _image)) return;
    _image = v;
    markNeedsPaint();
  }

  double _scale;
  set scale(double v) {
    if (v == _scale) return;
    _scale = v;
    markNeedsPaint();
  }

  Color _dim;
  set dim(Color v) {
    if (v == _dim) return;
    _dim = v;
    markNeedsPaint();
  }

  double _radius;
  set radius(double v) {
    if (v == _radius) return;
    _radius = v;
    markNeedsPaint();
  }

  // The route's animation moves the glass (rising, dragged, scaling in):
  // each step draws the picture again where the glass now is.
  Animation<double>? _veil;
  set veil(Animation<double>? v) {
    if (v == _veil) return;
    if (attached) _veil?.removeListener(markNeedsPaint);
    _veil = v;
    if (attached) _veil?.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _veil?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _veil?.removeListener(markNeedsPaint);
    super.detach();
  }

  static final _picture = Paint()..filterQuality = FilterQuality.low;
  static final _veilPaint = Paint();

  @override
  void paint(PaintingContext context, Offset offset) {
    // Lined up with the app as photographed: the root's own space, in
    // logical pixels, whatever moves or scales the glass on the way.
    final root = GlassSnapshot.rootKey.currentContext?.findRenderObject();
    final fromScreen = root == null || !root.attached
        ? null
        : Matrix4.tryInvert(getTransformTo(root));
    if (fromScreen != null) {
      final canvas = context.canvas;
      final rrect = RRect.fromRectAndRadius(
        offset & size,
        Radius.circular(_radius),
      );
      final screen = Rect.fromLTWH(
        0,
        0,
        _image.width / _scale,
        _image.height / _scale,
      );
      canvas
        ..save()
        ..clipRRect(rrect)
        ..translate(offset.dx, offset.dy)
        ..transform(fromScreen.storage)
        ..drawImageRect(
          _image,
          Rect.fromLTWH(
            0,
            0,
            _image.width.toDouble(),
            _image.height.toDouble(),
          ),
          screen,
          _picture,
        );
      // The barrier fades in along the route, eased, as Flutter's does.
      final strength = Curves.ease.transform(
        (_veil?.value ?? 1).clamp(0.0, 1.0),
      );
      if (strength > 0 && _dim.a > 0) {
        _veilPaint.color = _dim.withValues(alpha: _dim.a * strength);
        canvas.drawRect(screen, _veilPaint);
      }
      canvas.restore();
    }
    super.paint(context, offset);
  }
}
