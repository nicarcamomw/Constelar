import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// One clock for every loading block on screen: a single ticker, running
/// only while some block is in sight, so twenty posters loading cost one
/// animation, not twenty, and a tab built ahead with its blocks waiting
/// costs none: left running for those, it asked for every frame the screen
/// has, all the while Inicio was open.
class _ShimmerClock extends ChangeNotifier {
  _ShimmerClock._();
  static final instance = _ShimmerClock._();

  /// One sweep, in seconds.
  static const period = 1.4;

  Ticker? _ticker;
  double t = 0;

  /// One clock for when each block came, so it knows how long it's shown.
  static final since = Stopwatch()..start();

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
///
/// It only shows once the wait is long enough to notice: for its first
/// moment it's nothing, then it comes up softly. What comes quickly (a
/// title from the phone, a poster already on disk) arrives on its own,
/// with no grey flashing before it.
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
  final _born = _ShimmerClock.since.elapsedMicroseconds;

  @override
  Widget build(BuildContext context) {
    // Still where animations are off, out of sight (a tab built ahead), and
    // in widget tests (which wait for the screen to settle, forever with an
    // endless sweep): there it's simply there.
    final still =
        !LoadingBlock.animate ||
        !TickerMode.valuesOf(context).enabled ||
        MediaQuery.maybeDisableAnimationsOf(context) == true;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ShimmerPainter(
            radius: widget.radius,
            circle: widget.shape == BoxShape.circle,
            clock: still ? null : _ShimmerClock.instance,
            born: _born,
          ),
        ),
      ),
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter({
    required this.radius,
    required this.circle,
    required this.born,
    this.clock,
  }) : super(repaint: clock);

  final double radius;
  final bool circle;
  final _ShimmerClock? clock;

  /// When its block came, on [_ShimmerClock.since].
  final int born;

  static const _base = Color(0x1FFFFFFF);
  static const _light = Color(0x33FFFFFF);

  /// How much of it shows yet (0..1): nothing for a moment, then rising.
  double get _shown {
    if (clock == null) return 1;
    final age = _ShimmerClock.since.elapsedMicroseconds - born;
    final wait = LoadingBlock.wait.inMicroseconds;
    if (age <= wait) return 0;
    return ((age - wait) / LoadingBlock.rise.inMicroseconds).clamp(0.0, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final shown = _shown;
    if (shown == 0) return;
    final rect = Offset.zero & size;
    final rrect = circle
        ? RRect.fromRectAndRadius(rect, Radius.circular(size.shortestSide / 2))
        : RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()..color = _base.withValues(alpha: _base.a * shown);
    final t = clock?.t;
    if (t != null) {
      // The light crosses from a little before the left edge to a little
      // past the right one, on a slant.
      final w = size.width;
      final x = -w + t * w * 3;
      paint.shader = LinearGradient(
        colors: [
          _base.withValues(alpha: _base.a * shown),
          _light.withValues(alpha: _light.a * shown),
          _base.withValues(alpha: _base.a * shown),
        ],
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
