import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_guide.dart';
import '../../../domain/logic/logros.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/logro_row.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/sky/starfield.dart';
import 'camino_sheets.dart' show CaminoButton;
import 'game_detail_screen.dart' show editGamePlatform;
import 'logros_card.dart';

/// All of a game's achievements: a tap marks each as got. Those of the story
/// that weren't reached stay under a veil until they're asked for.
class LogrosScreen extends ConsumerWidget {
  const LogrosScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kept = ref.watch(gameProvider(id));
    final game = kept.value;
    final igdbId = game?.igdbId;
    final asked = igdbId == null ? null : ref.watch(gameGuideProvider(igdbId));
    final guide = asked?.value;
    // Picked here, a platform without them leaves only that to say.
    final standing = game == null || guide == null
        ? null
        : LogrosStanding(game, guide);
    // No longer there, or nobody knows its achievements.
    if (game == null && kept.hasValue ||
        game != null &&
            LogrosList.any(game.platform) &&
            (asked == null ||
                asked.hasValue && (standing == null || standing.total == 0))) {
      return const GonePage();
    }
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: CoverTone(
        url: game?.coverUrl,
        ground: AppColors.vacio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Starfield(seed: 11),
            if (standing != null)
              // Another platform's is another list.
              _All(key: ValueKey(standing.game.platform), standing: standing),
            const TopScrim(firm: true),
            ScreenTopBar(
              title: standing?.list.trophies ?? false
                  ? context.l.logrosTrophies
                  : context.l.logrosTitle,
            ),
          ],
        ),
      ),
    );
  }
}

enum _Show { all, left, story, missable }

class _All extends ConsumerStatefulWidget {
  const _All({super.key, required this.standing});
  final LogrosStanding standing;

  @override
  ConsumerState<_All> createState() => _AllState();
}

class _AllState extends ConsumerState<_All> {
  var _show = _Show.all;

  /// Those whose veil was lifted.
  final _seen = <String>{};

  /// What [_show] leaves. Under "left", one marked just now stays in its
  /// place: a slip is taken back there.
  final _marked = <String>{};

  /// Those under a veil as the list was made: after the rest, and there
  /// they stay when it's lifted or they're marked.
  late var _last = _veiled();

  Set<String> _veiled() => {
    for (final x in widget.standing.list.all)
      if (widget.standing.veiled(x) && !_seen.contains(x.id)) x.id,
  };

  bool _fits(_Show show, Logro l) => switch (show) {
    _Show.all => true,
    _Show.left => !widget.standing.got(l) || _marked.contains(l.id),
    _Show.story => l.story,
    _Show.missable => l.missable,
  };

  /// What its platform changes of the list, if it does.
  static String? _note(AppLocalizations l, LogrosStanding s) {
    final on = s.game.platform;
    if (on == null) return null;
    if (!LogrosList.any(on)) return l.logrosNone(l.platform(on));
    return s.list.borrowed
        ? l.logrosBorrowed(switch (s.list.from) {
            LogrosFrom.playstation => 'PlayStation',
            LogrosFrom.steam => 'Steam',
          }, l.platform(on))
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = widget.standing;
    final game = s.game;
    final now = ref.watch(todayProvider);
    final color = CoverTone.of(context, AppColors.seron);
    final counts = {
      for (final show in _Show.values)
        show: s.list.all
            .where((x) => show == _Show.left ? !s.got(x) : _fits(show, x))
            .length,
    };
    final chips = {
      _Show.all: l.logrosShowAll,
      _Show.left: l.logrosShowLeft,
      _Show.story: l.logrosShowStory,
      _Show.missable: l.logrosMissable,
    }..removeWhere((show, _) => show != _show && counts[show] == 0);

    // The game's own, then each expansion's under its name.
    final parts = <String?, List<Logro>>{};
    for (final x in s.list.all) {
      if (_fits(_show, x)) (parts[x.expansion] ??= []).add(x);
    }
    final rows = <Object>[
      for (final MapEntry(key: from, value: of) in parts.entries) ...[
        ?from,
        ...of.where((x) => !_last.contains(x.id)),
        ...of.where((x) => _last.contains(x.id)),
      ],
    ];
    final top = MediaQuery.paddingOf(context).top + 72;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            top,
            AppSpacing.page,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  game.title,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    color: AppColors.lunaDim,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _Platform(game: game),
                const SizedBox(height: AppSpacing.md),
                if (s.total > 0) _Summary(standing: s, color: color),
                if (_note(l, s) case final note?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    note,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
        if (rows.isNotEmpty || _show != _Show.all)
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Row(
                children: [
                  for (final MapEntry(key: show, value: label) in chips.entries)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpacing.sm,
                      ),
                      child: GlassChip(
                        label: label,
                        selected: show == _show,
                        count: counts[show],
                        color: color,
                        onTap: () => setState(() {
                          _show = show;
                          _marked.clear();
                          _last = _veiled();
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
          ),
          sliver: SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, i) => switch (rows[i]) {
              final Logro x => LogroRow(
                key: ValueKey(x.id),
                logro: x,
                at: game.logros[x.id],
                veiled: s.veiled(x) && !_seen.contains(x.id),
                now: now,
                onReveal: () => setState(() => _seen.add(x.id)),
                onMark: (got) {
                  _marked.add(x.id);
                  markLogro(ref, game, x.id, got);
                },
              ),
              final name => Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.xl,
                  bottom: AppSpacing.xs,
                ),
                child: Text(
                  '$name'.toUpperCase(),
                  style: AppFonts.label(color: color),
                ),
              ),
            },
          ),
        ),
      ],
    );
  }
}

/// Where it's played, which says whose list this is: a tap changes it.
class _Platform extends ConsumerWidget {
  const _Platform({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final on = game.platform;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: GlassChip(
        label: on == null ? l.logrosWhere : l.platform(on),
        icon: Icons.expand_more_rounded,
        selected: false,
        onTap: () => editGamePlatform(context, ref, game),
      ),
    );
  }
}

/// How far along, what all of them take and, with all of them got, the way
/// to its 100 %.
class _Summary extends ConsumerWidget {
  const _Summary({required this.standing, required this.color});
  final LogrosStanding standing;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final s = standing;
    final hours = s.guide.hours;
    final takes = [
      if (hours != null)
        hours.$1 == hours.$2
            ? l.logrosHours(formatHours(hours.$1))
            : l.logrosHours(
                '${formatHours(hours.$1)} – ${formatHours(hours.$2)}',
              ),
      if (s.guide.runs case final runs? when runs > 1) l.logrosRuns(runs),
    ].join(' · ');
    return GlassCard(
      tint: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProgressRing(
                value: s.have / s.total,
                color: color,
                size: 66,
                child: Text(
                  formatPercent((s.have / s.total * 100).floor()),
                  style: AppFonts.display(size: AppFontSize.title),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.list.trophies
                          ? l.logrosHaveTrophies(s.have, s.total)
                          : l.logrosHave(s.have, s.total),
                      style: AppFonts.ui(
                        size: AppFontSize.title,
                        weight: FontWeight.w600,
                      ),
                    ),
                    if (takes.isNotEmpty)
                      Text(
                        takes,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    if (s.tiers.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      LogroTiers(s.tiers),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (s.all && s.game.status != GameStatus.completo) ...[
            const SizedBox(height: AppSpacing.md),
            CaminoButton(
              label: l.logrosWhole,
              icon: Icons.done_all_rounded,
              color: color,
              onTap: () => ref
                  .read(libraryActionsProvider)
                  .setStatusOf(s.game.id, GameStatus.completo),
            ),
          ],
        ],
      ),
    );
  }
}
