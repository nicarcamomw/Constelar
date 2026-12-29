import 'package:flutter/material.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/release_day.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass.dart';
import '../library/status_arc.dart' show ArcFinger, ArcHold;
import '../loading_block.dart';
import '../net_image.dart';
import '../pressable.dart';

/// A title of a ranking: its place written large, standing behind the edge
/// of its poster.
class RankedTile extends StatelessWidget {
  const RankedTile({
    super.key,
    required this.rank,
    required this.pictureHeight,
    required this.child,
  });

  /// How tall its poster is: the number stands on the poster's foot.
  final double pictureHeight;

  /// From 1.
  final int rank;

  /// Its poster or cover, as in any other row.
  final Widget child;

  /// How much of the number shows beside the poster; ten has two figures.
  static double _lead(int rank) => rank < 10 ? 46 : 82;

  static double width(int rank, double tile) => _lead(rank) + tile;

  @override
  Widget build(BuildContext context) {
    final lead = _lead(rank);
    return LayoutBuilder(
      builder: (context, c) {
        final tile = c.maxWidth - lead;
        return Stack(
          children: [
            PositionedDirectional(
              start: 0,
              top: 0,
              // Standing on the poster's foot, a bit of it behind.
              width: lead + tile * 0.16,
              height: pictureHeight,
              child: Semantics(
                label: context.l.exploreRank(rank),
                excludeSemantics: true,
                child: _Number(rank),
              ),
            ),
            PositionedDirectional(
              start: lead,
              top: 0,
              bottom: 0,
              width: tile,
              child: child,
            ),
          ],
        );
      },
    );
  }
}

/// The number: an outline of the world's light, dim inside.
class _Number extends StatelessWidget {
  const _Number(this.rank);
  final int rank;

  static const _size = 104.0;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    Text figure(Paint paint) => Text(
      '$rank',
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      // A drawing more than a word: large letters don't make it larger.
      textScaler: TextScaler.noScaling,
      style: AppFonts.display(
        size: _size,
        weight: FontWeight.w700,
        letterSpacing: -12,
        foreground: paint,
      ).copyWith(height: 1),
    );
    const box = Rect.fromLTWH(0, 0, _size, _size);
    return Align(
      alignment: AlignmentDirectional.bottomStart,
      child: SizedBox(
        height: _size * 0.92,
        child: OverflowBox(
          alignment: AlignmentDirectional.bottomStart,
          maxWidth: _size * 2,
          maxHeight: _size,
          child: Stack(
            children: [
              figure(
                Paint()
                  ..shader = LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.accent.withValues(alpha: 0.34),
                      palette.background.withValues(alpha: 0.7),
                    ],
                  ).createShader(box),
              ),
              figure(
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 2
                  ..strokeJoin = StrokeJoin.round
                  ..shader = LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.accent,
                      palette.accentDeep.withValues(alpha: 0.55),
                    ],
                  ).createShader(box),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// When something still to come does: the day as it's written, how long
/// until then, and which comes first. One of which only the year or the
/// quarter is known says that, and counts no days.
class Coming {
  Coming._(this.day, this.precision, this._days, this._year);

  factory Coming(
    DateTime? date, {
    int? year,
    DatePrecision precision = DatePrecision.day,
    required DateTime now,
  }) {
    if (date == null) return Coming._(null, precision, null, year);
    // Lists don't say how well a day is known: the last one of a quarter is
    // how the stores write "sometime in it".
    final guess =
        precision == DatePrecision.day &&
            (date.month == 3 && date.day == 31 ||
                date.month == 6 && date.day == 30 ||
                date.month == 9 && date.day == 30)
        ? DatePrecision.quarter
        : precision;
    return Coming._(
      date,
      guess,
      // As dates: a day the clocks change isn't a whole one.
      DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(DateTime.utc(now.year, now.month, now.day)).inDays,
      year,
    );
  }

  final DateTime? day;
  final DatePrecision precision;
  final int? _days, _year;

  /// Already out: not one of these.
  bool get gone => _days != null && _days < 0;

  /// The soonest first; what has no day, last.
  int compareTo(Coming other) {
    int at(Coming c) =>
        (c._days ?? 100000) + (c.day != null && c.precision.vague ? 1 : 0);
    return at(this).compareTo(at(other));
  }

  String? line(AppLocalizations l, DateTime now) => switch (day) {
    null => _year == null ? null : '$_year',
    final d when precision.vague => vagueDate(l, d, precision, now: now),
    final d => formatDay(d, now: now),
  };

  String? countdown(AppLocalizations l) => switch (_days) {
    null => null,
    _ when precision.vague => null,
    0 => l.calendarToday,
    1 => l.calendarTomorrow,
    final n => l.calendarInDays(n),
  };
}

/// What's still to come: a wide card, its day and how long until it said
/// larger than anything else.
class ComingCard extends StatefulWidget {
  const ComingCard({
    super.key,
    required this.cover,
    required this.title,
    required this.day,
    required this.countdown,
    required this.onTap,
    required this.onHold,
    this.mark,
    this.onLongPress,
    this.hint,
  });

  static const width = 250.0;

  /// The cover's width, and how tall the card is around it.
  static const coverWidth = 84.0;
  static double height(double cover) => cover + AppSpacing.md * 2;

  final Widget cover;
  final String title;
  final String? day;
  final String? countdown;
  final VoidCallback onTap;
  final void Function(Rect from, ArcFinger finger) onHold;

  /// Where it stands in the library, if it's there.
  final Widget? mark;
  final VoidCallback? onLongPress;
  final String? hint;

  /// Its shape while it comes.
  static Widget waiting(double cover) =>
      LoadingBlock(width: width, height: height(cover), radius: AppRadius.card);

  @override
  State<ComingCard> createState() => _ComingCardState();
}

class _ComingCardState extends State<ComingCard> {
  final _cover = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    final ComingCard(:day, :countdown, :mark) = widget;
    return Semantics(
      button: true,
      label: [widget.title, ?day, ?countdown].join(', '),
      hint: widget.hint,
      onLongPress: widget.onLongPress,
      excludeSemantics: true,
      child: ArcHold(
        aspect: 2 / 3,
        cover: _cover,
        onOpen: widget.onHold,
        child: GlassCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          onTap: widget.onTap,
          child: Row(
            children: [
              KeyedSubtree(key: _cover, child: widget.cover),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FittedBox(
                  // Large letters: all of it a little smaller, never cut.
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width:
                        ComingCard.width -
                        ComingCard.coverWidth -
                        AppSpacing.md * 3,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                day ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.display(
                                  size: countdown == null
                                      ? AppFontSize.title
                                      : AppFontSize.headline,
                                  color: accent,
                                ),
                              ),
                            ),
                            ?mark,
                          ],
                        ),
                        if (countdown != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              color: accent.withValues(alpha: 0.14),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 3,
                              ),
                              child: Text(
                                countdown,
                                style: AppFonts.ui(
                                  size: AppFontSize.caption,
                                  weight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Over "Porque te gustó": what it starts from, its own picture behind its
/// name, and the way to its page.
class LikedBanner extends StatelessWidget {
  const LikedBanner({
    super.key,
    required this.title,
    required this.cover,
    required this.art,
    required this.onTap,
  });

  final String title;
  final Widget cover;

  /// Its wide picture; none, the world's own light.
  final String? art;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final palette = AmbientPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Semantics(
        header: true,
        button: true,
        label: l.exploreBecause(title),
        excludeSemantics: true,
        child: Pressable(
          radius: AppRadius.card,
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [palette.raised, palette.deep],
                      ),
                    ),
                  ),
                ),
                if (art case final art?)
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, c) => NetImage(
                        url: art,
                        decodeWidth:
                            (c.maxWidth *
                                    MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        alignment: const Alignment(0, -0.3),
                      ),
                    ),
                  ),
                // Dark where the words are, clear toward the picture.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        colors: [
                          palette.background.withValues(alpha: 0.92),
                          palette.background.withValues(alpha: 0.72),
                          palette.background.withValues(alpha: 0.2),
                        ],
                        stops: const [0, 0.55, 1],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      cover,
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.favorite_rounded,
                                  size: 13,
                                  color: palette.accent,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    l.exploreBecauseShort,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.ui(
                                      size: AppFontSize.caption,
                                      weight: FontWeight.w600,
                                      color: palette.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.display(
                                size: AppFontSize.titleLg,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.lunaDim,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
