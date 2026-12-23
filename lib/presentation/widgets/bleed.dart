import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// A row that runs across the page to both edges of the screen, inside a
/// list that keeps the page's margins: its first item starts on the margin
/// (give the row [padding]), and the rest go out past the edge instead of
/// being cut where the margin begins.
class Bleed extends StatelessWidget {
  const Bleed({super.key, required this.height, required this.child});

  /// What the row inside keeps at each end.
  static const padding = EdgeInsets.symmetric(horizontal: AppSpacing.page);

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth + padding.horizontal;
        return OverflowBox(minWidth: width, maxWidth: width, child: child);
      },
    ),
  );
}
