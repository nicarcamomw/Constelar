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
import '../../widgets/still_raster.dart';
import 'year_paint.dart';

/// The year's glance on Inicio; null out of its season, or with nothing yet
/// to look back on.
final yearOnHomeProvider = Provider<YearGlance?>((ref) {
  if (!ref.watch(yearSeasonProvider).season) return null;
  final glance = ref.watch(yearGlanceProvider);
  return glance == null || glance.empty ? null : glance;
});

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
    // Only what the card shows: the whole review is the page's.
    final glance = ref.watch(yearGlanceProvider);
    if (glance == null || glance.empty) return const SizedBox.shrink();
    return Padding(
      // Its own space below: when it isn't shown, none is left.
      padding: EdgeInsets.only(
        top: onlyInSeason ? 0 : AppSpacing.md,
        bottom: onlyInSeason ? AppSpacing.lg : 0,
      ),
      child: _Card(glance),
    );
  }
}

/// The same way in, in half a line: beside the year's goals.
class YearTile extends StatelessWidget {
  const YearTile(this.glance, {super.key});
  final YearGlance glance;

  @override
  Widget build(BuildContext context) => _Card(glance, tile: true);
}

class _Card extends StatefulWidget {
  _Card(YearGlance glance, {this.tile = false})
    : year = glance.year,
      active = glance.active;

  final int year;

  /// Its days with light (0 = January 1st).
  final Set<int> active;

  /// In half a line.
  final bool tile;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  late YearRing _ring = _ringOf(widget);

  static YearRing _ringOf(_Card c) => YearRing(
    t: kAlwaysCompleteAnimation,
    active: c.active,
    length: YearReview.lengthOf(c.year),
    color: AppColors.astral,
    small: true,
  );

  @override
  void didUpdateWidget(_Card old) {
    super.didUpdateWidget(old);
    if (old.active.length != widget.active.length || old.year != widget.year) {
      _ring = _ringOf(widget);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final year = widget.year;
    final today = DateTime.now();
    final open = year < today.year || today.month == 12;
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
            dimension: widget.tile ? 48 : 64,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _ring,
                child: Center(
                  // Its light taken once: a mask is a pass of its own on
                  // every frame the screen draws.
                  child: StillRaster(
                    child: ShaderMask(
                      shaderCallback: (b) => const LinearGradient(
                        colors: [AppColors.seron, SunnyColors.sol],
                      ).createShader(b),
                      child: Text(
                        '${year % 100}'.padLeft(2, '0'),
                        style: AppFonts.display(
                          size: widget.tile ? 14 : 18,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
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
                  style: AppFonts.display(
                    size: widget.tile ? AppFontSize.bodyLg : AppFontSize.title,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  open ? l.yearCardOpen(year) : l.yearSoFar(year),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
              ],
            ),
          ),
          if (!widget.tile)
            const Icon(Icons.chevron_right_rounded, color: AppColors.lunaDim),
        ],
      ),
    );
  }
}
