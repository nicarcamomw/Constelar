import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import 'glass/glass.dart';
import 'rating_icons.dart';

/// "Your rating" on a ficha: the note in numbers on the left, and the row
/// that gives it (suns for a film, moons for a world) on the right.
class RatingCard extends StatelessWidget {
  const RatingCard({
    super.key,
    required this.label,
    required this.rating,
    required this.color,
    required this.child,
  });

  final String label;
  final double? rating;
  final Color color;

  /// The icons to touch.
  final Widget child;

  @override
  Widget build(BuildContext context) => GlassCard(
    tint: color,
    glow: 0.2,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label.toUpperCase(), style: AppFonts.label()),
              // The note in numbers, halves and all.
              _RatingNumber(rating: rating, color: color),
            ],
          ),
        ),
        child,
      ],
    ),
  );
}

/// The note in numbers: it counts to the new note in halves and lights
/// as its icons do, from dim through a flash near white to their color.
/// Cleared, it fades out.
class _RatingNumber extends StatelessWidget {
  const _RatingNumber({required this.rating, required this.color});
  final double? rating;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final r = rating;
    final flash = Color.lerp(color, Colors.white, 0.7)!;
    return AnimatedSize(
      duration: AppMotion.normal,
      curve: AppMotion.move,
      alignment: Alignment.topLeft,
      // The number shows whole while the room for it opens: it lights in.
      clipBehavior: Clip.none,
      child: r == null
          ? const SizedBox(width: double.infinity)
          : TweenAnimationBuilder<double>(
              tween: Tween(end: r),
              duration: const Duration(milliseconds: 420),
              curve: AppMotion.enter,
              builder: (context, shown, _) => TweenAnimationBuilder<double>(
                // A new note lights again from dim.
                key: ValueKey(r),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                builder: (context, t, _) {
                  // Dim to the flash by 45 %, then down to the icons' color.
                  final lit = t < 0.45
                      ? Color.lerp(
                          AppColors.lunaFaint,
                          flash,
                          Curves.easeOut.transform(t / 0.45),
                        )!
                      : Color.lerp(
                          flash,
                          color,
                          Curves.easeInOut.transform((t - 0.45) / 0.55),
                        )!;
                  final glow = t < 0.45
                      ? t / 0.45
                      : 1 - (t - 0.45) / 0.55 * 0.6;
                  return Text(
                    ratingText(context, (shown * 2).round() / 2),
                    style: AppFonts.display(size: AppFontSize.title, color: lit)
                        .copyWith(
                          shadows: [
                            Shadow(
                              color: color.withValues(alpha: 0.55 * glow),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                  );
                },
              ),
            ),
    );
  }
}

/// "Write a review" on a ficha, the same in both skies: only the color is
/// each one's. It starts on the card's own line, with its words.
class WriteReview extends StatelessWidget {
  const WriteReview({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(Icons.rate_review_rounded, size: 18, color: color),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Text(
          label,
          style: AppFonts.ui(color: color, weight: FontWeight.w600),
        ),
      ),
    ],
  );
}
