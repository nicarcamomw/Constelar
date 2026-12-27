import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/lore/cronica.dart';
import '../../../domain/lore/cronica_sunny.dart';
import '../../../l10n/l10n.dart';
import '../../state/lore_providers.dart';
import '../../state/pared_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/lore/lore_text.dart';
import '../../widgets/lore/white_wall.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sky/sunny_sky.dart';
import '../cronica/goes_on_with.dart';
import '../cronica/tomo_card.dart';
import 'movies/movie_visuals.dart' show SunButton;

/// The white wall: the Crónica de Sunny, lit by Sunny's own level. On top,
/// the wall itself with the chapter to go on from, and those who watch it;
/// below, its tomes.
class ParedScreen extends ConsumerWidget {
  const ParedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final standing = ref.watch(solenStandingProvider);
    final level = standing.level;
    final all = CronicaSunny.chapters;
    final open = CronicaSunny.openAt(level);
    final seen = ref.watch(paredSeenProvider);
    // The first one not read yet; with all of them read, the last one lit.
    final here = all[math.min(seen ?? 0, open - 1)];
    final next = open < all.length ? all[open] : null;
    final spanishOnly = Localizations.localeOf(context).languageCode != 'es';

    return AmbientScope(
      ambiente: Ambiente.sunny,
      child: Scaffold(
        backgroundColor: SunnyColors.ocaso,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const SunnySky(seed: 47),
            ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                MediaQuery.paddingOf(context).top + 76,
                AppSpacing.page,
                MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
              ),
              children: [
                _Wall(
                  chapter: here,
                  // Not a word until it's known where the reading was left:
                  // the first chapter flashed by before the right one.
                  ready: seen != null,
                  read: here.index < (seen ?? 0),
                  started: (seen ?? 0) > 0,
                ),
                WallMeadow(
                  seated: 1 + open * (WallMeadow.maxSeated - 1) ~/ all.length,
                  middle: open == all.length,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l.paredIntro,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l.paredProgress(open, all.length),
                  style: AppFonts.label(color: SunnyColors.sol),
                ),
                const SizedBox(height: AppSpacing.sm),
                GlowProgress(value: open / all.length, color: SunnyColors.sol),
                if (next != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l.paredNext(
                      next.index + 1,
                      next.level,
                      formatSeron(
                        math.max(
                          0,
                          SeronStanding.levelStart(next.level) - standing.seron,
                        ),
                      ),
                    ),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
                if (spanishOnly) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l.cronicaSpanishOnly,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ],
                for (final tomo in CronicaSunny.tomos) ...[
                  const SizedBox(height: AppSpacing.xl),
                  TomoCard(
                    chapters: all
                        .where((c) => identical(c.tomo, tomo))
                        .toList(),
                    level: level,
                    color: SunnyColors.sol,
                    path: '/pared',
                    locked: l.paredLocked,
                    unseenFrom: seen,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: TextButton.icon(
                    onPressed: () => context.push('/cronica'),
                    icon: const Icon(
                      Icons.nightlight_round,
                      size: 16,
                      color: AppColors.astral,
                    ),
                    label: Text(
                      l.paredToCronica,
                      textAlign: TextAlign.center,
                      style: AppFonts.ui(color: AppColors.astral),
                    ),
                  ),
                ),
              ],
            ),
            const TopScrim(firm: true, color: SunnyColors.ocaso),
            ScreenTopBar(title: l.paredTitle),
          ],
        ),
      ),
    );
  }
}

/// The wall, with the chapter to go on from written on its light.
class _Wall extends ConsumerWidget {
  const _Wall({
    required this.chapter,
    required this.ready,
    required this.read,
    required this.started,
  });

  final CronicaChapter chapter;
  final bool ready, read, started;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final said = loreOf(context, ref).chapter(chapter);
    void go() => context.push('/pared/${chapter.index}');
    return Pressable(
      radius: AppRadius.card,
      onTap: go,
      child: WallSheet(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 170),
          child: AnimatedOpacity(
            opacity: ready ? 1 : 0,
            duration: AppMotion.slow,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${l.tomoLabel(chapter.tomo.numeral)} · ${l.chapterLabel(chapter.index + 1)}'
                      .toUpperCase(),
                  textAlign: TextAlign.center,
                  style: AppFonts.label(color: WallColors.inkSol),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  said.title,
                  textAlign: TextAlign.center,
                  style: AppFonts.display(
                    size: AppFontSize.headline,
                    color: WallColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  said.paragraphs.first,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppFonts.ui(color: WallColors.inkDim, height: 1.45),
                ),
                const SizedBox(height: AppSpacing.lg),
                SunButton(
                  label: read
                      ? l.paredAgain
                      : started
                      ? l.paredGoOn
                      : l.paredSit,
                  icon: Icons.auto_stories_rounded,
                  onPressed: go,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One chapter, written on the wall.
class ParedChapterScreen extends ConsumerWidget {
  const ParedChapterScreen({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = CronicaSunny.chapters;
    if (index < 0 || index >= all.length) return const GonePage();
    final l = context.l;
    final level = ref.watch(solenStandingProvider).level;
    final c = all[index];
    final open = c.openAt(level);
    final said = loreOf(context, ref).chapter(c);
    // The night the Vacío reaches the wall there's no light to turn up.
    final black = open && index == CronicaSunny.blackWall;
    final dim = ref.watch(paredDimProvider) || black || !open;
    final words = dim ? AppColors.luna.withValues(alpha: 0.85) : WallColors.ink;
    final last = index + 1 == all.length;
    final hasNext = !last && all[index + 1].openAt(level);

    return AmbientScope(
      ambiente: Ambiente.sunny,
      child: Scaffold(
        backgroundColor: SunnyColors.ocaso,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const SunnySky(seed: 53),
            _ReadToTheEnd(
              key: ValueKey(index),
              onEnd: open ? () => markParedSeen(ref, index) : null,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  MediaQuery.paddingOf(context).top + 76,
                  AppSpacing.page,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
                ),
                children: [
                  Text(
                    '${l.tomoLabel(c.tomo.numeral)} · ${l.chapterLabel(index + 1)}'
                        .toUpperCase(),
                    style: AppFonts.label(color: SunnyColors.sol),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    open ? said.title : '???',
                    style: AppFonts.display(size: AppFontSize.display),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  WallSheet(
                        dim: dim,
                        child: open
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final (i, p) in said.paragraphs.indexed)
                                    Padding(
                                      padding: EdgeInsets.only(
                                        top: i == 0 ? 0 : AppSpacing.lg,
                                      ),
                                      child: LoreText(p, color: words),
                                    ),
                                ],
                              )
                            : Center(
                                child: Text(
                                  l.paredLocked(c.level),
                                  textAlign: TextAlign.center,
                                  style: AppFonts.ui(color: AppColors.lunaDim),
                                ),
                              ),
                      )
                      .animate(key: ValueKey(index))
                      .fadeIn(duration: AppMotion.slow),
                  const SizedBox(height: AppSpacing.xl),
                  if (open) GoesOnWith((ch) => ch.afterSunny == index + 1),
                  if (open && last)
                    Center(
                      child: SunButton(
                        label: l.transcendTitle,
                        icon: Icons.auto_awesome_rounded,
                        onPressed: () => context.push('/trascender'),
                      ),
                    )
                  else if (open && !hasNext)
                    Text(
                      l.paredLocked(all[index + 1].level),
                      textAlign: TextAlign.center,
                      style: AppFonts.ui(color: AppColors.lunaFaint),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (index > 0)
                        TextButton.icon(
                          onPressed: () =>
                              context.pushReplacement('/pared/${index - 1}'),
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.lunaDim,
                          ),
                          label: Text(
                            l.previousChapter,
                            style: AppFonts.ui(color: AppColors.lunaDim),
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      if (hasNext)
                        SunButton(
                          label: l.nextChapter,
                          icon: Icons.chevron_right_rounded,
                          onPressed: () =>
                              context.pushReplacement('/pared/${index + 1}'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const TopScrim(firm: true, color: SunnyColors.ocaso),
            ScreenTopBar(
              title: open ? said.title : '???',
              onceScrolled: true,
              actions: [
                if (open && !black)
                  GlassIconButton(
                    icon: dim
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    tooltip: dim ? l.paredLightUp : l.paredLightDown,
                    onTap: () => setParedDim(ref, dim: !dim),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Tells once when what's inside was scrolled to its end (or fits whole).
class _ReadToTheEnd extends StatefulWidget {
  const _ReadToTheEnd({super.key, required this.child, this.onEnd});
  final Widget child;
  final VoidCallback? onEnd;

  @override
  State<_ReadToTheEnd> createState() => _ReadToTheEndState();
}

class _ReadToTheEndState extends State<_ReadToTheEnd> {
  var _done = false;

  bool _look(ScrollMetrics m) {
    // The buttons after the last word don't have to be reached. A list that
    // hasn't laid out its foot yet only guesses where it ends.
    if (!_done && widget.onEnd != null && m.extentAfter < 120) {
      _done = true;
      widget.onEnd!();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _look(n.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _look(n.metrics),
          child: widget.child,
        ),
      );
}
