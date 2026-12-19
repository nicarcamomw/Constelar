import 'package:flutter/painting.dart';

/// Words for the skies' painters: laid out once, at their size on screen,
/// and drawn scaled to whatever the zoom is. A pinch no longer measures
/// every name again at each step.
abstract final class SkyLabels {
  static final _laid = <(InlineSpan, double, int?), TextPainter>{};

  /// [text] laid out at its size on screen (kept while it's asked for).
  static TextPainter of(
    InlineSpan text, {
    double maxWidth = double.infinity,
    int? maxLines,
    TextAlign align = TextAlign.center,
  }) {
    final key = (text, maxWidth, maxLines);
    final known = _laid[key];
    if (known != null) return known;
    if (_laid.length > 900) clear();
    return _laid[key] = TextPainter(
      text: text,
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: maxLines != null ? '…' : null,
    )..layout(maxWidth: maxWidth);
  }

  /// Draws [tp] with its top left at [at], in sky units of [px] each per
  /// screen pixel.
  static void paint(Canvas canvas, TextPainter tp, Offset at, double px) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(px);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }

  static void clear() {
    for (final tp in _laid.values) {
      tp.dispose();
    }
    _laid.clear();
  }
}
