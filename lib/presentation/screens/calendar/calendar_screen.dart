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
import '../../widgets/pressable.dart';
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

    // The soonest, large. Then the week ahead and month by month, a card a
    // day; what only has a year or a month, at the end of it. A stretch's
    // name goes before its first.
    final rows = <Widget>[];
    final next = list.firstOrNull;
    final large = next != null && !next.precision.vague;
    if (large) rows.add(_Next(item: next, now: now));
    String? last;
    for (final day in _byDay(large ? list.skip(1) : list)) {
      final u = day.first;
      final name = u.precision.vague
          ? vagueDate(l, u.date, u.precision, now: now)
          : u.daysFrom(now) <= 7
          ? l.calendarWeek
          : toBeginningOfSentenceCase(formatMonth(u.date, now: now));
      if (name != last) {
        rows.add(
          Padding(
            padding: EdgeInsets.only(top: rows.isEmpty ? 0 : AppSpacing.lg),
            child: SectionLabel(name),
          ),
        );
        last = name;
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: _Day(items: day, now: now),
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

/// [list] with what comes the same day together. What has no day yet, each
/// on its own.
Iterable<List<Upcoming>> _byDay(Iterable<Upcoming> list) sync* {
  var day = <Upcoming>[];
  for (final u in list) {
    if (day.isNotEmpty &&
        (u.precision.vague ||
            day.first.precision.vague ||
            !DateUtils.isSameDay(u.date, day.first.date))) {
      yield day;
      day = [];
    }
    day.add(u);
  }
  if (day.isNotEmpty) yield day;
}

/// What each kind is told by.
({IconData icon, String name, Color color}) _kind(
  AppLocalizations l,
  UpcomingKind kind,
) => switch (kind) {
  UpcomingKind.game => (
    icon: Icons.sports_esports_rounded,
    name: l.calendarGame,
    color: AppColors.seron,
  ),
  UpcomingKind.film => (
    icon: Icons.movie_rounded,
    name: l.calendarFilm,
    color: SunnyColors.sol,
  ),
  UpcomingKind.episode => (
    icon: Icons.live_tv_rounded,
    name: l.calendarEpisode,
    color: SunnyColors.sol,
  ),
};

void _open(BuildContext context, Upcoming u) {
  LandingGlow.takeOff(context);
  context.push(
    u.kind == UpcomingKind.game
        ? '/juego/${u.id}'
        : '/pelicula/${Uri.encodeComponent(u.id)}',
  );
}

/// All of it in one breath, for a screen reader.
String _said(AppLocalizations l, Upcoming u, DateTime now) =>
    '${u.title}. ${_kind(l, u.kind).name}. ${upcomingWhen(l, u, now)}'
    '${u.precision.vague ? '' : ', ${formatLongDate(u.date)}'}';

class _Cover extends StatelessWidget {
  const _Cover({required this.item, required this.width});
  final Upcoming item;
  final double width;

  @override
  Widget build(BuildContext context) {
    final u = item;
    final game = u.kind == UpcomingKind.game;
    return BovedaCover(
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
              MovieResult.image(u.cover, width > 60 ? 'w342' : 'w185'),
            ),
      width: width,
      named: false,
      heroTag: game ? 'cover-${u.id}' : 'poster:${u.id}',
    );
  }
}

/// The very next thing to come: its cover large and how long is left.
class _Next extends StatelessWidget {
  const _Next({required this.item, required this.now});
  final Upcoming item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final (:icon, name: kind, :color) = _kind(l, item.kind);
    return Semantics(
      button: true,
      label: _said(l, item, now),
      excludeSemantics: true,
      child: GlassCard(
        tint: color,
        glow: 0.5,
        onTap: () => _open(context, item),
        child: Row(
          children: [
            _Cover(item: item, width: 92),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 15, color: color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          kind.toUpperCase(),
                          style: AppFonts.label(color: color),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    upcomingWhen(l, item, now),
                    style: AppFonts.display(
                      size: AppFontSize.display,
                      color: color,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.title,
                      weight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatLongDate(item.date),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A day, and all it brings.
class _Day extends StatelessWidget {
  const _Day({required this.items, required this.now});

  /// Of the same day.
  final List<Upcoming> items;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final u = items.first;
    final soon = !u.precision.vague && u.daysFrom(now) <= 1;
    final accent = AmbientPalette.of(context).accent;
    final lines = Column(
      children: [for (final u in items) _Line(item: u, now: now)],
    );
    return GlassCard(
      tint: soon ? accent : null,
      glow: soon ? 0.3 : 0,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: u.precision.vague
          ? Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              child: lines,
            )
          : Row(
              children: [
                // The day in full is said with each of its lines.
                ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 60),
                    child: Column(
                      children: [
                        Text(
                          '${u.date.day}',
                          style: AppFonts.display(
                            size: AppFontSize.headline,
                            weight: FontWeight.w700,
                            color: soon ? accent : AppColors.luna,
                          ),
                        ),
                        Text(
                          DateFormat.E(Intl.getCurrentLocale())
                              .format(u.date)
                              .replaceAll('.', '')
                              .toUpperCase(),
                          style: AppFonts.label(),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: lines),
              ],
            ),
    );
  }
}

/// One of the things of a day.
class _Line extends StatelessWidget {
  const _Line({required this.item, required this.now});
  final Upcoming item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final u = item;
    final (:icon, name: kind, :color) = _kind(l, u.kind);
    return Semantics(
      button: true,
      label: _said(l, u, now),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.card - 6,
        onTap: () => _open(context, u),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              _Cover(item: u, width: 44),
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
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(icon, size: 14, color: color),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            // Past a month the day beside it already says it.
                            u.precision.vague || u.daysFrom(now) > 31
                                ? kind
                                : '$kind · ${upcomingWhen(l, u, now)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaDim,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.lunaFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
