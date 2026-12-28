import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../state/live_watch.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/stats/week_review.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/week_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/pressable.dart';
import '../../widgets/rating_icons.dart';
import '../sunny/movies/movie_visuals.dart' show MoviePoster;

/// Tu semana on Inicio: Sunday afternoon, what this ambiente lit from
/// Monday on (its days, its numbers, its light) next to the week before.
/// A swipe puts it away until next Sunday; a tap opens it whole. Nothing
/// when the week here was dark.
class WeekCard extends ConsumerWidget {
  const WeekCard({super.key, required this.ambiente});

  final Ambiente ambiente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watchLive(weekSeasonProvider)) return const SizedBox.shrink();
    final weeks = ref.watchLive(weekReviewProvider);
    if (weeks == null) return const SizedBox.shrink();
    final sunny = ambiente == Ambiente.sunny;
    final side = sunny ? weeks.now.sunny : weeks.now.tsuki;
    if (side.isEmpty) return const SizedBox.shrink();
    final start = weeks.now.start;
    final dismissed = ref.watchLive(weekDismissedProvider);
    if (!dismissed.hasValue || dismissed.value == weekKey(start)) {
      return const SizedBox.shrink();
    }
    final before = sunny ? weeks.before.sunny : weeks.before.tsuki;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Dismissible(
        key: ValueKey('semana-${weekKey(start)}-${ambiente.name}'),
        onDismissed: (_) {
          HapticFeedback.lightImpact();
          dismissWeek(ref, start);
        },
        child: _Card(
          start: start,
          side: side,
          before: before,
          sunny: sunny,
          onTap: () => showGlassSheet<void>(
            context,
            still: true,
            builder: (_) => _WeekSheet(start: start, side: side, sunny: sunny),
          ),
        ),
      ),
    );
  }
}

Color _accentOf(bool sunny) => sunny ? SunnyColors.sol : AppColors.seron;

/// "Del 15 dic al 21 dic": the week's Monday and Sunday.
String _span(BuildContext context, DateTime start) {
  final f = DateFormat.MMMd(Intl.getCurrentLocale());
  return context.l.weekSpan(
    f.format(start),
    f.format(DateTime(start.year, start.month, start.day + 6)),
  );
}

class _Card extends StatelessWidget {
  const _Card({
    required this.start,
    required this.side,
    required this.before,
    required this.sunny,
    required this.onTap,
  });

  final DateTime start;
  final WeekSide side;
  final WeekSide before;
  final bool sunny;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent = _accentOf(sunny);
    final world = sunny ? null : weekHighlightWorld(side);
    final work = sunny ? weekHighlightWork(side) : null;
    return GlassCard(
      tint: accent,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.weekTitle,
                      style: AppFonts.display(size: AppFontSize.titleLg),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _span(context, start),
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
          const SizedBox(height: AppSpacing.md),
          WeekDots(days: side.days, accent: accent),
          const SizedBox(height: AppSpacing.md),
          _Numbers(side: side, sunny: sunny),
          if (world != null || work != null) ...[
            const SizedBox(height: AppSpacing.md),
            _Highlight(world: world, work: work, accent: accent),
          ],
          if (_compare(context, side, before) case (final icon, final text)?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: AppColors.lunaDim),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      text,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The week against the one before, by its hours; nothing when the one
/// before was dark here (there's nothing to weigh it against).
(IconData, String)? _compare(
  BuildContext context,
  WeekSide now,
  WeekSide before,
) {
  if (before.isEmpty) return null;
  final l = context.l;
  // Half an hour either way is the same week.
  final diff = now.hours - before.hours;
  if (diff.abs() < 0.5) return (Icons.trending_flat_rounded, l.weekSame);
  final hours = formatHours(diff.abs().roundToDouble());
  return diff > 0
      ? (Icons.trending_up_rounded, l.weekMore(hours))
      : (Icons.trending_down_rounded, l.weekLess(hours));
}

/// Monday to Sunday, each a dot: lit where the ambiente had progress.
class WeekDots extends StatelessWidget {
  const WeekDots({super.key, required this.days, required this.accent});

  final Set<int> days;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final locale = Intl.getCurrentLocale();
    // 2024-01-01 was a Monday.
    final letters = [
      for (var i = 0; i < 7; i++)
        DateFormat('EEEEE', locale).format(DateTime(2024, 1, 1 + i)),
    ];
    return Semantics(
      label: context.l.weekDaysLit(days.length),
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 7; i++)
              Column(
                children: [
                  Text(
                    letters[i].toUpperCase(),
                    style: AppFonts.ui(
                      size: AppFontSize.micro,
                      weight: FontWeight.w600,
                      color: days.contains(i)
                          ? AppColors.luna
                          : AppColors.lunaFaint,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: days.contains(i) ? accent : null,
                      border: days.contains(i)
                          ? null
                          : Border.all(
                              color: AppColors.lunaFaint.withValues(alpha: 0.6),
                              width: 1.2,
                            ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// What was finished (or seen), the hours, the energy.
class _Numbers extends StatelessWidget {
  const _Numbers({required this.side, required this.sunny});

  final WeekSide side;
  final bool sunny;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final hours = formatHours(
      side.hours >= 1 ? side.hours.roundToDouble() : side.hours,
    );
    return Row(
      children: [
        Expanded(
          child: _Number(
            value: '${side.done}',
            label: sunny ? l.weekSeen(side.done) : l.weekDone(side.done),
          ),
        ),
        Expanded(
          child: _Number(value: hours, label: l.weekHours),
        ),
        Expanded(
          child: _Number(
            value: '${side.energy}',
            label: sunny ? 'Solen' : 'Seron',
            color: _accentOf(sunny),
          ),
        ),
      ],
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          style: AppFonts.display(
            size: AppFontSize.headline,
            weight: FontWeight.w700,
            color: color ?? AppColors.luna,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
          ),
        ),
      ],
    ),
  );
}

/// The week's light: its cover and its name.
class _Highlight extends StatelessWidget {
  const _Highlight({this.world, this.work, required this.accent});

  final Game? world;
  final Movie? work;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final title = world?.title ?? work!.title;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 30,
            height: 40,
            child: world != null
                ? GameCover(game: world!, width: 30)
                : MoviePoster(
                    url: MovieResult.image(work!.poster, 'w185'),
                    title: work!.title,
                    width: 30,
                  ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l.weekHighlight,
                style: AppFonts.ui(
                  size: AppFontSize.micro,
                  weight: FontWeight.w600,
                  color: accent,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tu semana whole: the days, the numbers, and each world crossed (with
/// its hours) or each thing seen; a tap on one opens it.
class _WeekSheet extends StatelessWidget {
  const _WeekSheet({
    required this.start,
    required this.side,
    required this.sunny,
  });

  final DateTime start;
  final WeekSide side;
  final bool sunny;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent = _accentOf(sunny);
    final stars = side.seen.whereType<Game>().toList();
    final seen = side.seen.whereType<Movie>().toList();
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(text, style: AppFonts.label(color: AppColors.lunaDim)),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        children: [
          Text(
            l.weekTitle,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: 2),
          Text(
            '${_span(context, start)} · ${l.weekDaysLit(side.days.length)}',
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaDim,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          WeekDots(days: side.days, accent: accent),
          const SizedBox(height: AppSpacing.lg),
          _Numbers(side: side, sunny: sunny),
          if (stars.isNotEmpty) ...[
            label(l.weekStars),
            for (final g in stars)
              _Line(
                picture: GameCover(game: g, width: 30),
                title: g.title,
                trailing: g.rating == null
                    ? null
                    : _stars(context, g.rating!, accent),
                onTap: () => _open(context, '/juego/${g.id}'),
              ),
          ],
          if (side.worlds.isNotEmpty) ...[
            label(l.weekWorlds),
            for (final w in side.worlds)
              _Line(
                picture: GameCover(game: w.game, width: 30),
                title: w.game.title,
                trailing: Text(
                  formatHours((w.hours * 2).round() / 2),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w600,
                    color: accent,
                  ),
                ),
                onTap: () => _open(context, '/juego/${w.game.id}'),
              ),
          ],
          if (seen.isNotEmpty) ...[
            label(l.weekWatched),
            for (final m in seen)
              _Line(
                picture: MoviePoster(
                  url: MovieResult.image(m.poster, 'w185'),
                  title: m.title,
                  width: 30,
                ),
                title: m.title,
                trailing: m.rating == null
                    ? null
                    : _stars(context, m.rating!, accent),
                onTap: () =>
                    _open(context, '/pelicula/${Uri.encodeComponent(m.id)}'),
              ),
          ],
        ],
      ),
    );
  }

  static Widget _stars(BuildContext context, double rating, Color accent) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 14, color: accent),
          const SizedBox(width: 2),
          Text(
            ratingText(context, rating),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: FontWeight.w600,
            ),
          ),
        ],
      );

  /// Closes the sheet, then opens [route] from where it was.
  static void _open(BuildContext context, String route) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(route);
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.picture,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  final Widget picture;
  final String title;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: AppRadius.chip,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(width: 30, height: 40, child: picture),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(weight: FontWeight.w500),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    ),
  );
}
