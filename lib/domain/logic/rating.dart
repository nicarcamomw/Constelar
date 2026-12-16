/// A note of 0.5..5, in halves.
abstract final class Rating {
  static const max = 5.0;

  /// [x] on the scale: the nearest half, 0.5..5; null for nothing (or 0).
  static double? of(num? x) {
    if (x == null || x.isNaN || x <= 0) return null;
    return ((x * 2).round() / 2).clamp(0.5, max).toDouble();
  }

  /// "4", "3.5" (with [decimal] as the point: "3,5").
  static String format(double r, {String decimal = '.'}) =>
      r == r.roundToDouble()
      ? r.toInt().toString()
      : r.toStringAsFixed(1).replaceFirst('.', decimal);
}
