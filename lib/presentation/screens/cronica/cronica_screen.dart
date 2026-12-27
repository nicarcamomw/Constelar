import '../../../domain/logic/seron.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/cronica.dart';
import '../../../domain/lore/lazos.dart';
import '../../../l10n/l10n.dart';
import '../../state/cronica_providers.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import 'lazo_screen.dart';
import 'goes_on_with.dart';
import 'tomo_card.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/lore/lore_text.dart';
import '../../widgets/lore/read_to_the_end.dart';
import '../../widgets/lore/seron_script.dart';
import '../../widgets/lore/reading_gutter.dart';

/// The Crónica de Constelar: its tomes, lit as levels go up, and the Lazos
/// outside the main line.
class CronicaScreen extends ConsumerWidget {
  const CronicaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = ref.watch(seronStandingProvider);
    final level = standing.level;
    final open = Cronica.openAt(level);
    // The next one still dark, and how much Seron lights it: where the
    // reading goes on from.
    final next = Cronica.chapters.where((c) => !c.openAt(level)).firstOrNull;
    final goOn = ref.watch(cronicaGoOnProvider);
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    final spanishOnly = Localizations.localeOf(context).languageCode != 'es';
    var i = 0;
    // Only what the first screen shows: what's below is just there when it
    // scrolls in, with no wait of its own.
    Widget enter(Widget w) {
      final k = i++;
      if (k > 8) return w;
      return w
          .animate(delay: (50 * k).ms)
          .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
          .slideY(
            begin: 0.05,
            duration: AppMotion.slow,
            curve: AppMotion.enter,
          );
    }

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 83),
          ListView(
            padding: EdgeInsets.fromLTRB(
              readingGutter(context),
              MediaQuery.paddingOf(context).top + 72,
              readingGutter(context),
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              enter(
                Text(
                  context.l.cronicaIntro,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              enter(
                Text(
                  context.l.cronicaProgress(open, Cronica.chapters.length),
                  style: AppFonts.label(color: AppColors.astral),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              enter(
                GlowProgress(
                  value: open / Cronica.chapters.length,
                  color: AppColors.astral,
                ),
              ),
              if (next != null) ...[
                const SizedBox(height: AppSpacing.sm),
                enter(
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_stories_rounded,
                        size: 16,
                        color: AppColors.lunaFaint,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          context.l.cronicaNext(
                            next.index + 1,
                            next.level,
                            formatSeron(
                              math.max(
                                0,
                                SeronStanding.levelStart(next.level) -
                                    standing.seron,
                              ),
                            ),
                          ),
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
              if (goOn != null && goOn.openAt(level)) ...[
                const SizedBox(height: AppSpacing.lg),
                enter(_GoOn(goOn)),
              ],
              if (spanishOnly) ...[
                const SizedBox(height: AppSpacing.md),
                enter(
                  Text(
                    context.l.cronicaSpanishOnly,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ),
              ],
              for (final tomo in Cronica.tomos) ...[
                const SizedBox(height: AppSpacing.xl),
                enter(
                  TomoCard(
                    chapters: Cronica.chapters
                        .where((c) => identical(c.tomo, tomo))
                        .toList(),
                    level: level,
                    color: AppColors.astral,
                    path: '/cronica',
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: TextButton.icon(
                  onPressed: () => context.push('/pared'),
                  icon: const Icon(
                    Icons.wb_sunny_rounded,
                    size: 16,
                    color: SunnyColors.sol,
                  ),
                  label: Text(
                    context.l.cronicaToPared,
                    textAlign: TextAlign.center,
                    style: AppFonts.ui(color: SunnyColors.sol),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              enter(
                SectionLabel(
                  context.l.lazosTitle,
                  trailing: SeeAll(
                    label: context.l.lazosMap,
                    color: AppColors.astral,
                    tall: true,
                    onTap: () => context.push('/lazos'),
                  ),
                ),
              ),
              enter(
                Text(
                  context.l.lazosIntro,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              enter(
                Text(
                  context.l.lazosProgress(
                    Lazos.all.where((z) => z.openWith(earned)).length,
                    Lazos.all.length,
                  ),
                  style: AppFonts.label(color: AppColors.astral),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final z in Lazos.all) LazoTile(lazo: z),
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: context.l.cronicaTitle),
        ],
      ),
    );
  }
}

/// The chapter to go on from, a tap away: there are sixty.
class _GoOn extends ConsumerWidget {
  const _GoOn(this.chapter);
  final CronicaChapter chapter;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GlassCard(
    tint: AppColors.astral,
    glow: 0.3,
    onTap: () => context.push('/cronica/${chapter.index}'),
    child: Row(
      children: [
        const Icon(Icons.auto_stories_rounded, color: AppColors.astral),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${context.l.cronicaGoOn} · ${context.l.chapterLabel(chapter.index + 1)}'
                    .toUpperCase(),
                style: AppFonts.label(color: AppColors.astral),
              ),
              const SizedBox(height: 2),
              Text(
                loreOf(context, ref).chapter(chapter).title,
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
      ],
    ),
  );
}

/// One chapter of the Crónica, to read.
class CronicaChapterScreen extends ConsumerWidget {
  const CronicaChapterScreen({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(seronStandingProvider).level;
    if (index < 0 || index >= Cronica.chapters.length) {
      return const GonePage();
    }
    final c = Cronica.chapters[index];
    final open = c.openAt(level);
    final said = loreOf(context, ref).chapter(c);
    final hasPrev = index > 0;
    final hasNext =
        index + 1 < Cronica.chapters.length &&
        Cronica.chapters[index + 1].openAt(level);

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 89),
          ReadToTheEnd(
            key: ValueKey(index),
            onEnd: open ? () => markCronicaRead(ref, index) : null,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                readingGutter(context),
                MediaQuery.paddingOf(context).top + 76,
                readingGutter(context),
                MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
              ),
              children: [
                Text(
                  '${context.l.tomoLabel(c.tomo.numeral)} · ${context.l.chapterLabel(index + 1)}'
                      .toUpperCase(),
                  style: AppFonts.label(color: AppColors.astral),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  open ? said.title : '???',
                  style: AppFonts.display(size: AppFontSize.display),
                ),
                const SizedBox(height: AppSpacing.lg),
                GlassCard(
                      reading: true,
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: open
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final (i, p) in said.paragraphs.indexed)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: i == 0 ? 0 : AppSpacing.lg,
                                    ),
                                    child: p == Cronica.trueNameMark
                                        // The true name: drawn, never written.
                                        ? const Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: AppSpacing.md,
                                            ),
                                            child: _TrueNameSeen(
                                              child: Center(
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: SeronName(height: 44),
                                                ),
                                              ),
                                            ),
                                          )
                                        : LoreText(p),
                                  ),
                              ],
                            )
                          : Text(
                              context.l.chapterLocked(c.level),
                              textAlign: TextAlign.center,
                              style: AppFonts.ui(color: AppColors.lunaDim),
                            ),
                    )
                    .animate(key: ValueKey(index))
                    .fadeIn(duration: AppMotion.slow),
                const SizedBox(height: AppSpacing.xl),
                if (open) GoesOnWith((ch) => ch.after == index + 1),
                if (open && index + 1 == Cronica.chapters.length)
                  Center(
                    child: SeronButton(
                      label: context.l.transcendTitle,
                      icon: Icons.auto_awesome_rounded,
                      onPressed: () => context.push('/trascender'),
                    ),
                  )
                else if (open &&
                    !hasNext &&
                    index + 1 < Cronica.chapters.length)
                  Text(
                    context.l.chapterLocked(Cronica.chapters[index + 1].level),
                    textAlign: TextAlign.center,
                    style: AppFonts.ui(color: AppColors.lunaFaint),
                  ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    if (hasPrev)
                      TextButton.icon(
                        onPressed: () =>
                            context.pushReplacement('/cronica/${index - 1}'),
                        icon: const Icon(
                          Icons.chevron_left_rounded,
                          color: AppColors.lunaDim,
                        ),
                        label: Text(
                          context.l.previousChapter,
                          style: AppFonts.ui(color: AppColors.lunaDim),
                        ),
                      ),
                    const Spacer(),
                    if (hasNext)
                      SeronButton(
                        label: context.l.nextChapter,
                        icon: Icons.chevron_right_rounded,
                        onPressed: () =>
                            context.pushReplacement('/cronica/${index + 1}'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: open ? said.title : '???', onceScrolled: true),
        ],
      ),
    );
  }
}

/// Marks the true name as known once it has been on screen: scrolled to,
/// not just built further down the page.
class _TrueNameSeen extends ConsumerStatefulWidget {
  const _TrueNameSeen({required this.child});
  final Widget child;

  @override
  ConsumerState<_TrueNameSeen> createState() => _TrueNameSeenState();
}

class _TrueNameSeenState extends ConsumerState<_TrueNameSeen> {
  ScrollPosition? _position;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_soon);
      _position = position?..addListener(_soon);
    }
    _soon();
  }

  // A scroll is heard before the list lays out again: look after the frame.
  bool _waiting = false;
  void _soon() {
    if (_waiting || _done) return;
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      _check();
    });
  }

  void _check() {
    if (_done || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final screen = MediaQuery.sizeOf(context).height;
    // Seen once most of it is up on the screen.
    if (top + box.size.height * 0.6 < screen && top + box.size.height > 0) {
      _done = true;
      _position?.removeListener(_soon);
      markTrueNameKnown(ref);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_soon);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
