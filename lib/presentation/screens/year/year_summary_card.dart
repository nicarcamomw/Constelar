import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/remote/cover_cache.dart';
import '../../../domain/stats/year_review.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/game/game_visuals.dart' show heroCoverUrl;
import '../../widgets/rating_icons.dart';
import '../../widgets/share_card.dart';

/// What the year's cards are on: from Tsuki's night to Sunny's.
const yearCardGround = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF141033), AppColors.vacio, Color(0xFF1A0D10)],
  stops: [0, 0.55, 1],
);

/// The year in one picture, 9 by 16: the best of each world, side by side,
/// and what it all came to. What's shared is exactly this.
class YearSummaryCard extends StatelessWidget {
  const YearSummaryCard({super.key, required this.r});
  final YearReview r;

  /// Whether [r] has enough for a card of its own: a best of the year, or
  /// hours in either world.
  static bool tells(YearReview r) =>
      r.bestWorld != null ||
      r.bestWork != null ||
      r.hours >= 2 ||
      r.minutes >= 120;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final number = NumberFormat.decimalPattern(Intl.getCurrentLocale());
    final world = r.bestWorld;
    final work = r.bestWork;
    return LayoutBuilder(
      builder: (context, box) {
        final k = box.maxWidth / 320;
        // One alone has the room of both.
        final each = world != null && work != null ? 126.0 : 180.0;
        final stats = [
          if (r.hours >= 2)
            (r.hours.round(), l.yearCardPlayed, AppColors.seron),
          if (r.minutes >= 120)
            ((r.minutes / 60).round(), l.yearCardWatched, SunnyColors.sol),
          if (r.longestStreak > 1)
            (r.longestStreak, l.yearCardStreak, AppColors.astral),
        ];
        final lines = [
          if (r.genre case final g?)
            (Icons.auto_awesome_rounded, l.genre(g), AppColors.seron),
          if (r.director case final d?)
            (Icons.movie_creation_outlined, d, SunnyColors.sol),
        ];
        return DecoratedBox(
          decoration: const BoxDecoration(gradient: yearCardGround),
          child: CustomPaint(
            painter: ShareDust(AppColors.astral, k),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24 * k, 54 * k, 24 * k, 36 * k),
              child: Column(
                children: [
                  Text(
                    l.yearShareText(r.year),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: AppFonts.display(
                      size: 24 * k,
                      weight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 20 * k),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (world != null)
                          _Winner(
                            k: k,
                            width: each,
                            kicker: l.yearCardWorld,
                            title: world.title,
                            cover:
                                heroCoverUrl(world.coverUrl) ?? world.coverUrl,
                            rating: world.rating,
                            icon: Icons.bedtime_rounded,
                            color: AppColors.seron,
                          ),
                        if (world != null && work != null)
                          SizedBox(width: 18 * k),
                        if (work != null)
                          _Winner(
                            k: k,
                            width: each,
                            kicker: work.isSeries
                                ? l.yearCardSeries
                                : l.yearCardMovie,
                            title: work.title,
                            cover: MovieResult.image(work.poster, 'w500'),
                            rating: work.rating,
                            icon: Icons.wb_sunny_rounded,
                            color: SunnyColors.sol,
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 18 * k),
                  Row(
                    children: [
                      for (final (n, label, color) in stats)
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                number.format(n),
                                maxLines: 1,
                                style: AppFonts.display(
                                  size: 26 * k,
                                  weight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.ui(
                                  size: 10.5 * k,
                                  color: AppColors.lunaDim,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  for (final (icon, text, color) in lines) ...[
                    SizedBox(height: 10 * k),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 13 * k, color: color),
                        SizedBox(width: 7 * k),
                        Flexible(
                          child: Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(
                              size: 12 * k,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 22 * k),
                  ShareMark(
                    icon: Icons.auto_awesome_rounded,
                    color: AppColors.astral,
                    k: k,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The best of the year in one of the worlds: its cover, lit, its name and
/// its note.
class _Winner extends StatelessWidget {
  const _Winner({
    required this.k,
    required this.width,
    required this.kicker,
    required this.title,
    required this.cover,
    required this.rating,
    required this.icon,
    required this.color,
  });

  final double k;

  /// Of the card's 320.
  final double width;
  final String kicker;
  final String title;
  final String? cover;
  final double? rating;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width * k,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: AspectRatio(
            // Both alike, side by side: a game's cover is a hair wider.
            aspectRatio: 2 / 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10 * k),
                color: Color.lerp(AppColors.vacio, color, 0.18),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.45),
                    blurRadius: 28 * k,
                    spreadRadius: -6 * k,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10 * k),
                child: cover == null
                    ? Icon(icon, size: 34 * k, color: color)
                    : CachedNetworkImage(
                        imageUrl: cover!,
                        cacheManager: coverCache,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        fadeInDuration: Duration.zero,
                        errorWidget: (_, _, _) =>
                            Icon(icon, size: 34 * k, color: color),
                      ),
              ),
            ),
          ),
        ),
        SizedBox(height: 10 * k),
        Text(
          kicker.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(
            size: 8.5 * k,
            weight: FontWeight.w700,
            letterSpacing: 1 * k,
            color: color,
          ),
        ),
        SizedBox(height: 3 * k),
        // Two lines' room always: the covers stay level.
        SizedBox(
          height: 32 * k,
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: 13 * k,
              weight: FontWeight.w700,
              height: 1.2,
            ),
          ),
        ),
        if (rating case final note?) ...[
          SizedBox(height: 4 * k),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12 * k, color: color),
              SizedBox(width: 4 * k),
              Text(
                ratingText(context, note),
                style: AppFonts.display(
                  size: 14 * k,
                  weight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}
