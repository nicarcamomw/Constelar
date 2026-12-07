import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// One clock for every loading block on screen: a single ticker, running
/// only while some block shows, so twenty posters loading cost one
/// animation, not twenty.
class _ShimmerClock extends ChangeNotifier {
  _ShimmerClock._();
  static final instance = _ShimmerClock._();

  /// One sweep, in seconds.
  static const period = 1.4;

  Ticker? _ticker;
  double t = 0;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _ticker ??= Ticker((elapsed) {
      t = (elapsed.inMicroseconds / 1e6 / period) % 1;
      notifyListeners();
    })..start();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      _ticker?.dispose();
      _ticker = null;
    }
  }
}

/// "Loading": a grey ("plomo") block with a soft light sweeping across, in
/// the shape of what's coming. No letters, no spinner. Only its own paint
/// repaints as the light moves.
class LoadingBlock extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    // Still where animations are off, and in widget tests (which wait for
    // the screen to settle, forever with an endless sweep).
    final still =
        !animate || MediaQuery.maybeDisableAnimationsOf(context) == true;
    return SizedBox(
      width: width,
      height: height,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ShimmerPainter(
            radius: radius,
            circle: shape == BoxShape.circle,
            clock: still ? null : _ShimmerClock.instance,
          ),
        ),
      ),
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter({required this.radius, required this.circle, this.clock})
    : super(repaint: clock);

  final double radius;
  final bool circle;
  final _ShimmerClock? clock;

  static const _base = Color(0x1FFFFFFF);
  static const _light = Color(0x33FFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = circle
        ? RRect.fromRectAndRadius(rect, Radius.circular(size.shortestSide / 2))
        : RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()..color = _base;
    final t = clock?.t;
    if (t != null) {
      // The light crosses from a little before the left edge to a little
      // past the right one, on a slant.
      final w = size.width;
      final x = -w + t * w * 3;
      paint.shader = LinearGradient(
        colors: const [_base, _light, _base],
        stops: const [0, 0.5, 1],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        transform: const GradientRotation(0.35),
      ).createShader(Rect.fromLTWH(x, 0, w, size.height));
    }
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_ShimmerPainter old) =>
      old.radius != radius || old.circle != circle || old.clock != clock;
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
