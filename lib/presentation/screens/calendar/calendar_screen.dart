import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/estrenos.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/estrenos_providers.dart';
import '../../state/library_providers.dart';
import '../../state/boveda_providers.dart' show BovedaItem;
import '../../widgets/arrive.dart';
import '../../widgets/boveda/boveda_pieces.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/hero_flight.dart';
import '../../widgets/sky/starfield.dart';

/// How far off a day is, in words: "Hoy", "Mañana", "En 5 días"; past a
/// month, the day itself.
String upcomingWhen(AppLocalizations l, Upcoming u, DateTime now) {
  if (u.precision.vague) return vagueDate(l, u.date, u.precision, now: now);
  return switch (u.daysFrom(now)) {
    0 => l.calendarToday,
    1 => l.calendarTomorrow,
    final n when n <= 31 => l.calendarInDays(n),
    _ => formatDay(u.date, now: now),
  };
}

/// What the Controller is waiting for, by day: games, films and the next
/// episodes of their series, of both skies.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final list = ref.watch(upcomingProvider);
    ref.watch(todayProvider);
    final now = ref.read(clockProvider)();
    final palette = AmbientPalette.of(context);

    // The week ahead first, then month by month; what only has a year or a
    // month, at the end of it. A stretch's name goes before its first.
    final rows = <Widget>[];
    String? last;
    for (final u in list) {
      final name = u.precision.vague
          ? vagueDate(l, u.date, u.precision, now: now)
          : u.daysFrom(now) <= 7
          ? l.calendarWeek
          : toBeginningOfSentenceCase(formatMonth(u.date, now: now));
      if (name != last) {
        rows.add(
          Padding(
            padding: EdgeInsets.only(top: last == null ? 0 : AppSpacing.lg),
            child: SectionLabel(name),
          ),
        );
        last = name;
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: _Row(item: u, now: now),
        ),
      );
    }
    final padding = EdgeInsets.fromLTRB(
      AppSpacing.page,
      TabTopPage.topOf(context),
      AppSpacing.page,
      MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
    );
    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 23),
          if (list.isEmpty)
            ListView(padding: padding, children: const [_Nothing()])
          else
            // Each made as it comes near (a month of twenty all at once cut
            // the scroll), and the next ones on the quiet frames.
            SettledFlights(
              child: AheadOfScroll(
                reach: 1400,
                step: 280,
                builder: (context, ahead) => ListView.builder(
                  scrollCacheExtent: ahead,
                  padding: padding,
                  itemCount: rows.length,
                  itemBuilder: (context, i) => Center(
                    child: ConstrainedBox(
                      // On a tablet, rows of a width the eye can cross.
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: rows[i],
                    ),
                  ),
                ),
              ),
            ),
          TopScrim(color: palette.background, firm: true),
          ScreenTopBar(title: l.calendarTitle),
        ],
      ),
    );
  }
}

/// Nothing with a day yet: what would be here, and where to look for it.
class _Nothing extends StatelessWidget {
  const _Nothing();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final palette = AmbientPalette.of(context);
    return GlassCard(
      child: Column(
        children: [
          Icon(Icons.event_rounded, size: 34, color: palette.accent),
          const SizedBox(height: AppSpacing.md),
          Text(
            l.calendarEmpty,
            textAlign: TextAlign.center,
            style: AppFonts.display(size: AppFontSize.titleLg),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.calendarEmptyBody,
            textAlign: TextAlign.center,
            style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
          ),
          const SizedBox(height: AppSpacing.lg),
          BovedaButton(
            ambiente: palette.ambiente,
            icon: Icons.explore_rounded,
            label: l.navExplore,
            onPressed: () => context.go('/explorar'),
          ),
        ],
      ),
    );
  }
}

/// A day, and what it brings.
class _Row extends StatelessWidget {
  const _Row({required this.item, required this.now});
  final Upcoming item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final u = item;
    final game = u.kind == UpcomingKind.game;
    final color = game ? AppColors.seron : SunnyColors.sol;
    final locale = Intl.getCurrentLocale();
    final soon = u.daysFrom(now) <= 1;
    final (icon, kind) = switch (u.kind) {
      UpcomingKind.game => (Icons.sports_esports_rounded, l.calendarGame),
      UpcomingKind.film => (Icons.movie_rounded, l.calendarFilm),
      UpcomingKind.episode => (Icons.live_tv_rounded, l.calendarEpisode),
    };
    final when = upcomingWhen(l, u, now);
    return Semantics(
      button: true,
      label:
          '${u.title}. $kind. $when'
          '${u.precision.vague ? '' : ', ${formatLongDate(u.date)}'}',
      excludeSemantics: true,
      child: GlassCard(
        tint: soon ? color : null,
        glow: soon ? 0.4 : 0,
        padding: const EdgeInsets.all(AppSpacing.md),
        onTap: () {
          LandingGlow.takeOff(context);
          context.push(
            game ? '/juego/${u.id}' : '/pelicula/${Uri.encodeComponent(u.id)}',
          );
        },
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44),
              child: u.precision.vague
                  ? Icon(Icons.event_rounded, color: color)
                  : Column(
                      children: [
                        Text(
                          '${u.date.day}',
                          style: AppFonts.display(
                            size: AppFontSize.headline,
                            weight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                        Text(
                          DateFormat.E(locale)
                              .format(u.date)
                              .replaceAll('.', '')
                              .toUpperCase(),
                          style: AppFonts.label(),
                        ),
                      ],
                    ),
            ),
            const SizedBox(width: AppSpacing.md),
            BovedaCover(
              item: game
                  ? BovedaItem.game(
                      Game(
                        id: u.id,
                        title: u.title,
                        status: GameStatus.pendiente,
                        coverUrl: u.cover,
                        addedAt: u.date,
                        updatedAt: u.date,
                      ),
                    )
                  : BovedaItem.poster(
                      u.title,
                      MovieResult.image(u.cover, 'w185'),
                    ),
              width: 44,
              heroTag: game ? 'cover-${u.id}' : 'poster:${u.id}',
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    u.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.bodyLg,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(icon, size: 14, color: AppColors.lunaFaint),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          // Past a month the day beside it already says it.
                          u.precision.vague || u.daysFrom(now) > 31
                              ? kind
                              : '$kind · $when',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: soon ? color : AppColors.lunaDim,
                            weight: soon ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
          ],
        ),
      ),
    );
  }
}
