import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';

/// Where a row of cards is, a dot for each: the one in sight drawn out into
/// a line. Only drawn again as it moves, never built.
class PageDots extends StatelessWidget {
  const PageDots({
    super.key,
    required this.count,
    required this.at,
    required this.accent,
  });

  final int count;

  /// The card in sight; between two whole numbers while it moves.
  final ValueListenable<double> at;
  final Color accent;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size(count * _Dots.step + _Dots.longer, _Dots.dot),
      painter: _Dots(count, at, accent),
    ),
  );
}

class _Dots extends CustomPainter {
  _Dots(this.count, this.at, this.accent) : super(repaint: at);

  static const dot = 6.0, step = 12.0, longer = 12.0;

  final int count;
  final ValueListenable<double> at;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    var x = (step - dot) / 2;
    for (var i = 0; i < count; i++) {
      // 1 on its own card, 0 a card away.
      final on = (1 - (at.value - i).abs()).clamp(0.0, 1.0);
      final width = dot + longer * on;
      canvas.drawRRect(
        RRect.fromLTRBR(x, 0, x + width, dot, const Radius.circular(dot / 2)),
        Paint()..color = Color.lerp(AppColors.lunaFaint, accent, on)!,
      );
      x += width + step - dot;
    }
  }

  @override
  bool shouldRepaint(_Dots old) =>
      old.count != count || old.at != at || old.accent != accent;
}
