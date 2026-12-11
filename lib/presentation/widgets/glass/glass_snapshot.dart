import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The screen as a sheet or a dialog opened over it: [blurred], what its glass
/// shows; and [sharp], if asked for, what's around it.
class GlassPhoto {
  GlassPhoto(this.blurred, [this.sharp]);

  final ui.Image blurred;
  ui.Image? sharp;

  void dropSharp() {
    sharp?.dispose();
    sharp = null;
  }

  void dispose() {
    blurred.dispose();
    dropSharp();
  }
}

/// Real glass without a live blur. What a sheet or a dialog floats over
/// holds still while it's open (the sky freezes under it, the page can't
/// be touched), so it's photographed once as the glass opens, blurred
/// once, and that picture is drawn behind the glass, lined up with the
/// screen: the same frosted look, but nothing is blurred again while the
/// sheet rises, is dragged or scrolls inside.
class GlassSnapshot extends InheritedWidget {
  const GlassSnapshot._({
    required this.image,
    required this.dim,
    required super.child,
  });

  /// Around everything the glass can float over (the app, under its
  /// navigator's routes): what [capture] photographs.
  static final rootKey = GlobalKey(debugLabel: 'glassRoot');

  /// The screen, blurred.
  final ui.Image image;

  /// The veil a sheet or dialog lays over the screen, at full strength.
  final Color dim;

  /// How dense the photograph is: a blur this wide needs few pixels.
  static const _scale = 0.5;

  static GlassSnapshot? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassSnapshot>();

  /// Photographs the screen as it is now and blurs it as real glass would
  /// ([blur] as its sigma). Null where it can't (nothing drawn yet, a
  /// debug check): the glass then blurs live, as before. [sharp], it keeps the
  /// screen itself too, for [scope] to hold still.
  static GlassPhoto? capture({required double blur, bool sharp = false}) {
    final root = rootKey.currentContext;
    final box = root?.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.hasSize) return null;
    try {
      final whole = sharp && !kIsWeb
          ? box.toImageSync(pixelRatio: View.of(root!).devicePixelRatio)
          : null;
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
      return GlassPhoto(blurred, whole);
    } on Object {
      return null;
    }
  }

  /// [child], over [photo] (from [capture]) when there is one; the pictures
  /// are let go when the sheet or dialog is.
  ///
  /// With a sharp one, the screen around isn't drawn again while the sheet
  /// comes up: the picture stands in for it, the whole page for the price of
  /// one image. [still]: nor while it's open or on its way out, for a sheet
  /// that can't change the page under it.
  static Widget scope({
    required GlassPhoto? photo,
    required Color dim,
    required Widget child,
    bool still = false,
  }) => photo == null
      ? child
      : _Scope(photo: photo, dim: dim, still: still, child: child);

  @override
  bool updateShouldNotify(GlassSnapshot old) =>
      old.image != image || old.dim != dim;
}

class _Scope extends StatefulWidget {
  const _Scope({
    required this.photo,
    required this.dim,
    required this.still,
    required this.child,
  });
  final GlassPhoto photo;
  final Color dim;
  final bool still;
  final Widget child;

  @override
  State<_Scope> createState() => _ScopeState();
}

class _ScopeState extends State<_Scope> {
  ModalRoute<Object?>? _route;
  Size? _size;

  /// The picture standing in for the screen now, if it is.
  final _standIn = ValueNotifier<ui.Image?>(null);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    if (_route == null) {
      _route = ModalRoute.of(context);
      _size = size;
      if (widget.photo.sharp == null) return;
      _route?.animation?.addStatusListener(_onStatus);
      _later(_hold);
    } else if (size != _size) {
      // Turned, or split in two: it's not that screen anymore.
      _size = size;
      _later(_letGo);
    }
  }

  void _later(VoidCallback change) =>
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) change();
      });

  void _onStatus(AnimationStatus status) {
    if (widget.photo.sharp == null) return;
    switch (status) {
      case AnimationStatus.forward:
        _hold();
      case AnimationStatus.completed || AnimationStatus.reverse:
        widget.still ? _hold() : _letGo();
      case AnimationStatus.dismissed:
        break;
    }
  }

  /// The picture in front, and what's under it not drawn at all.
  void _hold() {
    final sharp = widget.photo.sharp;
    final layers = _route?.overlayEntries;
    if (sharp == null || layers == null || layers.isEmpty) return;
    if (!widget.still && (_route!.animation?.isCompleted ?? true)) {
      return _letGo();
    }
    _standIn.value = sharp;
    layers.first.opaque = true;
  }

  void _letGo() {
    _standIn.value = null;
    final layers = _route?.overlayEntries;
    if (layers != null && layers.isNotEmpty) layers.first.opaque = false;
    widget.photo.dropSharp();
  }

  @override
  void dispose() {
    _route?.animation?.removeStatusListener(_onStatus);
    _standIn.dispose();
    widget.photo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassSnapshot._(
    image: widget.photo.blurred,
    dim: widget.dim,
    child: widget.photo.sharp == null
        ? widget.child
        : _StandIn(
            picture: _standIn,
            dim: widget.dim,
            veil: ModalRoute.of(context)?.animation,
            child: widget.child,
          ),
  );
}

/// How strong the barrier is as the route comes in, eased, as Flutter's is,
/// laid on the picture itself: one layer, not two.
Paint _veiled(Color dim, Animation<double>? veil) {
  final strength = Curves.ease.transform((veil?.value ?? 1).clamp(0.0, 1.0));
  return Paint()
    ..filterQuality = FilterQuality.low
    ..colorFilter = ColorFilter.mode(
      dim.withValues(alpha: dim.a * strength),
      BlendMode.srcATop,
    );
}

/// Draws [image] over the whole screen, wherever [box] is on it.
void _drawOnScreen(
  Canvas canvas,
  RenderBox box,
  Offset offset,
  ui.Image image,
  Paint paint,
) {
  // Lined up with the app as photographed: the root's own space, in
  // logical pixels, whatever moves or scales the glass on the way.
  final root = GlassSnapshot.rootKey.currentContext?.findRenderObject();
  if (root is! RenderBox || !root.attached) return;
  final fromScreen = Matrix4.tryInvert(box.getTransformTo(root));
  if (fromScreen == null) return;
  canvas
    ..translate(offset.dx, offset.dy)
    ..transform(fromScreen.storage)
    ..drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Offset.zero & root.size,
      paint,
    );
}

/// [picture] (while there is one) over the whole screen, then [child].
class _StandIn extends SingleChildRenderObjectWidget {
  const _StandIn({
    required this.picture,
    required this.dim,
    required this.veil,
    super.child,
  });

  final ValueListenable<ui.Image?> picture;
  final Color dim;
  final Animation<double>? veil;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStandIn(picture, dim, veil);
}

class _RenderStandIn extends RenderProxyBox {
  _RenderStandIn(this.picture, this.dim, this.veil);

  final ValueListenable<ui.Image?> picture;
  final Color dim;
  final Animation<double>? veil;
  late final _changes = Listenable.merge([picture, veil]);

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _changes.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _changes.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (picture.value case final image?) {
      context.canvas.save();
      _drawOnScreen(context.canvas, this, offset, image, _veiled(dim, veil));
      context.canvas.restore();
    }
    super.paint(context, offset);
  }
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
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSnapshotGlass(snapshot.image, snapshot.dim, radius, veil);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSnapshotGlass)
      ..image = snapshot.image
      ..dim = snapshot.dim
      ..radius = radius
      ..veil = veil;
  }
}

class _RenderSnapshotGlass extends RenderProxyBox {
  _RenderSnapshotGlass(this._image, this._dim, this._radius, this._veil);

  ui.Image _image;
  set image(ui.Image v) {
    if (identical(v, _image)) return;
    _image = v;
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

  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(offset & size, Radius.circular(_radius)),
      );
    _drawOnScreen(context.canvas, this, offset, _image, _veiled(_dim, _veil));
    context.canvas.restore();
    super.paint(context, offset);
  }
}
