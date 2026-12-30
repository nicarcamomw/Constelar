import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Its child moved by [fraction] of its own size, as a
/// [FractionalTranslation], but only ever by whole pixels of the phone.
///
/// The GPU keeps each letter drawn once for every quarter of a pixel it may
/// fall on: a page sliding across by fractions had all of its letters drawn
/// again up to four times, on the first frames of its first coming in (20 to
/// 40 ms each on a phone). By whole pixels they're always the ones it rests
/// with; and so close together the eye can't tell.
class WholePixels extends SingleChildRenderObjectWidget {
  const WholePixels({super.key, required this.fraction, super.child});

  final Offset fraction;

  @override
  RenderWholePixels createRenderObject(BuildContext context) =>
      RenderWholePixels(fraction, MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(
    BuildContext context,
    RenderWholePixels renderObject,
  ) => renderObject
    ..fraction = fraction
    ..pixels = MediaQuery.devicePixelRatioOf(context);
}

class RenderWholePixels extends RenderProxyBox {
  RenderWholePixels(this._fraction, this._pixels);

  Offset _fraction;
  set fraction(Offset value) {
    if (value == _fraction) return;
    _fraction = value;
    _moved();
  }

  /// Of the phone, to one of the app's.
  double _pixels;
  set pixels(double value) {
    if (value == _pixels) return;
    _pixels = value;
    _moved();
  }

  void _moved() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  /// How far it's moved now.
  Offset get shift => Offset(
    (_fraction.dx * size.width * _pixels).roundToDouble() / _pixels,
    (_fraction.dy * size.height * _pixels).roundToDouble() / _pixels,
  );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child case final child?) context.paintChild(child, offset + shift);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final Offset(:dx, :dy) = shift;
    transform.translateByDouble(dx, dy, 0, 1);
  }

  /// Touched where it's seen, also past its own place.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: shift,
        position: position,
        hitTest: (result, at) => super.hitTestChildren(result, position: at),
      );
}

/// A [SlideTransition] by whole pixels (see [WholePixels]), for what has
/// words on it.
class WholePixelSlide extends AnimatedWidget {
  const WholePixelSlide({
    super.key,
    required Animation<Offset> position,
    required this.child,
  }) : super(listenable: position);

  final Widget child;

  @override
  Widget build(BuildContext context) => WholePixels(
    fraction: (listenable as Animation<Offset>).value,
    child: child,
  );
}
