import 'package:flutter/material.dart';

import '../../domain/logic/rating.dart';

/// A note as the app's language writes it: "4", "3,5" ("3.5" in English).
String ratingText(BuildContext context, double rating) =>
    Rating.format(rating, decimal: decimalMark(context));

/// What the app's language writes before a number's decimals.
String decimalMark(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'es' ? ',' : '.';

/// [value] with one decimal always, as its source shows it: "8,0".
String decimalText(BuildContext context, double value) =>
    value.toStringAsFixed(1).replaceFirst('.', decimalMark(context));

/// One icon lit up to [part] (0..1) from its left, over its dim self.
class PartIcon extends StatelessWidget {
  const PartIcon({
    super.key,
    required this.part,
    required this.icon,
    required this.size,
    required this.color,
    required this.offColor,
    this.offIcon,
  });

  final double part;
  final IconData icon;

  /// Under the lit part; the same icon, dim, if not given.
  final IconData? offIcon;
  final double size;
  final Color color;
  final Color offColor;

  @override
  Widget build(BuildContext context) {
    final lit = Icon(icon, size: size, color: color);
    if (part >= 1) return lit;
    final off = Icon(offIcon ?? icon, size: size, color: offColor);
    if (part <= 0) return off;
    return Stack(
      children: [
        off,
        ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: part,
            child: lit,
          ),
        ),
      ],
    );
  }
}
