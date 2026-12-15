import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/stats/year_review.dart';
import '../../../l10n/l10n.dart';
import '../../state/year_providers.dart';
import '../../widgets/glass/glass.dart';
import 'year_paint.dart';

/// The way into Tu año en Constelar: the year's days as a ring of light,
/// still. On Inicio only in its season (December, and the first half of
/// January for the year that ended); in the profile always, once there's
/// something to tell.
class YearCard extends ConsumerWidget {
  const YearCard({super.key, this.onlyInSeason = false});

  /// Shown only in the year's season (Inicio).
  final bool onlyInSeason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final season = ref.watch(yearSeasonProvider);
    if (onlyInSeason && !season.season) return const SizedBox.shrink();
    final review = ref.watch(yearReviewProvider);
    if (review == null || review.isEmpty) return const SizedBox.shrink();
    return Padding(
      // Its own space below: when it isn't shown, none is left.
      padding: EdgeInsets.only(
        top: onlyInSeason ? 0 : AppSpacing.md,
        bottom: onlyInSeason ? AppSpacing.lg : 0,
      ),
      child: _Card(review: review, ended: review.year < DateTime.now().year),
    );
  }
}

class _Card extends StatefulWidget {
  const _Card({required this.review, required this.ended});
  final YearReview review;
  final bool ended;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  late YearRing _ring = _ringOf(widget.review);

  static YearRing _ringOf(YearReview r) => YearRing(
    t: kAlwaysCompleteAnimation,
    active: r.activeDays,
    length: r.length,
    color: AppColors.astral,
    small: true,
  );

  @override
  void didUpdateWidget(_Card old) {
    super.didUpdateWidget(old);
    if (old.review.activeDays.length != widget.review.activeDays.length ||
        old.review.year != widget.review.year) {
      _ring = _ringOf(widget.review);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final r = widget.review;
    final december =
        DateTime.now().month == 12 && r.year == DateTime.now().year;
    // Its violet leans toward the world shown: it sits among Tsuki's blues
    // or Sunny's golds without looking borrowed from elsewhere.
    final tint = Color.lerp(
      AppColors.astral,
      AmbientPalette.of(context).accent,
      0.35,
    )!;
    return GlassCard(
      tint: tint,
      glow: 0.5,
      onTap: () => context.push('/tu-ano'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 64,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _ring,
                child: Center(
                  child: ShaderMask(
                    shaderCallback: (b) => const LinearGradient(
                      colors: [AppColors.seron, SunnyColors.sol],
                    ).createShader(b),
                    child: Text(
                      '${r.year % 100}'.padLeft(2, '0'),
                      style: AppFonts.display(
                        size: 18,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.yearTitle,
                  style: AppFonts.display(size: AppFontSize.title),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.ended || december
                      ? l.yearCardOpen(r.year)
                      : l.yearSoFar(r.year),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaDim),
        ],
      ),
    );
  }
}
